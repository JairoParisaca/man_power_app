import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/tokens/app_spacing.dart';
import '../../../core/utils/business_clock.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../shared/presentation/async_value_view.dart';
import '../../../shared/presentation/empleado_header.dart';
import '../../auth/domain/usuario.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/vacaciones.dart';
import 'detalle_solicitud_sheet.dart';
import 'solicitar_vacaciones_sheet.dart';
import 'vacaciones_providers.dart';
import 'widgets/solicitud_tile.dart';

enum _FiltroSolicitud { todas, aprobadas, canceladas }

/// Mis vacaciones: saldo, solicitudes con acciones y movimientos de la cuenta.
class VacacionesPage extends ConsumerStatefulWidget {
  const VacacionesPage({super.key});

  @override
  ConsumerState<VacacionesPage> createState() => _VacacionesPageState();
}

class _VacacionesPageState extends ConsumerState<VacacionesPage> {
  _FiltroSolicitud _filtro = _FiltroSolicitud.todas;

  static bool _cancelada(SolicitudVacaciones s) =>
      s.estado == EstadoSolicitud.anulada ||
      s.estado == EstadoSolicitud.rechazada;

  bool _coincide(SolicitudVacaciones s) => switch (_filtro) {
    _FiltroSolicitud.todas => true,
    _FiltroSolicitud.aprobadas => s.estado == EstadoSolicitud.aprobada,
    _FiltroSolicitud.canceladas => _cancelada(s),
  };

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(vacacionesProvider);
    final usuario = ref.watch(usuarioActualProvider);

    Future<void> refrescar() async {
      ref.invalidate(vacacionesProvider);
      await ref.read(vacacionesProvider.future);
    }

    return PageScaffold(
      header: const EmpleadoHeader(),
      body: RefreshIndicator.adaptive(
        onRefresh: refrescar,
        child: AsyncValueView(
          value: estado,
          onRetry: refrescar,
          data: (data) {
            final solicitudes = data.solicitudes;
            final aprobadas = solicitudes
                .where((s) => s.estado == EstadoSolicitud.aprobada)
                .length;
            final canceladas = solicitudes.where(_cancelada).length;
            final visibles = solicitudes.where(_coincide).toList();
            final saldo = data.saldo;

            return PageScrollView(
              children: [
                if (saldo == null)
                  const _SinCuenta()
                else
                  _Saldo(
                    saldo: saldo,
                    puedeSolicitar: usuario.puede(PermisoVacaciones.crear),
                  ),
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
                      CaptionText(
                        solicitudes.isEmpty
                            ? 'Aún no tienes solicitudes de vacaciones.'
                            : 'No hay solicitudes con este filtro.',
                      )
                    else
                      GroupedList(
                        children: [
                          for (final s in visibles)
                            _SolicitudFila(solicitud: s, usuario: usuario),
                        ],
                      ),
                  ],
                ),
                if (data.cuenta != null) _Movimientos(cuenta: data.cuenta!),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SinCuenta extends StatelessWidget {
  const _SinCuenta();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: 'Vacaciones', large: true),
        SizedBox(height: AppSpacing.lg),
        FeedbackBanner(
          type: FeedbackType.error,
          textAlign: TextAlign.start,
          message:
              'No tienes una cuenta activa de vacaciones. '
              'Comunícate con Recursos Humanos.',
        ),
      ],
    );
  }
}

class _Saldo extends StatelessWidget {
  const _Saldo({required this.saldo, required this.puedeSolicitar});

  final SaldoVacaciones saldo;
  final bool puedeSolicitar;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final cuenta = saldo.cuenta;
    final porcentaje = (saldo.porcentajeDisponible * 100).round();
    final periodo = cuenta.periodoActual;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Vacaciones',
          large: true,
          trailing: CaptionText(
            'Periodo ${periodo?.fechaAdquisicion.year ?? BusinessClock.today().year}',
          ),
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
                    Fmt.dias(saldo.disponibles),
                    style: context.text.displayMedium?.copyWith(
                      color: colors.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Disponibles para pedir (${Fmt.number(saldo.anual)} − '
                    '${Fmt.number(saldo.usados)} '
                    '${saldo.usados == 1 ? 'usado' : 'usados'})',
                    style: context.text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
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
        const SizedBox(height: AppSpacing.md),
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
                '${Fmt.number(saldo.disponibles)} de ${Fmt.dias(saldo.anual)} disponibles · '
                'Máx. ${Fmt.number(saldo.disponibles)} por solicitud',
              ),
            ),
            CaptionText('$porcentaje%'),
          ],
        ),
        if (cuenta.saldoNegativo) ...[
          const SizedBox(height: AppSpacing.md),
          FeedbackBanner(
            type: FeedbackType.error,
            textAlign: TextAlign.start,
            message:
                'Tienes un anticipo de ${Fmt.dias(cuenta.deudaAnticipada)} '
                '(saldo ${Fmt.number(cuenta.saldo)}).',
          ),
        ],
        if (puedeSolicitar) ...[
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: 'Solicitar vacaciones',
            icon: Icons.event_available_outlined,
            size: ButtonSize.compact,
            onPressed: () => showSolicitarVacacionesSheet(context),
          ),
        ],
      ],
    );
  }
}

