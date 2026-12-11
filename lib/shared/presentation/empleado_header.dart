import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/theme/tokens/app_spacing.dart';
import '../../core/widgets/widgets.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/avisos/presentation/campana_avisos.dart';
import '../../features/vacaciones/presentation/vacaciones_providers.dart';

/// "Contabilidad · #1042": departamento (si otra pantalla ya cargó el
/// historial de vacaciones) y número de empleado. Sin departamento se usa el
/// rol de `/auth/me`. El encabezado no descarga el historial por su cuenta.
final subtituloEmpleadoProvider = Provider.autoDispose<String>((ref) {
  final usuario = ref.watch(usuarioActualProvider);
  final departamento = ref.watch(departamentoProvider);
  return [
    departamento ?? usuario.nombreRoles,
    if (usuario.empleadoId != null) '#${usuario.empleadoId}',
  ].join(' · ');
});

/// Barra superior de las pestañas principales: logo, empleado y tema.
class EmpleadoHeader extends ConsumerWidget {
  const EmpleadoHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuario = ref.watch(usuarioActualProvider);
    final subtitulo = ref.watch(subtituloEmpleadoProvider);
    final variant = context.colors.onSurfaceVariant;

    return Row(
      children: [
        const AppLogo(width: 56, height: 32),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                usuario.nombreCompleto,
                style: context.text.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                subtitulo,
                style: context.text.labelMedium?.copyWith(
                  color: variant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        // Con la mascota apagada, los avisos se abren desde aquí.
        const CampanaAvisos(),
        const SizedBox(width: AppSpacing.md),
        const ThemeToggle(),
      ],
    );
  }
}
