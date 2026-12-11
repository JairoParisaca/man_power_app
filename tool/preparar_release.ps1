<#
.SYNOPSIS
  Prepara los archivos de un release de KAIS para publicarlos A MANO en
  GitHub. No sube nada: deja todo en build\release\v<version>\.

.DESCRIPTION
  1. Lee la versión de pubspec.yaml (p. ej. 1.0.6+7).
  2. Compila el APK arm64-v8a firmado con la clave de KAIS (el de casi
     todos los teléfonos y tablets actuales).
  3. Calcula su sha256 y tamaño.
  4. Escribe version.json, que es lo que lee el actualizador de la app.

  Después, en GitHub: crea el release con la etiqueta v<version> y sube el
  APK y version.json de esa carpeta. Marca el release como "latest".

.PARAMETER Notas
  Novedades separadas por ";" (se muestran en la app al actualizar).

.EXAMPLE
  .\tool\preparar_release.ps1 -Notas "Mascota asistente;Avisos de vacaciones"
#>
param(
  [string]$Notas = ''
)

$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
Set-Location $raiz

$repo = 'devkais/man_power_app'

# ── Versión ────────────────────────────────────────────────────────────────
$linea = Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*(\S+)\+(\d+)' |
  Select-Object -First 1
if (-not $linea) { throw 'No se encontró "version: X.Y.Z+N" en pubspec.yaml.' }
$versionName = $linea.Matches[0].Groups[1].Value
$build = [int]$linea.Matches[0].Groups[2].Value
$etiqueta = "v$versionName"
Write-Host "Versión $versionName (build $build), etiqueta $etiqueta"

# ── Firma ──────────────────────────────────────────────────────────────────
# Sin la clave de KAIS el APK no se instala encima de la versión anterior.
if (-not (Test-Path 'android\key.properties')) {
  throw 'Falta android\key.properties: el release debe firmarse con la clave de KAIS.'
}
if (-not (Test-Path '.env')) { throw 'Falta .env (API_BASE_URL).' }

# ── Compilación ────────────────────────────────────────────────────────────
flutter build apk --release --split-per-abi --target-platform android-arm64 --dart-define-from-file=.env
if ($LASTEXITCODE -ne 0) { throw 'Falló flutter build apk.' }

$salida = Join-Path $raiz "build\release\$etiqueta"
if (Test-Path $salida) { Remove-Item -Recurse -Force $salida }
New-Item -ItemType Directory -Force $salida | Out-Null

# Solo arm64-v8a. Un teléfono de 32 bits no recibe el aviso (la app no
# encuentra un APK para él) y sigue funcionando con su versión.
$abis = [ordered]@{
  'arm64-v8a' = 'app-arm64-v8a-release.apk'
}

# apksigner (opcional) para mostrar el certificado y confirmar la firma.
$apksigner = Get-ChildItem "$env:LOCALAPPDATA\Android\Sdk\build-tools", 'D:\Android\Sdk\build-tools' `
  -Recurse -Filter 'apksigner.bat' -ErrorAction SilentlyContinue |
  Sort-Object FullName -Descending | Select-Object -First 1

$apks = [ordered]@{}
foreach ($abi in $abis.Keys) {
  $archivo = $abis[$abi]
  $origen = Join-Path $raiz "build\app\outputs\flutter-apk\$archivo"
  if (-not (Test-Path $origen)) { throw "No se generó $archivo." }
  Copy-Item $origen $salida
  $destino = Join-Path $salida $archivo
  $sha = (Get-FileHash -Algorithm SHA256 $destino).Hash.ToLower()
  $bytes = (Get-Item $destino).Length
  $apks[$abi] = [ordered]@{
    url    = "https://github.com/$repo/releases/download/$etiqueta/$archivo"
    sha256 = $sha
    bytes  = $bytes
  }
  Write-Host ("  {0,-12} {1,10:N0} bytes  sha256 {2}" -f $abi, $bytes, $sha)
}

if ($apksigner) {
  $cert = & $apksigner.FullName verify --print-certs (Join-Path $salida $abis['arm64-v8a']) |
    Select-String 'certificate SHA-256 digest'
  Write-Host "  Firma: $cert"
}

# ── version.json ───────────────────────────────────────────────────────────
$listaNotas = @($Notas -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$json = [ordered]@{
  schema      = 1
  versionName = $versionName
  build       = $build
  notas       = $listaNotas
  apks        = $apks
} | ConvertTo-Json -Depth 5
# UTF-8 sin BOM (la app lo lee como JSON estricto).
[IO.File]::WriteAllText((Join-Path $salida 'version.json'), $json, [Text.UTF8Encoding]::new($false))

Write-Host ''
Write-Host "Listo: $salida"
Write-Host 'Siguiente paso (a mano, en GitHub):'
Write-Host "  1. Releases > Draft a new release > etiqueta $etiqueta"
Write-Host '  2. Sube app-arm64-v8a-release.apk y version.json de esa carpeta'
Write-Host '  3. Publica el release (queda como "Latest")'
