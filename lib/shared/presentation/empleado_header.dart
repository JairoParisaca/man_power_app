import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/theme/tokens/app_spacing.dart';
import '../../core/widgets/widgets.dart';
import '../../features/auth/presentation/auth_controller.dart';

/// Barra superior de las pestañas principales: logo, empleado y tema.
class EmpleadoHeader extends ConsumerWidget {
  const EmpleadoHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final empleado = ref.watch(empleadoActualProvider);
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
                empleado.nombreCompleto,
                style: context.text.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text.rich(
                TextSpan(
                  text: '${empleado.area} · ',
                  children: [
                    TextSpan(
                      text: empleado.codigoVisible,
                      style: const TextStyle(
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                style: context.text.labelMedium?.copyWith(color: variant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        const ThemeToggle(),
      ],
    );
  }
}
