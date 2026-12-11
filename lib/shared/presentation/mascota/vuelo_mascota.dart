import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'mascota_avatar.dart';

/// Viaje de la mascota entre su lugar flotante y su lugar en Perfil.
enum VueloMascota { quieta, haciaPerfil, desdePerfil }

/// Mientras vuela, la mascota de Perfil y la flotante se ocultan: solo se
/// ve la que viaja.
class VueloMascotaController extends Notifier<VueloMascota> {
  @override
  VueloMascota build() => VueloMascota.quieta;

  void poner(VueloMascota v) => state = v;
}

final vueloMascotaProvider =
    NotifierProvider<VueloMascotaController, VueloMascota>(
      VueloMascotaController.new,
    );

/// Marca el lugar de la mascota en Perfil (destino u origen del vuelo).
final anclaMascotaPerfil = GlobalKey(debugLabel: 'ancla-mascota-perfil');

/// Duración del vuelo.
const duracionVueloMascota = Duration(milliseconds: 720);

/// La mascota en pleno vuelo de [desde] a [hasta] (coordenadas del
/// contenedor) según [progreso] (0→1): sube en arco, se estira al avanzar,
/// gira un poco y aterriza con un pequeño rebote.
class MascotaEnVuelo extends StatelessWidget {
  const MascotaEnVuelo({
    super.key,
    required this.semilla,
    required this.desde,
    required this.hasta,
    required this.progreso,
  });

  final String semilla;
  final Rect desde;
  final Rect hasta;
  final Animation<double> progreso;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progreso,
      builder: (context, _) {
        final t = progreso.value;
        final avance = Curves.easeInOutCubic.transform(t);
        // Arco: el punto de control queda por encima del trayecto.
        final a = desde.center;
        final b = hasta.center;
        final distancia = (b - a).distance;
        final control =
            Offset((a.dx + b.dx) / 2, math.min(a.dy, b.dy)) -
            Offset(0, distancia * 0.25 + 24);
        final u = 1 - avance;
        final centro =
            a * (u * u) + control * (2 * u * avance) + b * (avance * avance);
        // Tamaño con rebote al aterrizar.
        final lado =
            desde.width +
            (hasta.width - desde.width) * Curves.easeOutBack.transform(t);
        // Se estira a media carrera y gira hacia donde va.
        final estiro = math.sin(math.pi * t) * 0.12;
        final giro = math.sin(math.pi * t) * 0.18 * (b.dx < a.dx ? -1 : 1);
        return Positioned(
          left: centro.dx - lado / 2,
          top: centro.dy - lado / 2,
          width: lado,
          height: lado,
          child: IgnorePointer(
            child: Transform.rotate(
              angle: giro,
              child: Transform.scale(
                scaleX: 1 - estiro,
                scaleY: 1 + estiro,
                child: MascotaAvatar(
                  semilla: semilla,
                  size: lado,
                  gesto: GestoMascota.feliz,
                  animada: true,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
