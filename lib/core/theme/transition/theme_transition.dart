import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'liquid_blob.dart';

/// Transición "líquida" de cambio de tema: el tema nuevo se derrama desde el
/// punto tocado como una mancha orgánica que crece hasta cubrir la pantalla.
///
/// Uso:
/// 1. Envuelve la app con [ThemeTransitionHost] (por fuera de `MaterialApp`,
///    para que también se capturen bottom sheets y diálogos).
/// 2. Al cambiar de tema llama a:
///    ```dart
///    ThemeTransition.run(
///      context,
///      origin: ThemeTransition.originOf(context),
///      apply: () => /* cambia el ThemeMode */,
///    );
///    ```
///
/// Si el sistema pide reducir el movimiento se hace un fundido suave.
abstract final class ThemeTransition {
  /// Ejecuta [apply] (que debe cambiar el tema) dentro de la transición,
  /// centrada en [origin] (coordenadas globales). Si no hay
  /// [ThemeTransitionHost] arriba en el árbol, solo llama a [apply].
  static Future<void> run(
    BuildContext context, {
    required Offset origin,
    required VoidCallback apply,
  }) {
    final host = context.findAncestorStateOfType<_ThemeTransitionHostState>();
    if (host == null) {
      apply();
      return Future.value();
    }
    return host.run(origin: origin, apply: apply);
  }

  /// Centro global del widget de [context] (p. ej. el interruptor tocado).
  static Offset originOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      return box.localToGlobal(box.size.center(Offset.zero));
    }
    return Offset.zero;
  }

  /// `true` mientras la transición está en curso. Úsalo para desactivar
  /// otras animaciones de tema (p. ej. `themeAnimationDuration`).
  static bool isRunning(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_ThemeTransitionScope>()
          ?.running ??
      false;
}

/// Contenedor que captura la pantalla y pinta la transición encima.
class ThemeTransitionHost extends StatefulWidget {
  const ThemeTransitionHost({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1150),
    this.fadeDuration = const Duration(milliseconds: 450),
    this.blobBuilder,
  });

  final Widget child;

  /// Duración de la mancha líquida.
  final Duration duration;

  /// Duración del fundido cuando se reduce el movimiento.
  final Duration fadeDuration;

  /// Permite personalizar la mancha (puntos, ondulación).
  final LiquidBlob Function()? blobBuilder;

  @override
  State<ThemeTransitionHost> createState() => _ThemeTransitionHostState();
}

enum _Mode { liquid, fade }

class _ThemeTransitionHostState extends State<ThemeTransitionHost>
    with SingleTickerProviderStateMixin {
  final _boundaryKey = GlobalKey(debugLabel: 'theme-transition-boundary');
  late final AnimationController _controller = AnimationController(vsync: this);

  ui.Image? _snapshot;
  Size? _snapshotSize;

  /// Vistas nativas que se pintan ENCIMA de la captura mientras dura la
  /// transición (la captura no puede incluirlas): así se ven vivas y
  /// transparentes, con la mancha avanzando por detrás.
  final _encima = <Object, (Rect, Widget)>{};

  void _ponerEncima(Object id, Rect rect, Widget child) {
    if (!mounted || !_running) return;
    setState(() => _encima[id] = (rect, child));
  }

  void _quitarEncima(Object id) {
    if (_encima.remove(id) != null && mounted) setState(() {});
  }

  LiquidBlob? _blob;
  Offset _origin = Offset.zero;
  _Mode _mode = _Mode.liquid;

  bool get _running => _snapshot != null;

  @override
  void dispose() {
    _controller.dispose();
    _snapshot?.dispose();
    super.dispose();
  }

  Future<void> run({
    required Offset origin,
    required VoidCallback apply,
  }) async {
    final boundary = _boundaryKey.currentContext?.findRenderObject();
    // Una transición a la vez; si no se puede capturar, cambio directo.
    if (_running || boundary is! RenderRepaintBoundary || !boundary.hasSize) {
      apply();
      return;
    }

    final reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ??
        View.of(context)
            .platformDispatcher
            .accessibilityFeatures
            .disableAnimations;
    final ui.Image image;
    try {
      image = boundary.toImageSync(
        pixelRatio: View.of(context).devicePixelRatio,
      );
    } catch (_) {
      apply();
      return;
    }

    setState(() {
      _snapshot = image;
      _snapshotSize = boundary.size;
      _origin = origin;
      _mode = reduceMotion ? _Mode.fade : _Mode.liquid;
      _blob = widget.blobBuilder?.call() ?? LiquidBlob();
    });
    apply();

    _controller.duration = reduceMotion ? widget.fadeDuration : widget.duration;
    try {
      await _controller.forward(from: 0).orCancel;
    } on TickerCanceled {
      // El widget se desmontó o se canceló la transición.
    }
    _finish();
  }

  void _finish() {
    if (!mounted || _snapshot == null) return;
    final old = _snapshot;
    setState(() {
      _snapshot = null;
      _blob = null;
      _encima.clear();
    });
    // Liberar después del frame que ya no la pinta.
    WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
  }

  @override
  Widget build(BuildContext context) {
    return _ThemeTransitionScope(
      running: _running,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Si la pantalla rota o cambia de tamaño a mitad de la transición,
          // la captura ya no coincide: se termina de inmediato.
          if (_running && _snapshotSize != constraints.biggest) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _controller.stop(canceled: true);
              _finish();
            });
          }
          return Stack(
            fit: StackFit.expand,
            textDirection: TextDirection.ltr,
            children: [
              RepaintBoundary(key: _boundaryKey, child: widget.child),
              if (_snapshot != null)
                Positioned.fill(
                  // Bloquea toques durante la animación (≈1 s).
                  child: AbsorbPointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _RevealPainter(
                          image: _snapshot!,
                          blob: _blob!,
                          origin: _origin,
                          mode: _mode,
                          progress: _controller,
                        ),
                      ),
                    ),
                  ),
                ),
              if (_snapshot != null)
                for (final (rect, child) in _encima.values)
                  Positioned.fromRect(rect: rect, child: child),
            ],
          );
        },
      ),
    );
  }
}

