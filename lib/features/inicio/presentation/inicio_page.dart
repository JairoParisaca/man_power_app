import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/tokens/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../shared/domain/empleado.dart';
import '../../../shared/presentation/async_value_view.dart';
import '../../../shared/presentation/empleado_header.dart';
import '../../asistencias/domain/asistencia.dart';
import '../../asistencias/presentation/asistencias_providers.dart';
import '../../asistencias/presentation/widgets/estado_asistencia_label.dart';
import '../../asistencias/presentation/widgets/marcas_del_dia.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../vacaciones/presentation/solicitar_vacaciones_sheet.dart';
import '../../vacaciones/presentation/vacaciones_providers.dart';
import '../../vacaciones/presentation/widgets/solicitud_tile.dart';

/// Inicio: jornada de hoy, resumen de vacaciones y asistencias recientes.
class InicioPage extends ConsumerWidget {
  const InicioPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PageScaffold(
      header: const EmpleadoHeader(),
      body: RefreshIndicator.adaptive(
        onRefresh: () async {
          ref.invalidate(vacacionesProvider);
          ref.invalidate(historialAsistenciasProvider);
          await ref.read(historialAsistenciasProvider.future);
        },
        child: const PageScrollView(
          children: [
            _JornadaHoySection(),
            _VacacionesSection(),
            _AsistenciasRecientesSection(),
          ],
        ),
      ),
    );
  }
}

// ── Jornada de hoy ─────────────────────────────────────────────────────────

/// Presentación del estado de la jornada según la siguiente marca.
class _EstadoJornadaUi {
  const _EstadoJornadaUi(
    this.estado,
    this.iconoEstado,
    this.accion,
    this.iconoAccion,
  );

  final String estado;
  final IconData iconoEstado;
  final String accion;
  final IconData iconoAccion;

  static _EstadoJornadaUi de(JornadaHoy j) => switch (j.siguienteMarca) {
    TipoMarca.entradaManana => const _EstadoJornadaUi(
      'Entrada mañana pendiente',
      Icons.radio_button_unchecked_rounded,
      'Checar entrada mañana',
      Icons.fingerprint_rounded,
    ),
    TipoMarca.salidaAlmuerzo => const _EstadoJornadaUi(
      'Turno mañana activo',
      Icons.check_circle_outline_rounded,
      'Checar salida almuerzo',
      Icons.restaurant_rounded,
    ),
    TipoMarca.entradaTarde => const _EstadoJornadaUi(
      'En horario de almuerzo',
      Icons.restaurant_rounded,
      'Checar entrada tarde',
      Icons.fingerprint_rounded,
    ),
    TipoMarca.salidaTarde => const _EstadoJornadaUi(
      'Turno tarde activo',
      Icons.check_circle_outline_rounded,
      'Checar salida tarde',
      Icons.logout_rounded,
    ),
    null => const _EstadoJornadaUi(
      'Jornada completada',
      Icons.task_alt_rounded,
      'Reiniciar jornada',
      Icons.refresh_rounded,
    ),
  };
}

class _JornadaHoySection extends ConsumerWidget {
  const _JornadaHoySection();

