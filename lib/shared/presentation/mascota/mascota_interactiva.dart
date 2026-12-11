import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/tokens/app_spacing.dart';
import 'mascota_avatar.dart';

/// Mascota viva para Perfil: respira, parpadea y mira; saluda al aparecer y
/// reacciona al tocarla (cambia de gesto, rebota y dice algo corto). Una
/// pulsación larga le da cariño. Con "reducir animaciones" solo cambia de
/// cara, sin movimiento.
class MascotaInteractiva extends StatefulWidget {
  const MascotaInteractiva({
    super.key,
    required this.semilla,
    required this.nombre,
    this.size = 96,
  });

  final String semilla;

  /// Nombre corto para el saludo.
  final String nombre;
  final double size;

  @override
  State<MascotaInteractiva> createState() => _MascotaInteractivaState();
}

class _MascotaInteractivaState extends State<MascotaInteractiva> {
  static const _ciclo = [
    GestoMascota.guino,
    GestoMascota.sorprendida,
    GestoMascota.feliz,
    GestoMascota.timida,
    GestoMascota.pensativa,
  ];
  static const _duracionGesto = Duration(milliseconds: 1800);

  GestoMascota? _gesto;
  int _toques = 0;
  int _siguiente = 0;
  Timer? _vuelta;
  Timer? _saludo;

  @override
  void initState() {
    super.initState();
    // Al entrar a Perfil saluda una vez.
    _saludo = Timer(
      const Duration(milliseconds: 600),
      () => _hacer(GestoMascota.feliz, vibrar: false),
    );
  }

  @override
  void dispose() {
    _vuelta?.cancel();
    _saludo?.cancel();
    super.dispose();
  }

  String _frase(GestoMascota g) => switch (g) {
    GestoMascota.feliz => '¡Hola, ${widget.nombre}!',
    GestoMascota.guino => '¡Vamos con todo hoy!',
    GestoMascota.sorprendida => '¡Uy! Me tocaste',
    GestoMascota.timida => 'Jeje…',
    GestoMascota.pensativa => 'Mmm… ¿qué hacemos?',
    GestoMascota.carino => '¡Gracias por tu esfuerzo!',
  };

  void _hacer(GestoMascota gesto, {bool vibrar = true}) {
    if (!mounted) return;
    if (vibrar) HapticFeedback.lightImpact();
    _vuelta?.cancel();
    setState(() {
      _gesto = gesto;
      _toques++;
    });
    _vuelta = Timer(_duracionGesto, () {
      if (mounted) setState(() => _gesto = null);
    });
  }

  void _tocar() {
    _saludo?.cancel();
    _hacer(_ciclo[_siguiente]);
    _siguiente = (_siguiente + 1) % _ciclo.length;
  }

  void _carino() {
    _saludo?.cancel();
    HapticFeedback.mediumImpact();
    _hacer(GestoMascota.carino, vibrar: false);
  }

  @override
  Widget build(BuildContext context) {
    final sinAnimacion = MediaQuery.disableAnimationsOf(context);
    final colors = context.colors;
    final gesto = _gesto;

    return Semantics(
      button: true,
      label: 'Tu mascota de KAIS',
      hint: 'Tócala para que reaccione',
      onTap: _tocar,
      onLongPress: _carino,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tocar,
        onLongPress: _carino,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // Rebote en cada toque (la clave reinicia la animación).
            TweenAnimationBuilder<double>(
              key: ValueKey(_toques),
              tween: Tween(begin: _toques == 0 ? 1 : 0.88, end: 1),
              duration: sinAnimacion
                  ? Duration.zero
                  : const Duration(milliseconds: 520),
              curve: Curves.elasticOut,
              builder: (context, escala, child) =>
                  Transform.scale(scale: escala, child: child),
              child: MascotaAvatar(
                semilla: widget.semilla,
                size: widget.size,
                gesto: gesto,
                animada: true,
              ),
            ),
            // Lo que dice, encima de la cara.
            Positioned(
              top: -AppSpacing.xl - AppSpacing.lg,
              child: AnimatedSwitcher(
                duration: sinAnimacion ? Duration.zero : AppMotion.surfaceEnter,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.85, end: 1.0).animate(anim),
                    alignment: Alignment.bottomCenter,
                    child: child,
                  ),
                ),
                child: gesto == null
                    ? const SizedBox.shrink()
                    : Container(
                        key: ValueKey(_toques),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs + 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: AppRadius.fullAll,
                          border: Border.all(
                            color: colors.outlineVariant,
                            width: 0.5,
                          ),
                        ),
                        child: Text(
                          _frase(gesto),
                          maxLines: 1,
                          style: context.text.labelLarge?.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