/// Fila de solicitud: resumen + acciones (si aplican) + "Ver detalle".
class _SolicitudFila extends StatelessWidget {
  const _SolicitudFila({required this.solicitud, required this.usuario});

  final SolicitudVacaciones solicitud;
  final Usuario usuario;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final acciones = AccionesSolicitud(
      solicitud,
      usuario,
      BusinessClock.today(),
    );
    void verDetalle() => showDetalleSolicitudSheet(context, solicitud.id);

    return TapScale(
      onTap: verDetalle,
      child: Padding(
        padding: AppSpacing.groupedRow,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SolicitudResumen(solicitud: solicitud),
            if (acciones.alguna) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (acciones.editar)
                          LinkButton(
                            label: 'Editar',
                            small: true,
                            trailingIcon: null,
                            onPressed: () =>
                                AccionSolicitud.editar(context, solicitud),
                          ),
                        if (acciones.reprogramar)
                          LinkButton(
                            label: 'Reprogramar',
                            small: true,
                            trailingIcon: null,
                            color: colors.onSurfaceVariant,
                            onPressed: () =>
                                AccionSolicitud.reprogramar(context, solicitud),
                          ),
                        if (acciones.anular)
                          LinkButton(
                            label: 'Anular',
                            small: true,
                            trailingIcon: null,
                            color: colors.error,
                            onPressed: () =>
                                AccionSolicitud.anular(context, solicitud),
                          ),
                      ],
                    ),
                  ),
                  LinkButton(
                    label: 'Ver detalle ›',
                    small: true,
                    trailingIcon: null,
                    onPressed: verDetalle,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Periodos adquiridos y movimientos del saldo (`/vacaciones/mi-cuenta`).
class _Movimientos extends StatelessWidget {
  const _Movimientos({required this.cuenta});

  final CuentaVacaciones cuenta;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final periodo = cuenta.periodoActual;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Periodos y movimientos',
          trailing: periodo == null
              ? null
              : CaptionText('Aniversario ${periodo.aniversario}'),
        ),
        const SizedBox(height: AppSpacing.md),
        if (cuenta.periodos.isEmpty && cuenta.movimientos.isEmpty)
          const CaptionText('Tu cuenta aún no tiene periodos ni movimientos.')
        else ...[
          if (cuenta.periodos.isNotEmpty) ...[
            GroupedList(
              children: [
                for (final p in cuenta.periodos)
                  Padding(
                    padding: AppSpacing.groupedRow,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Aniversario ${p.aniversario}',
                                style: context.text.titleMedium,
                              ),
                              CaptionText(
                                'Adquirido ${Fmt.date(p.fechaAdquisicion)} · '
                                '${Fmt.number(p.diasOtorgados)} otorgados · '
                                '${Fmt.number(p.diasConsumidos)} consumidos',
                              ),
                            ],
                          ),
                        ),
                        Text(
                          Fmt.number(p.diasDisponibles),
                          style: context.mono(colors.primary),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (cuenta.movimientos.isNotEmpty)
            GroupedList(
              children: [
                for (final m in cuenta.movimientos)
                  Padding(
                    padding: AppSpacing.groupedRow,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.tipo.etiqueta,
                                style: context.text.titleMedium?.copyWith(
                                  decoration: m.revertido
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              CaptionText(
                                [
                                  Fmt.date(m.fechaEfectiva),
                                  if (m.registradoPor != null) m.registradoPor!,
                                  if (m.revertido) 'Revertido',
                                  if (m.movimientoReversadoId != null)
                                    'Revierte #${m.movimientoReversadoId}',
                                ].join(' · '),
                              ),
                              CaptionText(
                                '${m.motivo} · saldo ${Fmt.number(m.saldoAnterior)} → '
                                '${Fmt.number(m.saldoPosterior)}',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Text(
                          Fmt.signed(m.dias),
                          style: context.mono(
                            m.dias < 0 ? colors.error : colors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ],
    );
  }
}
