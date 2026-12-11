import 'package:flutter/material.dart';

import '../../features/vacaciones/presentation/detalle_solicitud_sheet.dart';
import '../../shared/domain/avisos/aviso.dart';

/// Resuelve la acción de un aviso. El `switch` es exhaustivo: una acción
/// nueva no compila hasta conectarla aquí.
void ejecutarAccionAviso(BuildContext context, AccionAviso accion) {
  switch (accion) {
    case AbrirSolicitud(:final solicitudId):
      showDetalleSolicitudSheet(context, solicitudId);
    case VerActualizacion():
      // Prototipo: el actualizador llega en la Fase 2.
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Actualizar desde la app: próximamente')),
      );
  }
}
