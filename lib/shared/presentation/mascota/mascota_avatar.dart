import 'package:blobatar/flutter.dart';
import 'package:flutter/widgets.dart';

import '../../domain/avisos/aviso.dart';

/// Gestos que la mascota puede hacer por su cuenta (p. ej. al tocarla en
/// Perfil), además de los tonos de los avisos.
enum GestoMascota { feliz, guino, carino, sorprendida, timida, pensativa }

/// Cara de la mascota de KAIS. Es el ÚNICO archivo que usa Blobatar: cambiar
/// de librería es cambiar este archivo.
///
/// La misma [semilla] da siempre la misma cara. Con [animada] en `false` se
/// dibuja fija (sin ticker); en `true` respira, parpadea y los cambios de
/// [tono] se animan como un cambio de expresión. Respeta "reducir
/// animaciones" del sistema.
class MascotaAvatar extends StatelessWidget {
  const MascotaAvatar({
    super.key,
    required this.semilla,
    required this.size,
    this.tono,
    this.gesto,
    this.animada = false,
    this.fondo = false,
    this.semanticLabel,
  });

  final String semilla;
  final double size;

  /// Tono del mensaje que dice; `null` = en reposo.
  final TonoAviso? tono;

  /// Gesto propio; si está, tiene prioridad sobre [tono].
  final GestoMascota? gesto;
  final bool animada;

  /// Dibuja un círculo de color detrás. Por defecto no: se ve solo la
  /// mascota, completa, ocupando [size].
  final bool fondo;

  /// Forma de la mascota: cuadrada muy redondeada (banda "boxy" de Blobatar
  /// con la curvatura más suave) para todos;
  /// el color, los ojos y la inclinación siguen dependiendo de la semilla.
  static const _forma = <String, Object>{'shape': 0.55, 'body.n': 0.05};

  /// Sin fondo, la figura ocupa ~2/3 de su caja: se agranda para llenarla.
  static const _escalaSinFondo = 1.4;
  final String? semanticLabel;

  static Expression _expresion(TonoAviso? tono) => switch (tono) {
    null => idle,
    TonoAviso.exito => happy,
    TonoAviso.atencion => unsure,
    TonoAviso.informacion => surprised,
    TonoAviso.problema => sad,
  };

  static Expression _deGesto(GestoMascota gesto) => switch (gesto) {
    GestoMascota.feliz => happy,
    GestoMascota.guino => wink,
    GestoMascota.carino => love,
    GestoMascota.sorprendida => surprised,
    GestoMascota.timida => shy,
    GestoMascota.pensativa => thinking,
  };

  @override
  Widget build(BuildContext context) {
    final g = gesto;
    final options = BlobatarOptions(
      background: fondo ? Backdrop.circle : Backdrop.none,
      traits: _forma,
      expression: g != null ? _deGesto(g) : _expresion(tono),
    );
    final figura = AnimatedBlobatar(
      name: semilla,
      size: size,
      options: options,
      animation: BlobatarAnimation.always,
      active: animada,
      semanticLabel: semanticLabel,
    );
    if (fondo) return figura;
    return SizedBox.square(
      dimension: size,
      child: Transform.scale(scale: _escalaSinFondo, child: figura),
    );
  }
}

/// Semilla de la cara de un usuario: estable y sin datos personales.
String semillaMascota(int usuarioId) => 'kais-usuario-$usuarioId';