  /// Texto grande: horario, hora de la última marca o total trabajado.
  String _titular(JornadaHoy j, Jornada horario) {
    if (j.marcas.isEmpty) return Fmt.timeRange(horario.entrada, horario.salida);
    if (j.completada) {
      int min(TimeOfDay t) => t.hour * 60 + t.minute;
      final m = j.marcas;
      final total =
          (min(m[TipoMarca.salidaAlmuerzo]!) -
              min(m[TipoMarca.entradaManana]!)) +
          (min(m[TipoMarca.salidaTarde]!) - min(m[TipoMarca.entradaTarde]!));
      final h = total ~/ 60;
      final r = (total % 60).toString().padLeft(2, '0');
      return '${h}h ${r}m';
    }
    final ultima = TipoMarca.values.lastWhere(j.marcas.containsKey);
    return Fmt.time12(j.marcas[ultima]!);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final empleado = ref.watch(empleadoActualProvider);
    final jornada = ref.watch(jornadaHoyProvider);
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Hoy',
          large: true,
          trailing: CaptionText(Fmt.shortDay(DateTime.now())),
        ),
        const SizedBox(height: AppSpacing.lg),
        AsyncValueView(
          value: jornada,
          data: (j) {
            final ui = _EstadoJornadaUi.de(j);
            final h = empleado.jornada;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedSwitcher(
                            duration: AppMotion.stateChange,
                            child: StatusLabel(
                              key: ValueKey(ui.estado),
                              label: ui.estado,
                              icon: ui.iconoEstado,
                              color: colors.primary,
                              iconSize: 16,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _titular(j, h),
                            style: context.text.displayMedium?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Almuerzo ${Fmt.timeRange(h.inicioAlmuerzo, h.finAlmuerzo)} · '
                            '${empleado.sede}',
                            style: context.text.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      Icons.schedule_rounded,
                      size: 24,
                      color: colors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(),
                const SizedBox(height: AppSpacing.md),
                MarcasDelDia(marcas: j.marcas),
                const SizedBox(height: AppSpacing.md),
                PrimaryButton(
                  label: ui.accion,
                  icon: ui.iconoAccion,
                  size: ButtonSize.compact,
                  loading: jornada.isLoading,
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    ref.read(jornadaHoyProvider.notifier).checar();
                  },
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

// ── Vacaciones ─────────────────────────────────────────────────────────────

class _VacacionesSection extends ConsumerWidget {
  const _VacacionesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(vacacionesProvider);
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Vacaciones',
          trailing: LinkButton(
            label: 'Solicitar días',
            onPressed: () => showSolicitarVacacionesSheet(context),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AsyncValueView(
          value: estado,
          data: (data) {
            final saldo = data.saldo;
            final ultima = data.ultimaSolicitud;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: StatValue(
                          value: Fmt.days(saldo.disponibles),
                          label: 'Disponibles de ${saldo.asignados} asignados',
                          valueStyle: context.text.displayMedium,
                          valueColor: colors.primary,
                        ),
                      ),
                      StatValue(
                        value: '${saldo.pedidos}',
                        label: 'Pedido',
                        crossAxisAlignment: CrossAxisAlignment.end,
                      ),
                      const SizedBox(width: AppSpacing.xl),
                      StatValue(
                        value: '${saldo.asignados}',
                        label: 'Anual',
                        crossAxisAlignment: CrossAxisAlignment.end,
                      ),
                    ],
                  ),
                ),
                if (ultima != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  const Divider(),
                  const SizedBox(height: AppSpacing.md),
                  SolicitudResumen(solicitud: ultima, folioPrimero: true),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

// ── Asistencias recientes ──────────────────────────────────────────────────

class _AsistenciasRecientesSection extends ConsumerWidget {
  const _AsistenciasRecientesSection();

  static const _maximo = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historial = ref.watch(historialAsistenciasProvider);
    final variant = context.colors.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Asistencias recientes',
          trailing: LinkButton(
            label: 'Ver todas',
            onPressed: () => context.go(AppRoutes.asistencias),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AsyncValueView(
          value: historial,
          data: (registros) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, r) in registros.take(_maximo).indexed) ...[
                if (i > 0) const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              Fmt.longDay(r.fecha),
                              style: context.text.titleMedium,
                            ),
                          ),
                          EstadoAsistenciaLabel(estado: r.estado),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${Fmt.time(r.marca(TipoMarca.entradaManana))}–'
                        '${Fmt.time(r.marca(TipoMarca.salidaAlmuerzo))} · '
                        '${Fmt.time(r.marca(TipoMarca.entradaTarde))}–'
                        '${Fmt.time(r.marca(TipoMarca.salidaTarde))}',
                        style: context.mono(variant),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
