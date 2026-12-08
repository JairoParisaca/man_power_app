import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/tokens/app_spacing.dart';
import '../../../core/utils/business_clock.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../shared/presentation/async_value_view.dart';
import '../../../shared/presentation/empleado_header.dart';
import '../../asistencias/domain/asistencia.dart';
import '../../asistencias/presentation/asistencias_providers.dart';
import '../../asistencias/presentation/widgets/detalle_jornada_sheet.dart';
import '../../asistencias/presentation/widgets/estado_asistencia_label.dart';
import '../../asistencias/presentation/widgets/tramos_del_dia.dart';
import '../../auth/domain/usuario.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../vacaciones/presentation/detalle_solicitud_sheet.dart';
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
          refrescarAsistencias(ref);
          await ref.read(
            reporteAsistenciasProvider(ref.read(periodoRecienteProvider))
                .future,
          );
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

/// Estado visible de hoy según los tramos registrados.
(String, IconData) _estadoHoy(DiaAsistencia? dia, int marcaciones) {
  final tramos = dia?.tramos ?? const <TramoJornada>[];
  if (tramos.isEmpty) {
    return marcaciones == 0
        ? ('Sin marcaciones hoy', Icons.radio_button_unchecked_rounded)
        : ('$marcaciones marcaciones hoy', Icons.check_circle_outline_rounded);
  }
  for (final t in tramos) {
    final nombre = t.nombre.toLowerCase();
    if (t.entradaRegistrada == null) {
      return (
        'Entrada $nombre pendiente',
        Icons.radio_button_unchecked_rounded,
      );
    }
    if (t.salidaRegistrada == null) {
      return ('Turno $nombre activo', Icons.check_circle_outline_rounded);
    }
  }
  return ('Jornada completada', Icons.task_alt_rounded);
}

class _JornadaHoySection extends ConsumerWidget {
  const _JornadaHoySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jornada = ref.watch(jornadaHoyProvider);
    final marcaciones = ref.watch(marcacionesHoyProvider);
    final colors = context.colors;
    final variant = colors.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Hoy',
          large: true,
          trailing: CaptionText(Fmt.shortDay(BusinessClock.today())),
        ),
        const SizedBox(height: AppSpacing.lg),
        AsyncValueView(
          value: jornada,
          onRetry: () => refrescarAsistencias(ref),
          data: (dia) {
            final marcas = marcaciones.value?.data ?? const <Marcacion>[];
            final (estado, icono) = _estadoHoy(dia, marcas.length);
            final entrada = dia?.entradaEsperada;
            final salida = dia?.salidaEsperada;
            final tramos = dia?.tramos ?? const <TramoJornada>[];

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
                              key: ValueKey(estado),
                              label: estado,
                              icon: icono,
                              color: colors.primary,
                              iconSize: 16,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            (entrada == null || salida == null)
                                ? 'Sin horario'
                                : Fmt.timeRange(entrada, salida),
                            style: context.text.displayMedium?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            [
                              ?dia?.horarioNombre,
                              for (final t in tramos)
                                '${t.nombre} ${Fmt.timeRange(t.inicioEsperado, t.finEsperado, sep: '–')}',
                            ].join(' · '),
                            style: context.text.bodyMedium?.copyWith(
                              color: variant,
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
                if (tramos.isNotEmpty)
                  TramosDelDia(tramos: tramos)
                else
                  Text(
                    marcas.isEmpty
                        ? 'Aún no hay marcaciones registradas hoy.'
                        : marcas.reversed
                              .map((m) => Fmt.clock(m.fecha))
                              .join(' · '),
                    style: context.mono(variant),
                  ),
                const SizedBox(height: AppSpacing.md),
                _MarcacionBiometrico(marcas: marcas, dia: dia),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Las marcas se registran en el biométrico; aquí solo se informa la última.
class _MarcacionBiometrico extends StatelessWidget {
  const _MarcacionBiometrico({required this.marcas, required this.dia});

  final List<Marcacion> marcas;
  final DiaAsistencia? dia;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ultima = marcas.isEmpty ? null : marcas.first;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: AppRadius.lgAll,
      ),
      child: Row(
        children: [
          Icon(Icons.fingerprint_rounded, color: colors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Marca en el biométrico', style: context.text.titleSmall),
                CaptionText(
                  ultima == null
                      ? 'Sin marcaciones hoy'
                      : 'Última ${Fmt.clock(ultima.fecha)} · '
                            '${ultima.dispositivo ?? 'Dispositivo'} · '
                            '${marcas.length} hoy',
                ),
              ],
            ),
          ),
          if (dia != null)
            LinkButton(
              label: 'Detalle',
              small: true,
              onPressed: () => showDetalleJornadaSheet(context, dia!),
            ),
        ],
      ),
    );
  }
}

