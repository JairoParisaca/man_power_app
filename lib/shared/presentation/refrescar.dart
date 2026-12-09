import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/asistencias/presentation/asistencias_providers.dart';
import '../../features/vacaciones/presentation/vacaciones_providers.dart';

/// Recarga los datos privados en uso: deslizar en Inicio y volver del
/// segundo plano usan el mismo camino. Solo se piden de nuevo las consultas
/// que alguna pantalla está mostrando.
void refrescarTodo(WidgetRef ref) {
  ref.invalidate(vacacionesProvider);
  refrescarAsistencias(ref);
}
