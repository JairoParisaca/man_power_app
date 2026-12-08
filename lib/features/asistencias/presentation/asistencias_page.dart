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
import 'widgets/estado_asistencia_label.dart';
import 'widgets/marcas_del_dia.dart';

enum _FiltroAsistencia { todas, aTiempo, retardos }

/// Historial de asistencias.
class AsistenciasPage extends ConsumerStatefulWidget {
  const AsistenciasPage({super.key});

  @override
  ConsumerState<AsistenciasPage> createState() => _AsistenciasPageState();
}

class _AsistenciasPageState extends ConsumerState<AsistenciasPage> {
  _FiltroAsistencia _filtro = _FiltroAsistencia.todas;

  bool _coincide(RegistroAsistencia r) => switch (_filtro) {
    _FiltroAsistencia.todas => true,
    _FiltroAsistencia.aTiempo => r.estado == EstadoAsistencia.aTiempo,
    _FiltroAsistencia.retardos => r.estado == EstadoAsistencia.retardo,
  };

  @override
  Widget build(BuildContext context) {
    final resumen = ref.watch(resumenAsistenciasProvider);
    final historial = ref.watch(historialAsistenciasProvider);

    return PageScaffold(
      header: const EmpleadoHeader(),
      body: RefreshIndicator.adaptive(
        onRefresh: () async {
          ref.invalidate(resumenAsistenciasProvider);
          ref.invalidate(historialAsistenciasProvider);
          await ref.read(historialAsistenciasProvider.future);
        },
        child: PageScrollView(
          children: [
            AsyncValueView(
              value: resumen,
              data: (r) => _Resumen(resumen: r),
            ),
            AsyncValueView(
              value: historial,
              data: (registros) {
                final aTiempo = registros
                    .where((r) => r.estado == EstadoAsistencia.aTiempo)
                    .length;
                final retardos = registros
                    .where((r) => r.estado == EstadoAsistencia.retardo)
                    .length;
                final visibles = registros.where(_coincide).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedControl<_FiltroAsistencia>(
                      selected: _filtro,
                      onChanged: (f) => setState(() => _filtro = f),
                      segments: [
                        Segment(
                          value: _FiltroAsistencia.todas,
                          label: 'Todas (${registros.length})',
                        ),
                        Segment(
                          value: _FiltroAsistencia.aTiempo,
                          label: 'A tiempo ($aTiempo)',
                        ),
                        Segment(
                          value: _FiltroAsistencia.retardos,
                          label: 'Retardos ($retardos)',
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
                        children: [
                          for (final r in visibles) _RegistroTile(registro: r),
                        ],
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.resumen});

  final ResumenAsistencias resumen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final big = context.text.displayMedium!;

    Widget columna(
      int valor,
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
          value: '$valor',
          label: etiqueta,
          valueStyle: big,
          valueColor: color,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Asistencias',
          large: true,
          trailing: CaptionText(Fmt.monthYear(resumen.mes)),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            columna(
              resumen.aTiempo,
              'A tiempo',
              colors.primary,
              divisor: false,
            ),
            const SizedBox(width: AppSpacing.md),
            columna(resumen.retardos, 'Retardos', colors.error),
            const SizedBox(width: AppSpacing.md),
            columna(resumen.faltas, 'Faltas', colors.onSurface),
          ],
        ),
      ],
    );
  }
}

class _RegistroTile extends StatelessWidget {
  const _RegistroTile({required this.registro});

  final RegistroAsistencia registro;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.groupedRow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  Fmt.longDay(registro.fecha),
                  style: context.text.titleMedium,
                ),
              ),
              EstadoAsistenciaLabel(estado: registro.estado),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          MarcasDelDia(
            marcas: registro.marcas,
            marcasConRetardo: registro.marcasConRetardo,
          ),
        ],
      ),
    );
  }
}
