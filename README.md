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
