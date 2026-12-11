import 'package:flutter/foundation.dart';

/// Lo que ocurre al abrir un aviso. Es un tipo cerrado: `app/avisos` lo
/// resuelve con un `switch` exhaustivo y el compilador avisa si falta un
/// destino.
@immutable
sealed class AccionAviso {
  const AccionAviso();
}

/// Abre el detalle de una solicitud de vacaciones.
final class AbrirSolicitud extends AccionAviso {
  const AbrirSolicitud(this.solicitudId);

  final int solicitudId;

  @override
  bool operator ==(Object other) =>
      other is AbrirSolicitud && other.solicitudId == solicitudId;

  @override
  int get hashCode => solicitudId.hashCode;
}

/// Muestra la actualización anunciada (por su `versionCode`).
final class VerActualizacion extends AccionAviso {
  const VerActualizacion(this.versionCode);

  final int versionCode;

  @override
  bool operator ==(Object other) =>
      other is VerActualizacion && other.versionCode == versionCode;

  @override
  int get hashCode => versionCode.hashCode;
}
