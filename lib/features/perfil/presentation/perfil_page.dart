import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_info.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/tokens/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../shared/presentation/empleado_header.dart';
import '../../asistencias/domain/asistencia.dart';
import '../../asistencias/presentation/asistencias_providers.dart';
import '../../auth/domain/usuario.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../vacaciones/presentation/vacaciones_providers.dart';
import '../domain/recordatorios.dart';
import 'perfil_providers.dart';

class PerfilPage extends ConsumerWidget {
  const PerfilPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuario = ref.watch(usuarioActualProvider);
    final hoy = ref.watch(jornadaHoyProvider).value;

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
          _Encabezado(usuario: usuario, hoy: hoy),
          const _Apariencia(),
          _RecordatoriosSection(hoy: hoy),
          _Cuenta(usuario: usuario),
        ],
      ),
    );
  }
}

class _Encabezado extends ConsumerWidget {
  const _Encabezado({required this.usuario, required this.hoy});

  final Usuario usuario;
  final DiaAsistencia? hoy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final variant = colors.onSurfaceVariant;
    final disponibles = ref.watch(
      vacacionesProvider.select((v) => v.value?.saldo?.disponibles),
    );
    final marcas = ref.watch(marcacionesHoyProvider).value?.total;
    final subtitulo = ref.watch(subtituloEmpleadoProvider);
    final entrada = hoy?.entradaEsperada;
    final salida = hoy?.salidaEsperada;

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
              usuario.iniciales,
              style: context.text.headlineMedium?.copyWith(color: Colors.white),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            usuario.nombreCompleto,
            textAlign: TextAlign.center,
            style: context.text.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitulo,
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(color: variant),
          ),
          const SizedBox(height: AppSpacing.xs),
          CaptionText(usuario.email ?? '@${usuario.username}'),
          const SizedBox(height: AppSpacing.md + AppSpacing.sm),
          Row(
            children: [
              dato(
                (entrada == null || salida == null)
                    ? '—'
                    : Fmt.timeRange(entrada, salida, sep: '–'),
                'Jornada',
                colors.onSurface,
              ),
              const SizedBox(width: AppSpacing.sm),
              dato(
                disponibles == null ? '—' : Fmt.dias(disponibles),
                'Vacaciones',
                colors.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              dato(
                marcas == null
                    ? '—'
                    : '$marcas ${marcas == 1 ? 'marca' : 'marcas'}',
                'Asistencia',
                colors.onSurface,
              ),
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
  const _RecordatoriosSection({required this.hoy});

  /// Jornada de hoy: de ahí salen la hora de entrada y el almuerzo.
  final DiaAsistencia? hoy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordatorios = ref.watch(recordatoriosProvider).value;
    if (recordatorios == null) return const SizedBox.shrink();
    final controller = ref.read(recordatoriosProvider.notifier);

    final tramos = hoy?.tramos ?? const <TramoJornada>[];
    final entrada = tramos.isNotEmpty
        ? tramos.first.inicioEsperado
        : hoy?.entradaEsperada;
    final aviso = entrada == null
        ? null
        : TimeOfDay.fromDateTime(
            DateTime(
              2000,
              1,
              1,
              entrada.hour,
              entrada.minute,
            ).subtract(const Duration(minutes: 5)),
          );
    final almuerzo = tramos.length >= 2
        ? Fmt.timeRange(tramos[0].finEsperado, tramos[1].inicioEsperado)
        : null;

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
          subtitle: aviso == null ? null : 'Avisar a las ${Fmt.time12(aviso)}',
          trailing: toggle(
            recordatorios.entradaManana,
            (r, v) => r.copyWith(entradaManana: v),
          ),
        ),
        GroupedTile(
          icon: Icons.restaurant_rounded,
          title: 'Almuerzo',
          subtitle: almuerzo,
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
  const _Cuenta({required this.usuario});

  final Usuario usuario;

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
    final estadoColor = usuario.activo ? context.kais.onTime : colors.error;
    final estado =
        '${usuario.estado[0].toUpperCase()}${usuario.estado.substring(1)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Cuenta'),
        const SizedBox(height: AppSpacing.md),
        GroupedList(
          children: [
            GroupedTile(
              icon: Icons.verified_user_outlined,
              title: usuario.nombreRoles,
              subtitle:
                  '${usuario.resumenPermisos} · Rol ${usuario.rol} · '
                  'Usuario ${usuario.username}',
              trailing: Text(
                estado,
                style: context.text.labelMedium?.copyWith(color: estadoColor),
              ),
            ),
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
