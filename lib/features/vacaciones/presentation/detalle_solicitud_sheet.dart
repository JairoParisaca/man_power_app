import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/tokens/app_spacing.dart';
import '../../../core/utils/business_clock.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/domain/usuario.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/vacaciones.dart';
import 'solicitar_vacaciones_sheet.dart';
import 'vacaciones_providers.dart';
import 'widgets/motivo_field.dart';
import 'widgets/solicitud_tile.dart';

/// Abre el detalle de una solicitud.
Future<void> showDetalleSolicitudSheet(BuildContext context, int solicitudId) =>
    showAppBottomSheet<void>(
      context,
      builder: (_) => DetalleSolicitudSheet(solicitudId: solicitudId),
    );

/// Acciones disponibles para una solicitud según estado, fecha y permisos.
/// El servidor tiene la última palabra; esto solo decide qué botones mostrar.
@immutable
class AccionesSolicitud {
  AccionesSolicitud(SolicitudVacaciones s, Usuario u, DateTime hoy)
    : editar = u.puede(PermisoVacaciones.editar) && s.puedeEditarse(hoy),
      reprogramar =
          u.puede(PermisoVacaciones.programar) && s.puedeReprogramarse(hoy),
      anular = u.puede(PermisoVacaciones.anular) && s.puedeAnularse(hoy);

  final bool editar;
  final bool reprogramar;
  final bool anular;

  bool get alguna => editar || reprogramar || anular;
}

/// Edita, reprograma o anula reutilizando los sheets correspondientes.
abstract final class AccionSolicitud {
  static Future<void> editar(BuildContext context, SolicitudVacaciones s) =>
      showSolicitarVacacionesSheet(
        context,
        modo: ModoSolicitud.editar,
        solicitud: s,
      );

  static Future<void> reprogramar(
    BuildContext context,
    SolicitudVacaciones s,
  ) => showSolicitarVacacionesSheet(
    context,
    modo: ModoSolicitud.reprogramar,
    solicitud: s,
  );

  static Future<void> anular(BuildContext context, SolicitudVacaciones s) =>
      showAppBottomSheet<void>(
        context,
        builder: (_) => AnularSolicitudSheet(solicitud: s),
      );
}

class DetalleSolicitudSheet extends ConsumerWidget {
  const DetalleSolicitudSheet({super.key, required this.solicitudId});

  final int solicitudId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Se lee del estado para reflejar cambios (p. ej. tras anular).
    final s = ref.watch(vacacionesProvider).value?.porId(solicitudId);
    if (s == null) {
      return const BottomSheetLayout(
        title: 'Detalle de solicitud',
        children: [CaptionText('La solicitud ya no está disponible.')],
      );
    }

    final colors = context.colors;
    final variant = colors.onSurfaceVariant;
    final usuario = ref.watch(usuarioActualProvider);
    final acciones = AccionesSolicitud(s, usuario, BusinessClock.today());
    final (icono, color) = estiloEstadoSolicitud(context, s.estado);

    final impacto = !s.descuentaSaldo
        ? 'No descuenta saldo'
        : switch (s.estado) {
            EstadoSolicitud.pendiente => 'Descuenta saldo al aprobarse',
            EstadoSolicitud.aprobada => 'Descontado del saldo',
            _ => 'Sin efecto en el saldo',
          };

