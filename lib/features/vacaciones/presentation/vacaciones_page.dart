import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/tokens/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../shared/presentation/async_value_view.dart';
import '../../../shared/presentation/empleado_header.dart';
import '../domain/vacaciones.dart';
import 'solicitar_vacaciones_sheet.dart';
import 'vacaciones_providers.dart';
import 'widgets/solicitud_tile.dart';

enum _FiltroSolicitud { todas, aprobadas, canceladas }

/// Mis vacaciones: saldo, botón de solicitud y lista de solicitudes.
class VacacionesPage extends ConsumerStatefulWidget {
  const VacacionesPage({super.key});

  @override
  ConsumerState<VacacionesPage> createState() => _VacacionesPageState();
}

class _VacacionesPageState extends ConsumerState<VacacionesPage> {
  _FiltroSolicitud _filtro = _FiltroSolicitud.todas;

  bool _coincide(SolicitudVacaciones s) => switch (_filtro) {
    _FiltroSolicitud.todas => true,
    _FiltroSolicitud.aprobadas => s.estado == EstadoSolicitud.aprobada,
    _FiltroSolicitud.canceladas =>
      s.estado == EstadoSolicitud.cancelada ||
          s.estado == EstadoSolicitud.rechazada,
  };

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(vacacionesProvider);

    return PageScaffold(
      header: const EmpleadoHeader(),
      body: RefreshIndicator.adaptive(
        onRefresh: () async {
          ref.invalidate(vacacionesProvider);
          await ref.read(vacacionesProvider.future);
        },
        child: AsyncValueView(
          value: estado,
          data: (data) {
            final solicitudes = data.solicitudes;
            final aprobadas = solicitudes
                .where((s) => s.estado == EstadoSolicitud.aprobada)
                .length;
            final canceladas = solicitudes
                .where(
                  (s) =>
                      s.estado == EstadoSolicitud.cancelada ||
                      s.estado == EstadoSolicitud.rechazada,
                )
                .length;
            final visibles = solicitudes.where(_coincide).toList();

            return PageScrollView(
              children: [
                _Saldo(saldo: data.saldo),
                SegmentedControl<_FiltroSolicitud>(
                  selected: _filtro,
                  onChanged: (f) => setState(() => _filtro = f),
                  segments: [
                    Segment(
                      value: _FiltroSolicitud.todas,
                      label: 'Todas (${solicitudes.length})',
                    ),
                    Segment(
                      value: _FiltroSolicitud.aprobadas,
                      label: 'Aprobadas ($aprobadas)',
                    ),
                    Segment(
                      value: _FiltroSolicitud.canceladas,
                      label: 'Canceladas ($canceladas)',
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionHeader(title: 'Mis solicitudes'),
                    const SizedBox(height: AppSpacing.md),
                    if (visibles.isEmpty)
                      const CaptionText('No hay solicitudes con este filtro.')
                    else
                      GroupedList(
                        children: [
                          for (final s in visibles)
                            Padding(
                              padding: AppSpacing.groupedRow,
                              child: SolicitudResumen(solicitud: s),
                            ),
                        ],
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Saldo extends StatelessWidget {
  const _Saldo({required this.saldo});

  final SaldoVacaciones saldo;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final porcentaje = (saldo.porcentajeDisponible * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Vacaciones',
          large: true,
          trailing: CaptionText('Periodo ${saldo.periodo}'),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Fmt.days(saldo.disponibles),
                    style: context.text.displayMedium?.copyWith(
                      color: colors.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Disponibles para pedir (${saldo.asignados} − ${saldo.pedidos} '
                    '${saldo.pedidos == 1 ? 'usado' : 'usados'})',
                    style: context.text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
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
        const SizedBox(height: AppSpacing.md),
        // Barra mínima de saldo
        ClipRRect(
          borderRadius: AppRadius.fullAll,
          child: SizedBox(
            height: 8,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: saldo.porcentajeDisponible),
              duration: AppMotion.surfaceEnter * 2,
              curve: AppMotion.enterCurve,
              builder: (_, v, _) => LinearProgressIndicator(
                value: v,
                backgroundColor: colors.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation(colors.primary),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: CaptionText(
                '${saldo.disponibles} de ${Fmt.days(saldo.asignados)} disponibles · '
                'Máx. ${saldo.maxPorSolicitud} por solicitud',
              ),
            ),
            CaptionText('$porcentaje%'),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: 'Solicitar vacaciones',
          icon: Icons.event_available_outlined,
          size: ButtonSize.compact,
          onPressed: () => showSolicitarVacacionesSheet(context),
        ),
      ],
    );
  }
}
