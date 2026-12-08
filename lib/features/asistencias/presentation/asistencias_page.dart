import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/tokens/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../shared/presentation/async_value_view.dart';
import '../../../shared/presentation/empleado_header.dart';
import '../domain/asistencia.dart';
import 'asistencias_providers.dart';
import 'widgets/detalle_jornada_sheet.dart';
import 'widgets/estado_asistencia_label.dart';
import 'widgets/tramos_del_dia.dart';

enum _Vista { jornadas, marcaciones }

enum _FiltroJornada { todas, completas, conAtraso }

/// Asistencias del mes: resumen, jornadas por tramos y marcaciones crudas.
class AsistenciasPage extends ConsumerStatefulWidget {
  const AsistenciasPage({super.key});

  @override
  ConsumerState<AsistenciasPage> createState() => _AsistenciasPageState();
}

class _AsistenciasPageState extends ConsumerState<AsistenciasPage> {
  _Vista _vista = _Vista.jornadas;
  _FiltroJornada _filtro = _FiltroJornada.todas;
  int _pagina = 1;

  bool _coincide(DiaAsistencia d) => switch (_filtro) {
    _FiltroJornada.todas => true,
    _FiltroJornada.completas => d.estado == EstadoAsistencia.completa,
    _FiltroJornada.conAtraso => d.estado == EstadoAsistencia.conAtraso,
  };

