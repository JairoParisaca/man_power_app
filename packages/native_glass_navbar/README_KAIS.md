# native_glass_navbar (copia local)

Copia de `native_glass_navbar` 1.2.0 (licencia MIT, ver `LICENSE`).

Se usa 1.x porque 2.0.0 lee el tema de `material_ui` y la app usa el Material
clásico (la barra no veía el modo oscuro).

Cambio respecto al original:
- `NativeTabBar.swift` → `configureAppearance()`: fondo transparente y sin
  `UIBlurEffect` propio, para que la barra sea muy transparente y solo quede
  el vidrio del sistema.