class _ThemeTransitionScope extends InheritedWidget {
  const _ThemeTransitionScope({required this.running, required super.child});

  final bool running;

  @override
  bool updateShouldNotify(_ThemeTransitionScope old) => old.running != running;
}

/// Pinta la captura del tema anterior con un "hueco" en forma de mancha por
/// donde se ve el tema nuevo (o la desvanece, en modo fundido).
class _RevealPainter extends CustomPainter {
  _RevealPainter({
    required this.image,
    required this.blob,
    required this.origin,
    required this.mode,
    required this.progress,
  }) : super(repaint: progress);

  final ui.Image image;
  final LiquidBlob blob;
  final Offset origin;
  final _Mode mode;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final paint = Paint()..filterQuality = FilterQuality.medium;

    if (mode == _Mode.fade) {
      final opacity = Curves.easeOut.transform(1 - progress.value);
      paint.color = Color.fromRGBO(0, 0, 0, opacity);
      canvas.drawImageRect(image, src, rect, paint);
      return;
    }

    final hole = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect)
      ..addPath(blob.pathAt(progress.value, origin, size), Offset.zero);
    canvas
      ..save()
      ..clipPath(hole)
      ..drawImageRect(image, src, rect, paint)
      ..restore();
  }

  @override
  bool shouldRepaint(_RevealPainter old) =>
      old.image != image ||
      old.blob != blob ||
      old.origin != origin ||
      old.mode != mode;
}

/// Marca a [child] como vista nativa (p. ej. la barra Liquid Glass de iOS).
/// La captura de la transición no puede incluirla, así que mientras dura se
/// pinta ENCIMA de la captura, en el mismo lugar y con el tema nuevo: se ve
/// viva y transparente, con la animación pasando por detrás.
///
/// Debe tener un tamaño fijo dado por su padre (p. ej. un `SizedBox`).
class ThemeTransitionForeground extends StatefulWidget {
  const ThemeTransitionForeground({super.key, required this.child});

  final Widget child;

  @override
  State<ThemeTransitionForeground> createState() =>
      _ThemeTransitionForegroundState();
}

class _ThemeTransitionForegroundState extends State<ThemeTransitionForeground> {
  final _key = GlobalKey(debugLabel: 'theme-transition-foreground');
  _ThemeTransitionHostState? _host;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _host = context.findAncestorStateOfType<_ThemeTransitionHostState>();
  }

  @override
  void dispose() {
    final host = _host;
    if (host != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => host._quitarEncima(this),
      );
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final host = _host;
    if (host == null || !ThemeTransition.isRunning(context)) {
      if (host != null && host._encima.containsKey(this)) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => host._quitarEncima(this),
        );
      }
      return KeyedSubtree(key: _key, child: widget.child);
    }

    // Copia con el tema, medidas y dirección actuales para pintarla en el
    // host (fuera de MaterialApp).
    final copia = InheritedTheme.captureAll(
      context,
      MediaQuery(
        data: MediaQuery.of(context),
        child: Directionality(
          textDirection: Directionality.of(context),
          child: widget.child,
        ),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = _key.currentContext?.findRenderObject();
      final hostBox = host.context.findRenderObject();
      if (box is! RenderBox || hostBox is! RenderBox) return;
      if (!box.attached || !box.hasSize || !hostBox.attached) return;
      final rect =
          hostBox.globalToLocal(box.localToGlobal(Offset.zero)) & box.size;
      host._ponerEncima(this, rect, copia);
    });
    // En su lugar queda un espacio del mismo tamaño.
    return KeyedSubtree(key: _key, child: const SizedBox.expand());
  }
}
