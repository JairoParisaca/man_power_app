import 'local_notifications.dart';

/// IDs de notificación de la app, en un solo lugar para que no choquen:
/// entrada 1001–1005 y almuerzo 1101–1105 (por día de la semana) y
/// solicitudes de vacaciones 20000 + id de la solicitud y versión nueva
/// 19000 (fuera del rango de solicitudes).
abstract final class IdsNotificaciones {
  /// Días con recordatorios de jornada: lunes a viernes.
  static const diasLaborables = [
    DateTime.monday,
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
    DateTime.friday,
  ];

  static int entrada(int dia) => 1000 + dia;
  static int almuerzo(int dia) => 1100 + dia;
  static int solicitud(int solicitudId) => 20000 + solicitudId % 100000;
  static const actualizacion = 19000;
}

/// Cancela todos los recordatorios de jornada (p. ej. al cerrar sesión).
Future<void> cancelarRecordatorios(LocalNotifications n) async {
  for (final d in IdsNotificaciones.diasLaborables) {
    await n.cancelar(IdsNotificaciones.entrada(d));
    await n.cancelar(IdsNotificaciones.almuerzo(d));
  }
}