// ── Vacaciones ─────────────────────────────────────────────────────────────

class _VacacionesSection extends ConsumerWidget {
  const _VacacionesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(vacacionesProvider);
    final usuario = ref.watch(usuarioActualProvider);
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Vacaciones',
          trailing: usuario.puede(PermisoVacaciones.crear)
              ? LinkButton(
                  label: 'Solicitar días',
                  onPressed: () => showSolicitarVacacionesSheet(context),
                )
              : null,
        ),
        const SizedBox(height: AppSpacing.md),
        AsyncValueView(
          value: estado,
          onRetry: () => ref.invalidate(vacacionesProvider),
          data: (data) {
            final saldo = data.saldo;
            final ultima = data.ultimaSolicitud;
            if (saldo == null) {
              return const CaptionText(
                'No tienes una cuenta activa de vacaciones.',
              );
            }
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
                          value: Fmt.dias(saldo.disponibles),
                          label:
                              'Disponibles de ${Fmt.number(saldo.anual)} asignados',
                          valueStyle: context.text.displayMedium,
                          valueColor: colors.primary,
                        ),
                      ),
                      StatValue(
                        value: Fmt.number(saldo.pendientes),
                        label: 'Pedido',
                        crossAxisAlignment: CrossAxisAlignment.end,
                      ),
                      const SizedBox(width: AppSpacing.xl),
                      StatValue(
                        value: Fmt.number(saldo.anual),
                        label: 'Anual',
                        crossAxisAlignment: CrossAxisAlignment.end,
                      ),
                    ],
                  ),
                ),
                if (ultima != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  const Divider(),
                  TapScale(
                    onTap: () => showDetalleSolicitudSheet(context, ultima.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      child: SolicitudResumen(
                        solicitud: ultima,
                        folioPrimero: true,
                      ),
                    ),
                  ),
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
    final reporte = ref.watch(
      reporteAsistenciasProvider(ref.watch(periodoRecienteProvider)),
    );
    final variant = context.colors.onSurfaceVariant;
    final hoy = BusinessClock.today();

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
          value: reporte,
          onRetry: () => refrescarAsistencias(ref),
          data: (r) {
            // Días anteriores a hoy que tengan jornada (no libres).
            final recientes = r.diasRecientes
                .where(
                  (d) =>
                      d.tramos.isNotEmpty && !DateUtils.isSameDay(d.fecha, hoy),
                )
                .take(_maximo)
                .toList();
            if (recientes.isEmpty) {
              return const CaptionText(
                'Sin jornadas registradas recientemente.',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, d) in recientes.indexed) ...[
                  if (i > 0) const Divider(),
                  TapScale(
                    onTap: () => showDetalleJornadaSheet(context, d),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  Fmt.longDay(d.fecha),
                                  style: context.text.titleMedium,
                                ),
                              ),
                              EstadoAsistenciaLabel(dia: d),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            rangoTramos(d.tramos),
                            style: context.mono(variant),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
