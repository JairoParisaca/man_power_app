# KAIS · Bienestar Laboral

App móvil (Flutter, iOS y Android) de autoservicio para empleados de KAIS:
jornada del día, asistencias (tramos y marcaciones), vacaciones (saldo,
solicitudes, edición, reprogramación y anulación) y perfil. Modo claro y oscuro, y la fuente del sistema
operativo (San Francisco en iOS, Roboto en Android).

> Consume la **API móvil de empleados de ManPower** (11 endpoints, ver
> [API y `.env`](#api-y-env)).

Publicado por **jairo.fpl**.

## Ejecutar

Copia `.env.example` a `.env` (no se versiona) y ajusta la URL:

```
API_BASE_URL=https://servidor-de-la-empresa/api
```

```powershell
flutter pub get
flutter run --dart-define-from-file=.env
```

Sin `--dart-define-from-file` la app no conoce la URL de la API y falla al iniciar sesión.

Verificación:

```powershell
flutter analyze
flutter test
```

## Convención de nombres

Lo técnico y genérico va en **inglés**; lo propio del negocio va en **español**.
La pregunta clave: *¿esto existiría en cualquier app o es propio de KAIS?*

| Tipo | Idioma | Ejemplos |
|---|---|---|
| UI base, tema, router, utilidades | Inglés | `PrimaryButton`, `GroupedList`, `AppTheme`, `Fmt` |
| Módulos, pantallas, modelos de negocio | Español | `features/vacaciones`, `VacacionesPage`, `SolicitudVacaciones` |
| Funciones y variables de dominio | Español | `solicitarVacaciones()`, `calcularDiasSolicitados()`, `disponibles` |
| Mixtos (prefijo/sufijo técnico + dominio) | Ambos | `VacacionesRepository`, `vacacionesProvider` |

## Arquitectura

Organizada por módulos (*feature-first*) y en capas, con
[Riverpod](https://riverpod.dev) para estado/inyección y
[go_router](https://pub.dev/packages/go_router) para navegación.

```
lib/
├── main.dart                  Arranque (SharedPreferences + ProviderScope)
├── app/                       Composición de la app
│   ├── app.dart               MaterialApp, temas, idioma, escala de texto
│   ├── bootstrap.dart         Overrides de arranque (preferencias y .env)
│   ├── router/                Rutas, pestañas (app_destinations) y guardas de sesión
│   └── shell/                 Barra inferior translúcida + botón "+"
├── core/                      Infraestructura genérica (inglés)
│   ├── config/                AppConfig (lee el .env) y AppInfo
│   ├── network/               ApiClient (Bearer, errores), transporte HTTP
│   ├── theme/                 Tokens de diseño, ThemeData, modo de tema
│   │   └── tokens/            Paleta, espaciado, radios y animación
│   ├── widgets/               Componentes del sistema de diseño
│   ├── extensions/            context.colors, context.text, context.kais…
│   ├── utils/                 Formatos, BusinessClock (America/La_Paz), JSON
│   ├── storage/               Preferencias y token (almacenamiento seguro)
│   └── errors/                AppException
├── shared/                    Compartido entre módulos (header, estilos de estado)
└── features/                  Módulos de negocio (español)
    ├── auth/                  Login, sesión (/auth/me) y logout
    ├── inicio/                Resumen: jornada de hoy, vacaciones y asistencias
    ├── asistencias/           Resumen, jornadas por tramos y marcaciones
    ├── vacaciones/            Saldo, solicitudes, detalle, editar/reprogramar/anular
    └── perfil/                Perfil, apariencia, recordatorios y cuenta
```

Cada módulo tiene tres capas:

- `domain/` — modelos y contrato del repositorio (`abstract interface class`).
  No depende de Flutter UI ni de la fuente de datos.
- `data/` — `Api…Repository`: llama a la API con `ApiClient` y convierte el
  JSON en modelos.
- `presentation/` — providers/controladores de Riverpod, páginas y widgets.

### Sistema de diseño

Todos los valores visuales salen de `lib/core/theme/`:

- **Colores**: `tokens/app_palette.dart` (esquemas claro y oscuro completos de
  Material 3) + `kais_colors.dart` (`ThemeExtension` con colores semánticos
  propios: éxito, advertencia, estados, vidrio, interruptores).
- **Tipografía**: `app_typography.dart`. Sin `fontFamily`, para usar la fuente
  nativa de cada sistema; respeta el tamaño de texto del usuario (limitado a
  1.35× para no romper el diseño).
- **Espaciado, radios y animación**: `tokens/app_spacing.dart`.

En los widgets se accede con `context.colors`, `context.text`, `context.kais` y
`context.mono()`. **No uses colores ni tamaños sueltos en las pantallas.**

**Transición de tema líquida** (`lib/core/theme/transition/`): al cambiar de
tema, el nuevo se derrama desde el interruptor como una mancha orgánica.
`ThemeTransitionHost` envuelve la app y cualquier widget puede usarla:

```dart
ThemeTransition.run(
  context,
  origin: ThemeTransition.originOf(context), // centro del widget tocado
  apply: () => ref.read(themeModeProvider.notifier).setDark(true),
);
```

Cubre la pantalla en cualquier tamaño u orientación (teléfono o tablet), se
cancela si la pantalla rota a mitad de la animación y cambia a un fundido si el
sistema tiene activado "reducir movimiento". `LiquidBlob` genera solo la
silueta y se puede reutilizar en otras transiciones.

Componentes adaptativos: selector de fecha (rueda en iOS, calendario en
Android), diálogos de confirmación, indicadores de carga y "jalar para
actualizar".

## Agregar un módulo nuevo

1. Crea `lib/features/<modulo>/{domain,data,presentation}`.
2. En `domain/` define los modelos y `abstract interface class <Modulo>Repository`.
3. En `data/` crea `Api<Modulo>Repository` usando `apiClientProvider`.
4. Agrega sus rutas al backend falso de pruebas
   (`test/support/fake_api_backend.dart`).
5. En `presentation/` crea el provider del repositorio, los controladores y
   la página.
6. Si va en la barra inferior, agrega una entrada a
   `lib/app/router/app_destinations.dart` (el router y la barra se generan
   solos). Si no, agrega su `GoRoute` en `app_router.dart` y la ruta en
   `app_routes.dart`.

## Notificaciones, avisos y mascota

La app avisa por dos canales que comparten la misma idea de "evento":

| Canal | Qué es | Dónde vive |
|---|---|---|
| **Notificaciones del teléfono** | Recordatorios locales programados y cambios de estado de vacaciones | `core/notifications/`, `features/perfil/presentation/recordatorios_sync.dart` |
| **Mascota + bandeja de avisos** | La mascota de KAIS habla con una nube; tocar la cara abre la bandeja | `features/avisos/`, `shared/domain/avisos/`, `shared/presentation/mascota/`, `app/avisos/` |

### Notificaciones del teléfono

- **Recordatorios** (Perfil → Recordatorios), programados con
  `flutter_local_notifications` cada semana de lunes a viernes:
  - *Entrada*: 5 min antes del primer tramo del horario
    (`avisoEntradaAntes`).
  - *Almuerzo*: al inicio de la pausa entre tramos.
  - Ids fijos: entrada `1000 + día`, almuerzo `1100 + día`,
    vacaciones `20000 + id`.
- **Estado de vacaciones**: al abrir la app o volver a ella se recargan las
  solicitudes y se avisa si alguna cambió de estado (p. ej. PENDIENTE →
  APROBADA). Los estados conocidos se guardan por usuario
  (`vacaciones-estados-conocidos-<id>`). **No hay push**: si la app no se
  abre, este aviso no llega.
- **Funcionan con la app cerrada y tras reiniciar** el teléfono (receptor de
  arranque del plugin en `AndroidManifest.xml`).
- **Permisos Android**:
  - `POST_NOTIFICATIONS`: lo declara el plugin; se pide al activar un
    recordatorio.
  - En nuestro `AndroidManifest.xml`:
  - `SCHEDULE_EXACT_ALARM`: "Alarmas y recordatorios". Sin él, Android
    entrega con hasta ~1 h de retraso. Al activar entrada o almuerzo la app
    ofrece concederlo, y Perfil muestra un aviso si falta. Al concederlo se
    reprograman solos (`avisosExactosProvider`).
  - `RECEIVE_BOOT_COMPLETED`: reprogramar tras reiniciar.
- **Probar**:
  - Activa un recordatorio y revisa `adb shell dumpsys alarm` (busca
    `com.kais.man_power_app`). Con permiso exacto aparece `window=0`.
  - En pruebas automáticas se usa `SilentLocalNotifications` o un fake que
    implementa `LocalNotifications`.

### Mascota y bandeja de avisos

- **Cómo se comporta:**
  - Flota sobre la pestaña Perfil en Inicio, Vacaciones y Asistencias.
  - Se oculta en Perfil y con el teclado abierto.
  - Cuando hay un aviso nuevo, cambia de expresión y lo dice en una nube
    durante 5 s. Con navegación accesible, la nube se queda hasta cerrarla.
  - Habla **una vez por visita** y **una vez por evento**. Una visita es abrir
    la app o volver tras 15 min o más en segundo plano.
  - Si la frase no cabe completa, no habla y queda el contador.
  - Tocar la nube abre ese aviso; tocar la cara abre la **bandeja**.
- **La cara** sale de [Blobatar](https://blobatar.dev) (MIT, local, sin red).
  Es la misma para cada usuario (`semillaMascota(usuario.id)`) y también
  reemplaza las iniciales en Perfil. Solo
  `shared/presentation/mascota/mascota_avatar.dart` importa Blobatar:
  cambiar de librería es cambiar ese archivo.
- **Forma:** se dibuja sin fondo, como un cuadrado muy redondeado, igual para
  todos. El color, los ojos y la inclinación cambian según la persona.
- **En Perfil** (`MascotaInteractiva`):
  - Respira y parpadea.
  - Saluda al entrar (`¡Hola, <nombre>!`).
  - Cada toque cambia el gesto (guiño, sorprendida, feliz, tímida,
    pensativa) con un rebote, una vibración corta y una frase.
  - Una pulsación larga le da cariño.
- **Vuelo a Perfil:** al entrar a Perfil, la mascota viaja en arco desde su
  lugar flotante hasta su lugar en Perfil, y al salir regresa
  (`shared/presentation/mascota/vuelo_mascota.dart`). Sin animaciones del
  sistema, cambia de lugar sin viajar.
- **Mascota apagada** («Mostrar mascota» en Perfil): no flota y aparece una
  campana con el contador junto al interruptor de tema.
- **Avisos actuales:**
  - Solicitud aprobada / no aprobada (con la app abierta habla la mascota;
    si no, notificación privada si «Estado de vacaciones» está encendido).
  - «¡Mañana empiezan tus vacaciones!» (o «el lunes» si hoy es viernes a
    domingo y empiezan el lunes).
  - «¡Hay una versión nueva de KAIS!» (ver Actualizaciones).
- **Prototipo con avisos simulados:**

  ```powershell
  flutter run --dart-define-from-file=.env --dart-define=AVISOS_DEMO=true
  ```

  Sin esa bandera no se muestra ningún aviso simulado.

**Contrato** (`shared/domain/avisos/`):

- `Aviso`:
  - Identidad `fuente:evento:revision`.
  - Prioridad y tono: `NivelAviso` y `TonoAviso`.
  - Textos: `frase` (nube), `titulo` y `resumen` (bandeja).
  - Vigencia (`vence`), `puedeHablar` y `accion`.
- `AccionAviso` es `sealed` (`AbrirSolicitud`, `VerActualizacion`): el
  `switch` de `app/avisos/ejecutar_accion_aviso.dart` es exhaustivo.
- Las fuentes hablan en **tonos** (éxito, atención, información, problema).
  Solo la mascota los traduce a expresiones.
- Por cada aviso se guarda **hablado**, **leído** y **descartado**, por
  cuenta, en el teléfono (`features/avisos/data/avisos_store.dart`,
  `schema 1`). Lo que no se toca en 90 días se borra.

**Reglas de dependencias** (módulos nuevos):

```
app/avisos/          registra fuentes y acciones (conoce todo)
  │ inyecta (avisosOverrides en bootstrap.dart)
features/avisos/     bandeja + mascota flotante — NO importa app/ ni otras funciones
features/<x>/        producen avisos usando solo el contrato de shared/
shared/              contrato Aviso y MascotaAvatar — no importa features/
```

`test/arquitectura_test.dart` falla si un módulo nuevo rompe estas reglas.

**Agregar un aviso nuevo**:

1. En el módulo que lo origina, crea un
   `Provider.autoDispose<List<Aviso>>` (p. ej.
   `features/feriados/presentation/avisos_feriados.dart`). Usa un `evento`
   estable, para que no se repita.
2. Agrega el provider a `fuentesDeAvisos` en
   `app/avisos/fuentes_de_avisos.dart` (una línea).
3. Si necesita un destino nuevo, agrega una clase a `AccionAviso` y su caso
   en `ejecutar_accion_aviso.dart`. El compilador avisa si falta.
4. Pruébalo con un fake de la fuente: no hace falta tocar la mascota ni la
   bandeja.

## Actualizaciones (Android)

La app busca versiones nuevas en los **releases públicos de GitHub**
(`devkais/man_power_app`) **siempre al abrirse** y al volver del segundo
plano (si pasó más de media hora). Si la consulta falla, reintenta sola a
los 30 s, 2 min y 10 min. Al encontrar una, la mascota lo dice aunque ya
haya hablado en esa visita; con la mascota apagada llega una notificación
al teléfono. También se puede buscar a mano en Perfil > Versión de
la app. En iOS no hay actualizador.

- Lee `https://github.com/devkais/man_power_app/releases/latest/download/version.json`
  (descarga directa: no usa la API de GitHub ni tiene límite de consultas).
- Elige el APK de este teléfono (`Build.SUPPORTED_ABIS`) y compara el
  **build** con el instalado (`versionCode % 1000`, porque con un APK por
  ABI el versionCode es `1000 × ABI + build`).
- Descarga en la caché de la app, verifica el **sha256** y abre el
  instalador de Android (el usuario confirma). Solo acepta URLs `https://`
  de `github.com`.
- La primera vez Android pide «Instalar apps desconocidas» para KAIS.
- Si algo falla, «Descargar desde el navegador» abre la página del release.
- Código: `features/actualizacion/` y el canal `kais/actualizacion` en
  `MainActivity.kt` (FileProvider en `res/xml/actualizaciones_paths.xml`).

> La 1.0.5 no trae el actualizador: la primera versión que lo trae (1.0.6)
> se instala a mano una vez.

### Publicar una versión

1. Sube la versión en `pubspec.yaml` (p. ej. `1.0.6+7`). El build siempre
   debe crecer.
2. Prepara los archivos (compila el APK **arm64-v8a** firmado con la clave
   de KAIS, calcula sha256 y escribe `version.json`). **No sube nada:**

   ```powershell
   .\tool\preparar_release.ps1 -Notas "Mascota asistente;Avisos de vacaciones"
   ```

3. En GitHub, crea el release con la etiqueta `v1.0.6` y sube
   `app-arm64-v8a-release.apk` y `version.json` de `build\release\v1.0.6\`.
   Publícalo como *Latest*.

Solo se publica arm64-v8a (casi todos los equipos actuales). Un teléfono de
32 bits no recibe el aviso y sigue con su versión.

`version.json`:

```json
{
  "schema": 1,
  "versionName": "1.0.6",
  "build": 7,
  "notas": ["Mascota asistente", "Avisos de vacaciones"],
  "apks": {
    "arm64-v8a": {
      "url": "https://github.com/devkais/man_power_app/releases/download/v1.0.6/app-arm64-v8a-release.apk",
      "sha256": "…",
      "bytes": 20856309
    }
  }
}
```

## API y `.env`

| Endpoint | Uso en la app |
|---|---|
| `POST /auth/login` · `GET /auth/me` · `POST /auth/logout` | Login, restaurar sesión y salir |
| `GET /mis-asistencias` | Inicio (últimos 14 días) y Asistencias (mes en curso) |
| `GET /mis-asistencias/marcaciones` | Marcaciones de hoy y pestaña "Marcaciones" (paginada) |
| `GET /vacaciones/mi-cuenta` | Saldo, periodos y movimientos |
| `GET /vacaciones/mis-solicitudes` | Lista y detalle de solicitudes |
| `POST /vacaciones/solicitudes` | Solicitar (bottom sheet) |
| `PATCH /vacaciones/mis-solicitudes/:id` | Editar una pendiente |
| `POST …/:id/anular` · `POST …/:id/reprogramar` | Anular / reprogramar |

- **Sesión:** el `accessToken` se guarda en Keychain/Keystore
  (`flutter_secure_storage`). Al abrir la app se valida con `/auth/me`. Un
  401 en cualquier petición cierra la sesión y vuelve al login.
- **Zona horaria:** todo se muestra en `America/La_Paz` (`BusinessClock`),
  sin importar la zona del teléfono.
- **Permisos:** los botones de solicitar, editar, reprogramar y anular solo
  aparecen con el permiso `vacaciones.personales.*` correspondiente y si la
  vacación no ha iniciado. El servidor tiene la última palabra.
- **Errores:** los mensajes de la API (`message`, `fieldErrors`) se muestran
  tal cual. Un error de red nunca se muestra como lista vacía o saldo cero.
- **Pruebas:** `test/support/fake_api_backend.dart` implementa el mismo
  contrato en memoria; solo lo usan las pruebas, la app siempre llama a la
  API real.