    Widget fila(String etiqueta, String valor, {bool mono = false, Color? c}) =>
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                etiqueta,
                style: context.text.bodyMedium?.copyWith(color: variant),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  valor,
                  textAlign: TextAlign.right,
                  style: mono
                      ? context.mono(c ?? colors.onSurface)
                      : context.text.bodyMedium?.copyWith(
                          color: c ?? colors.onSurface,
                        ),
                ),
              ),
            ],
          ),
        );

    return BottomSheetLayout(
      title: 'Detalle de solicitud',
      subtitle: Text(
        'Folio ${s.folioVisible} · ${s.tipoVacacionCodigo}',
        style: context.mono(variant),
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                Fmt.dias(s.cantidadDias),
                style: context.text.displayMedium?.copyWith(
                  color: colors.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: AppRadius.fullAll,
              ),
              child: StatusLabel(
                label: s.estado.codigo,
                icon: icono,
                color: color,
                iconSize: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${Fmt.dateRange(s.fechaDesde, s.fechaHasta)} · '
          '${s.tipoVacacionNombre} · $impacto',
          style: context.text.bodyMedium?.copyWith(color: variant),
        ),
        const SizedBox(height: AppSpacing.lg),
        GroupedList(
          header: 'Días solicitados (${s.dias.length})',
          children: [
            for (final d in s.dias)
              Padding(
                padding: AppSpacing.groupedRow,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Fmt.date(d.fecha),
                            style: context.text.titleMedium,
                          ),
                          CaptionText(
                            d.jornada.esMedia
                                ? 'Media jornada · ${d.jornada.etiqueta.toUpperCase()}'
                                : 'Jornada ${d.jornada.codigo}',
                          ),
                        ],
                      ),
                    ),
                    Text(
                      Fmt.diasFijo(d.cantidad),
                      style: context.mono(colors.primary),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        GroupedList(
          header: 'Detalles y resolución',
          children: [
            fila('Origen', s.origen.codigo),
            if (s.departamento != null) fila('Departamento', s.departamento!),
            fila('Motivo', s.motivoSolicitud ?? '—'),
            fila(
              'Resuelto por',
              s.resueltoPor ??
                  (s.estado == EstadoSolicitud.pendiente ? 'En revisión' : '—'),
              c: s.resueltoPor == null ? variant : null,
            ),
            if (s.motivoResolucion != null)
              fila('Motivo de resolución', s.motivoResolucion!),
            if (s.fechaResolucion != null)
              fila(
                'Resolución (BO)',
                Fmt.dateTimeShort(s.fechaResolucion!),
                mono: true,
              ),
            fila(
              'Creación (BO)',
              Fmt.dateTimeShort(s.fechaCreacion),
              mono: true,
            ),
            if (s.reprogramadaDesdeId != null)
              fila(
                'Reprogramada desde',
                '#${s.reprogramadaDesdeId}',
                mono: true,
              ),
            if (s.reprogramadaAId != null)
              fila('Reemplazada por', '#${s.reprogramadaAId}', mono: true),
            if (s.movimientoId != null)
              fila('Movimiento de saldo', '#${s.movimientoId}', mono: true),
          ],
        ),
        if (acciones.alguna) ...[
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              if (acciones.editar)
                Expanded(
                  child: PrimaryButton(
                    label: 'Editar',
                    icon: Icons.edit_outlined,
                    size: ButtonSize.compact,
                    onPressed: () => AccionSolicitud.editar(context, s),
                  ),
                ),
              if (acciones.editar && acciones.reprogramar)
                const SizedBox(width: AppSpacing.md),
              if (acciones.reprogramar)
                Expanded(
                  child: _BotonTonal(
                    label: 'Reprogramar',
                    icon: Icons.event_repeat_rounded,
                    onPressed: () => AccionSolicitud.reprogramar(context, s),
                  ),
                ),
            ],
          ),
          if (acciones.anular) ...[
            const SizedBox(height: AppSpacing.sm),
            TapScale(
              onTap: () => AccionSolicitud.anular(context, s),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cancel_outlined, size: 20, color: colors.error),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Anular solicitud',
                      style: context.text.labelLarge?.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _BotonTonal extends StatelessWidget {
  const _BotonTonal({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return TapScale(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md,
          horizontal: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: AppRadius.fullAll,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: colors.onSurface),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelLarge?.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pide el motivo (obligatorio) y anula la solicitud.
class AnularSolicitudSheet extends ConsumerStatefulWidget {
  const AnularSolicitudSheet({super.key, required this.solicitud});

  final SolicitudVacaciones solicitud;

  @override
  ConsumerState<AnularSolicitudSheet> createState() =>
      _AnularSolicitudSheetState();
}

class _AnularSolicitudSheetState extends ConsumerState<AnularSolicitudSheet> {
  final _motivo = TextEditingController();
  bool _enviando = false;
  String? _error;
  String? _exito;

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _anular() async {
    final error = MotivoField.validar(_motivo.text, obligatorio: true);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      final r = await ref
          .read(vacacionesProvider.notifier)
          .anularSolicitud(widget.solicitud.id, motivo: _motivo.text);
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _exito = 'Solicitud ${r.folioVisible} marcada como ${r.estado.codigo}.';
      });
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (mounted) Navigator.of(context).pop();
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.solicitud;
    return BottomSheetLayout(
      title: 'Anular solicitud ${s.folioVisible}',
      subtitle: CaptionText(
        '${Fmt.dateRange(s.fechaDesde, s.fechaHasta)} · '
        '${Fmt.dias(s.cantidadDias)}'
        '${s.estado == EstadoSolicitud.aprobada ? ' · se revertirá el consumo' : ''}',
      ),
      children: [
        MotivoField(
          controller: _motivo,
          label: 'Motivo de anulación (obligatorio · 3 a 500 caracteres)',
          hint: 'Ej. Cambio de fechas',
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        FeedbackBanner(
          message: _error,
          type: FeedbackType.error,
          textAlign: TextAlign.start,
        ),
        FeedbackBanner(message: _exito, type: FeedbackType.success),
        if (_error != null || _exito != null)
          const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: 'Anular solicitud',
          icon: Icons.cancel_outlined,
          loading: _enviando,
          onPressed: _exito != null ? null : _anular,
        ),
      ],
    );
  }
}
