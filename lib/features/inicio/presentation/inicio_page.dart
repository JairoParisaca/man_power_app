import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/tokens/app_spacing.dart';
import '../../../core/utils/business_day.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../shared/presentation/async_value_view.dart';
import '../../../shared/presentation/empleado_header.dart';
import '../../../shared/presentation/refrescar.dart';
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
          refrescarTodo(ref);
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
        : (
            marcaciones == 1
                ? '1 marcación hoy'
                : '$marcaciones marcaciones hoy',
            Icons.check_circle_outline_rounded,
          );
  }
  for (final t in tramos) {
    final nombre = etiquetaTramo(t);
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
    // Plantilla mientras la API no calcula los tramos de hoy.
    final plantilla =
        ref.watch(tramosReferenciaProvider).value ?? const <TramoJornada>[];
    final colors = context.colors;
    final variant = colors.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Hoy',
          large: true,
          trailing: CaptionText(Fmt.shortDay(ref.watch(businessDayProvider))),
        ),
        const SizedBox(height: AppSpacing.lg),
        AsyncValueView(
          value: jornada,
          onRetry: () => refrescarAsistencias(ref),
          data: (dia) {
            final marcas = marcaciones.value?.data ?? const <Marcacion>[];
            // El contador usa el total de la API, no el tamaño de la página.
            final (estado, icono) = _estadoHoy(
              dia,
              marcaciones.value?.total ?? marcas.length,
            );
            final entrada = dia?.entradaEsperada;
            final salida = dia?.salidaEsperada;
            final tramos = dia?.tramos ?? const <TramoJornada>[];

            final pausa = pausaEntreTramos(
              tramos.isNotEmpty ? tramos : plantilla,
            );
            final dispositivo = marcas.isEmpty
                ? null
                : marcas.first.dispositivo;
            final origen =
                dispositivo ?? dia?.horarioNombre ?? 'Sin horario asignado';
            // En pantallas angostas se recorta el origen, nunca el almuerzo.
            final almuerzo = pausa == null
                ? null
                : ' · Almuerzo ${Fmt.timeRange(pausa.$1, pausa.$2, sep: '–')}';
            final estiloContexto = context.text.bodyMedium?.copyWith(
              color: variant,
            );

            return TapScale(
              onTap: dia == null
                  ? null
                  : () => showDetalleJornadaSheet(context, dia),
              child: Column(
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
                            Row(
                              children: [
                                Icon(
                                  Icons.fingerprint_rounded,
                                  size: 16,
                                  color: variant,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: _LineaContexto(
                                    origen: origen,
                                    almuerzo: almuerzo,
                                    style: estiloContexto,
                                  ),
                                ),
                              ],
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
                  const SizedBox(height: AppSpacing.lg),
                  if (tramos.isNotEmpty)
                    MarcasEnPildoras.deTramos(tramos)
                  else if (marcaciones.hasError && !marcaciones.hasValue)
                    Text(
                      'No se pudieron cargar las marcaciones de hoy.',
                      style: context.mono(colors.error),
                    )
                  else if (marcas.isNotEmpty || plantilla.isNotEmpty)
                    // Sin tramos calculados, las marcas se muestran como
                    // horas: su orden no dice si son entradas o salidas.
                    MarcasEnPildoras.deMarcas([
                      for (final m in marcas.reversed) m.fecha,
                    ], plantilla.isEmpty ? 2 : plantilla.length * 2)
                  else
                    Text(
                      'Aún no hay marcaciones registradas hoy.',
                      style: context.mono(variant),
                    ),
                ],
              ),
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
              return CaptionText(
                data.visible
                    ? 'No tienes una cuenta activa de vacaciones.'
                    : 'No tienes permiso para ver tu saldo de vacaciones.',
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
                          value: Fmt.dias(saldo.saldo),
                          label:
                              'Saldo de ${Fmt.number(saldo.anual)} asignados',
                          valueStyle: context.text.displayMedium,
                          valueColor: saldo.saldo < 0
                              ? colors.error
                              : colors.primary,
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
                        mostrarEstado: true,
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
    final hoy = ref.watch(businessDayProvider);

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
                      d.visibleEnListas &&
                      d.tramos.isNotEmpty &&
                      !DateUtils.isSameDay(d.fecha, hoy),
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
                          TramosCompactos(tramos: d.tramos),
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

/// "Biométrico principal · Almuerzo 12:00–13:00" en una línea: si no cabe se
/// recorta el origen y el almuerzo queda entero (salvo que ni él solo quepa).
class _LineaContexto extends StatelessWidget {
  const _LineaContexto({required this.origen, this.almuerzo, this.style});

  final String origen;
  final String? almuerzo;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    Text linea(String t) =>
        Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    final extra = almuerzo;
    if (extra == null) return linea(origen);
    return LayoutBuilder(
      builder: (context, c) {
        final medida = TextPainter(
          text: TextSpan(text: extra, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final cabe = medida.width < c.maxWidth * 0.8;
        medida.dispose();
        return Row(
          children: [
            Flexible(child: linea(origen)),
            if (cabe) linea(extra) else Flexible(child: linea(extra)),
          ],
        );
      },
    );
  }
}
