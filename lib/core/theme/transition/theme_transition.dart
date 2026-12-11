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

  /// Zonas con vistas nativas (no salen en la captura): se dejan sin tapar
  /// para que se vea la vista real durante la transición.
  final _excluidas = <GlobalKey>{};
  List<Rect> _huecos = const [];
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
      _huecos = [
        for (final key in _excluidas)
          if (key.currentContext?.findRenderObject() case final RenderBox box
              when box.hasSize && box.attached)
            boundary.globalToLocal(box.localToGlobal(Offset.zero)) & box.size,
      ];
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
                          huecos: _huecos,
                        ),
                      ),
                    ),
                  ),
                ),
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
    this.huecos = const [],
  }) : super(repaint: progress);

  /// Zonas que no se tapan con la captura (vistas nativas).
  final List<Rect> huecos;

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

    canvas.save();
    if (huecos.isNotEmpty) {
      var visible = Path()..addRect(rect);
      for (final h in huecos) {
        visible = Path.combine(
          PathOperation.difference,
          visible,
          Path()..addRect(h),
        );
      }
      canvas.clipPath(visible);
    }
    _pintar(canvas, size, rect, src, paint);
    canvas.restore();
  }

  void _pintar(Canvas canvas, Size size, Rect rect, Rect src, Paint paint) {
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
      old.mode != mode ||
      old.huecos != huecos;
}

/// Marca a [child] como vista nativa (p. ej. la barra Liquid Glass de iOS):
/// la captura de la transición no la incluye, así que se deja sin tapar y se
/// ve la vista real mientras cambia el tema.
class ThemeTransitionExclude extends StatefulWidget {
  const ThemeTransitionExclude({super.key, required this.child});

  final Widget child;

  @override
  State<ThemeTransitionExclude> createState() => _ThemeTransitionExcludeState();
}

class _ThemeTransitionExcludeState extends State<ThemeTransitionExclude> {
  final _key = GlobalKey(debugLabel: 'theme-transition-exclude');
  _ThemeTransitionHostState? _host;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final host = context.findAncestorStateOfType<_ThemeTransitionHostState>();
    if (host != _host) {
      _host?._excluidas.remove(_key);
      _host = host?.._excluidas.add(_key);
    }
  }

  @override
  void dispose() {
    _host?._excluidas.remove(_key);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _key, child: widget.child);
}
