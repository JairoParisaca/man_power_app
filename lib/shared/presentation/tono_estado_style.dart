import 'package:flutter/material.dart';

import '../../core/extensions/context_extensions.dart';
import '../domain/tono_estado.dart';

/// Color e ícono de cada [TonoEstado] según el tema actual.
extension TonoEstadoStyle on TonoEstado {
  Color color(BuildContext context) => switch (this) {
    TonoEstado.positivo => context.kais.onTime,
    TonoEstado.negativo => context.kais.late,
    TonoEstado.advertencia => context.kais.warning,
    TonoEstado.informativo => context.colors.primary,
    TonoEstado.neutro => context.colors.onSurfaceVariant,
  };

  IconData get icon => switch (this) {
    TonoEstado.positivo => Icons.check_circle_outline_rounded,
    TonoEstado.negativo => Icons.schedule_rounded,
    TonoEstado.advertencia => Icons.error_outline_rounded,
    TonoEstado.informativo => Icons.info_outline_rounded,
    TonoEstado.neutro => Icons.remove_circle_outline_rounded,
  };
}
