import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_info.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/tokens/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../shared/domain/empleado.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../vacaciones/presentation/vacaciones_providers.dart';
import '../domain/recordatorios.dart';
import 'perfil_providers.dart';

class PerfilPage extends ConsumerWidget {
  const PerfilPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final empleado = ref.watch(empleadoActualProvider);

    return PageScaffold(
      headerContentHeight: 34,
      header: Row(
        children: [
          Expanded(child: Text('Perfil', style: context.text.headlineLarge)),
          const AppLogo(width: 48, height: 28),
        ],
      ),
      body: PageScrollView(
        topPadding: AppSpacing.sm,
        children: [
          _Encabezado(empleado: empleado),
          const _Apariencia(),
          _RecordatoriosSection(empleado: empleado),
          const _Cuenta(),
        ],
      ),
    );
  }
}

class _Encabezado extends ConsumerWidget {
  const _Encabezado({required this.empleado});

  final Empleado empleado;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final disponibles = ref.watch(vacacionesProvider).value?.saldo.disponibles;
    final variant = colors.onSurfaceVariant;

    Widget dato(String valor, String etiqueta, Color color) => Expanded(
      child: Column(
        children: [
          Text(valor, style: context.mono(color), textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.xs),
          Text(
            etiqueta,
            style: context.text.labelSmall?.copyWith(color: variant),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Text(
              empleado.iniciales,
              style: context.text.headlineMedium?.copyWith(color: Colors.white),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(empleado.nombreCompleto, style: context.text.headlineMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${empleado.area} · ${empleado.codigoVisible} · ${empleado.sede}',
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(color: variant),
          ),
          const SizedBox(height: AppSpacing.xs),
          CaptionText(empleado.correo),
          const SizedBox(height: AppSpacing.md + AppSpacing.sm),
          Row(
            children: [
              dato(
                Fmt.timeRange(
                  empleado.jornada.entrada,
                  empleado.jornada.salida,
                  sep: '–',
                ),
                'Jornada',
                colors.onSurface,
              ),
              const SizedBox(width: AppSpacing.sm),
              dato(
                disponibles == null ? '—' : Fmt.days(disponibles),
                'Vacaciones',
                colors.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              dato('4 marcas', 'Asistencia', colors.onSurface),
            ],
          ),
        ],
      ),
    );
  }
}

class _Apariencia extends StatelessWidget {
  const _Apariencia();

  @override
  Widget build(BuildContext context) {
    return const GroupedList(
      header: 'Apariencia',
      children: [
        GroupedTile(
          icon: Icons.dark_mode_outlined,
          title: 'Modo oscuro',
          trailing: ThemeToggle(withIcons: false),
        ),
      ],
    );
  }
}

class _RecordatoriosSection extends ConsumerWidget {
  const _RecordatoriosSection({required this.empleado});

  final Empleado empleado;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordatorios = ref.watch(recordatoriosProvider).value;
    if (recordatorios == null) return const SizedBox.shrink();
    final controller = ref.read(recordatoriosProvider.notifier);
    final j = empleado.jornada;
    final aviso = TimeOfDay(
      hour: j.entrada.hour,
      minute: j.entrada.minute - 5 < 0 ? 0 : j.entrada.minute - 5,
    );

    Widget toggle(
      bool valor,
      Recordatorios Function(Recordatorios, bool) cambio,
    ) => AppToggle(
      value: valor,
      onChanged: (v) => controller.actualizar((r) => cambio(r, v)),
    );

    return GroupedList(
      header: 'Recordatorios',
      children: [
        GroupedTile(
          icon: Icons.alarm_rounded,
          title: 'Entrada mañana',
          subtitle: 'Avisar a las ${Fmt.time12(aviso)}',
          trailing: toggle(
            recordatorios.entradaManana,
            (r, v) => r.copyWith(entradaManana: v),
          ),
        ),
        GroupedTile(
          icon: Icons.restaurant_rounded,
          title: 'Almuerzo',
          subtitle: Fmt.timeRange(j.inicioAlmuerzo, j.finAlmuerzo),
          trailing: toggle(
            recordatorios.almuerzo,
            (r, v) => r.copyWith(almuerzo: v),
          ),
        ),
        GroupedTile(
          icon: Icons.beach_access_outlined,
          title: 'Estado de vacaciones',
          trailing: toggle(
            recordatorios.estadoVacaciones,
            (r, v) => r.copyWith(estadoVacaciones: v),
          ),
        ),
      ],
    );
  }
}

class _Cuenta extends ConsumerWidget {
  const _Cuenta();

  Future<void> _cerrarSesion(BuildContext context, WidgetRef ref) async {
    final confirmar = await showConfirmDialog(
      context,
      title: '¿Cerrar sesión?',
      message: 'Tendrás que ingresar de nuevo tu usuario y contraseña.',
      confirmLabel: 'Cerrar sesión',
      destructive: true,
    );
    if (confirmar) await ref.read(authControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final variant = colors.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Cuenta'),
        const SizedBox(height: AppSpacing.md),
        GroupedList(
          children: [
            GroupedTile(
              icon: Icons.info_outline_rounded,
              iconColor: variant,
              title: 'Versión de la app',
              trailing: Text(AppInfo.version, style: context.mono(variant)),
            ),
            GroupedTile(
              icon: Icons.code_rounded,
              iconColor: variant,
              title: 'Publicado por',
              trailing: Text(AppInfo.publisher, style: context.mono(variant)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        TapScale(
          onTap: () => _cerrarSesion(context, ref),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.logout_rounded, size: 20, color: colors.error),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Cerrar sesión',
                  style: context.text.labelLarge?.copyWith(color: colors.error),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