  @override
  Widget build(BuildContext context) {
    final periodo = ref.watch(periodoMesActualProvider);
    final reporte = ref.watch(reporteAsistenciasProvider(periodo));
    final marcaciones = ref.watch(
      marcacionesProvider(ConsultaMarcaciones(periodo, _pagina)),
    );
    final totalMarcaciones = marcaciones.value?.total;

    Future<void> refrescar() async {
      setState(() => _pagina = 1);
      refrescarAsistencias(ref);
      await ref.read(reporteAsistenciasProvider(periodo).future);
    }

    return PageScaffold(
      header: const EmpleadoHeader(),
      body: RefreshIndicator.adaptive(
        onRefresh: refrescar,
        child: PageScrollView(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  title: 'Asistencias',
                  large: true,
                  trailing: CaptionText(Fmt.monthYear(periodo.fin)),
                ),
                const SizedBox(height: AppSpacing.lg),
                AsyncValueView(
                  value: reporte,
                  onRetry: refrescar,
                  data: (r) => _Resumen(reporte: r),
                ),
              ],
            ),
            SegmentedControl<_Vista>(
              selected: _vista,
              onChanged: (v) => setState(() => _vista = v),
              segments: [
                const Segment(
                  value: _Vista.jornadas,
                  label: 'Jornadas (tramos)',
                ),
                Segment(
                  value: _Vista.marcaciones,
                  label: totalMarcaciones == null
                      ? 'Marcaciones'
                      : 'Marcaciones ($totalMarcaciones)',
                ),
              ],
            ),
            if (_vista == _Vista.jornadas)
              AsyncValueView(
                value: reporte,
                data: (r) => _Jornadas(
                  dias: r.diasRecientes,
                  filtro: _filtro,
                  coincide: _coincide,
                  onFiltro: (f) => setState(() => _filtro = f),
                ),
              )
            else
              _Marcaciones(
                value: marcaciones,
                onPagina: (p) => setState(() => _pagina = p),
                onRetry: () => ref.invalidate(marcacionesProvider),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Resumen ────────────────────────────────────────────────────────────────

class _Resumen extends StatelessWidget {
  const _Resumen({required this.reporte});

  final ReporteAsistencias reporte;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final big = context.text.displayMedium!;
    final r = reporte.resumen;
    final promedio = r.promedioMinutosDiarios;

    Widget columna(
      String valor,
      String etiqueta,
      Color color, {
      bool divisor = true,
    }) => Expanded(
      child: Container(
        padding: EdgeInsets.only(left: divisor ? AppSpacing.md : 0),
        decoration: divisor
            ? BoxDecoration(
                border: Border(left: BorderSide(color: colors.outlineVariant)),
              )
            : null,
        child: StatValue(
          value: valor,
          label: etiqueta,
          valueStyle: big,
          valueColor: color,
        ),
      ),
    );

    final secundarios = [
      'Trabajado ${Fmt.minutes(r.minutosTrabajados)}',
      if (r.diasSinMarcacion > 0) 'Sin marcación ${r.diasSinMarcacion}',
      if (r.diasMarcacionIncompleta > 0)
        'Incompletas ${r.diasMarcacionIncompleta}',
      if (r.diasEnCurso > 0) 'En curso ${r.diasEnCurso}',
      if (r.diasNoLaborables > 0) 'No laborables ${r.diasNoLaborables}',
      if (r.diasSinCalcular > 0) 'Sin calcular ${r.diasSinCalcular}',
      if (r.diasSinHorario > 0) 'Sin horario ${r.diasSinHorario}',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            columna(
              '${r.diasExigibles}',
              'Exigibles',
              colors.primary,
              divisor: false,
            ),
            const SizedBox(width: AppSpacing.md),
            columna(
              Fmt.minutes(r.minutosAtraso),
              r.cantidadAtrasos == 1
                  ? '1 atraso'
                  : '${r.cantidadAtrasos} atrasos',
              r.minutosAtraso > 0 ? colors.error : colors.onSurface,
            ),
            const SizedBox(width: AppSpacing.md),
            columna(
              promedio == null ? '—' : '${promedio.round()}',
              'Min/día prom.',
              colors.onSurface,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        CaptionText(
          '${secundarios.join(' · ')} · ${reporte.diasPeriodo} días consultados',
        ),
        if (!reporte.dispositivoVinculado || !reporte.controlAsistencia) ...[
          const SizedBox(height: AppSpacing.md),
          FeedbackBanner(
            type: FeedbackType.error,
            textAlign: TextAlign.start,
            message: !reporte.dispositivoVinculado
                ? 'No tienes un dispositivo de marcación vinculado. '
                      'Comunícate con Recursos Humanos.'
                : 'Tu control de asistencia está deshabilitado; '
                      'se muestra el historial.',
          ),
        ],
      ],
    );
  }
}

// ── Jornadas ───────────────────────────────────────────────────────────────

class _Jornadas extends StatelessWidget {
  const _Jornadas({
    required this.dias,
    required this.filtro,
    required this.coincide,
    required this.onFiltro,
  });

  final List<DiaAsistencia> dias;
  final _FiltroJornada filtro;
  final bool Function(DiaAsistencia) coincide;
  final ValueChanged<_FiltroJornada> onFiltro;

  @override
  Widget build(BuildContext context) {
    final completas = dias
        .where((d) => d.estado == EstadoAsistencia.completa)
        .length;
    final conAtraso = dias
        .where((d) => d.estado == EstadoAsistencia.conAtraso)
        .length;
    final visibles = dias.where(coincide).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedControl<_FiltroJornada>(
          selected: filtro,
          onChanged: onFiltro,
          segments: [
            Segment(
              value: _FiltroJornada.todas,
              label: 'Todas (${dias.length})',
            ),
            Segment(
              value: _FiltroJornada.completas,
              label: 'Completas ($completas)',
            ),
            Segment(
              value: _FiltroJornada.conAtraso,
              label: 'Con atraso ($conAtraso)',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        const SectionHeader(title: 'Registros recientes'),
        const SizedBox(height: AppSpacing.md),
        if (visibles.isEmpty)
          const CaptionText('No hay registros con este filtro.')
        else
          GroupedList(
            children: [for (final d in visibles) _JornadaTile(dia: d)],
          ),
      ],
    );
  }
}

class _JornadaTile extends StatelessWidget {
  const _JornadaTile({required this.dia});

  final DiaAsistencia dia;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hayIncidencia = dia.estado.tono == TonoEstado.negativo;
    final trabajados = dia.minutosTrabajados;

    return TapScale(
      onTap: () => showDetalleJornadaSheet(context, dia),
      child: Padding(
        padding: AppSpacing.groupedRow,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    Fmt.longDay(dia.fecha),
                    style: context.text.titleMedium,
                  ),
                ),
                EstadoAsistenciaLabel(dia: dia),
              ],
            ),
            if (dia.tramos.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              TramosDelDia(tramos: dia.tramos),
            ],
            if (dia.observaciones.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Observación: ${dia.observaciones.join(' · ')}'
                '${trabajados == null ? '' : ' · $trabajados min trabajados'}',
                style: context.text.labelSmall?.copyWith(
                  color: hayIncidencia ? colors.error : colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Marcaciones ────────────────────────────────────────────────────────────

class _Marcaciones extends StatelessWidget {
  const _Marcaciones({
    required this.value,
    required this.onPagina,
    required this.onRetry,
  });

  final AsyncValue<PaginaMarcaciones> value;
  final ValueChanged<int> onPagina;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final variant = colors.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Marcaciones brutas',
          trailing: value.hasValue
              ? CaptionText('Total: ${value.value!.total} · BO')
              : null,
        ),
        const SizedBox(height: AppSpacing.md),
        AsyncValueView(
          value: value,
          onRetry: onRetry,
          data: (p) {
            if (p.totalPages == 0) {
              return const CaptionText('No hay marcaciones en este periodo.');
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GroupedList(
                  children: [
                    for (final m in p.data)
                      Padding(
                        padding: AppSpacing.groupedRow,
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    Fmt.clock(m.fecha),
                                    style: context.mono(),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  CaptionText(Fmt.date(m.fecha)),
                                ],
                              ),
                            ),
                            StatusLabel(
                              label: m.dispositivo ?? 'Sin dispositivo',
                              icon: Icons.sensors_rounded,
                              color: colors.primary,
                              iconSize: 16,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      _PaginaBoton(
                        label: 'Anterior',
                        onTap: p.tieneAnterior
                            ? () => onPagina(p.page - 1)
                            : null,
                      ),
                      Expanded(
                        child: Text(
                          'Página ${p.page} de ${p.totalPages}',
                          textAlign: TextAlign.center,
                          style: context.text.labelMedium?.copyWith(
                            color: variant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      _PaginaBoton(
                        label: 'Siguiente',
                        onTap: p.tieneSiguiente
                            ? () => onPagina(p.page + 1)
                            : null,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PaginaBoton extends StatelessWidget {
  const _PaginaBoton({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: TapScale(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Text(
            label,
            style: context.text.labelMedium?.copyWith(
              color: enabled
                  ? context.colors.primary
                  : context.colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
