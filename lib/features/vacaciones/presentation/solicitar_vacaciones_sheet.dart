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
import 'vacaciones_providers.dart';
import 'widgets/motivo_field.dart';

/// Qué hace el formulario: crear, editar (PATCH) o reprogramar.
enum ModoSolicitud {
  nueva(PermisoVacaciones.crear),
  editar(PermisoVacaciones.editar),
  reprogramar(PermisoVacaciones.programar);

  const ModoSolicitud(this.permiso);
  final PermisoVacaciones permiso;
}

/// Abre el bottom sheet de solicitud desde cualquier pantalla. Para editar o
/// reprogramar se pasa la [solicitud] original.
Future<void> showSolicitarVacacionesSheet(
  BuildContext context, {
  ModoSolicitud modo = ModoSolicitud.nueva,
  SolicitudVacaciones? solicitud,
}) => showAppBottomSheet<void>(
  context,
  builder: (_) => SolicitarVacacionesSheet(modo: modo, solicitud: solicitud),
);

class SolicitarVacacionesSheet extends ConsumerStatefulWidget {
  const SolicitarVacacionesSheet({
    super.key,
    this.modo = ModoSolicitud.nueva,
    this.solicitud,
  }) : assert(modo == ModoSolicitud.nueva || solicitud != null);

  final ModoSolicitud modo;
  final SolicitudVacaciones? solicitud;

  @override
  ConsumerState<SolicitarVacacionesSheet> createState() =>
      _SolicitarVacacionesSheetState();
}

class _SolicitarVacacionesSheetState
    extends ConsumerState<SolicitarVacacionesSheet> {
  late final DateTime _hoy = BusinessClock.today();
  late final TextEditingController _motivo;
  late DateTime _inicio;
  late DateTime _fin;
  late JornadaVacacion _jornadaFinal;
  bool _enviando = false;
  String? _exito;
  String? _errorEnvio;

  bool get _motivoObligatorio => widget.modo == ModoSolicitud.reprogramar;

  DateTime get _manana => DateTime(_hoy.year, _hoy.month, _hoy.day + 1);

  @override
  void initState() {
    super.initState();
    final s = widget.solicitud;
    if (s != null) {
      _inicio = s.fechaDesde.isAfter(_hoy) ? s.fechaDesde : _manana;
      _fin = s.fechaHasta.isBefore(_inicio) ? _inicio : s.fechaHasta;
      _jornadaFinal = s.dias.isEmpty
          ? JornadaVacacion.completa
          : s.dias.last.jornada;
      _motivo = TextEditingController(
        text: widget.modo == ModoSolicitud.editar ? s.motivoSolicitud : '',
      );
    } else {
      _inicio = DateTime(_hoy.year, _hoy.month, _hoy.day + 14);
      _fin = DateTime(_inicio.year, _inicio.month, _inicio.day + 2);
      _jornadaFinal = JornadaVacacion.completa;
      _motivo = TextEditingController();
    }
  }

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha({required bool esInicio}) async {
    final elegida = await showAdaptiveDatePicker(
      context: context,
      initialDate: esInicio ? _inicio : _fin,
      firstDate: esInicio ? _manana : _inicio,
      lastDate: DateTime(_hoy.year + 1, 12, 31),
    );
    if (elegida == null || !mounted) return;
    setState(() {
      _errorEnvio = null;
      if (esInicio) {
        _inicio = elegida;
        if (_fin.isBefore(_inicio)) _fin = _inicio;
      } else {
        _fin = elegida;
      }
    });
  }

  Future<void> _enviar(List<DiaSolicitud> dias) async {
    final errorMotivo = MotivoField.validar(
      _motivo.text,
      obligatorio: _motivoObligatorio,
    );
    if (errorMotivo != null) {
      setState(() => _errorEnvio = errorMotivo);
      return;
    }
    setState(() {
      _enviando = true;
      _errorEnvio = null;
    });
    final controller = ref.read(vacacionesProvider.notifier);
    final motivo = _motivo.text.trim();
    try {
      final resultado = switch (widget.modo) {
        ModoSolicitud.nueva => await controller.solicitarVacaciones(
          dias: dias,
          motivo: motivo,
        ),
        ModoSolicitud.editar => await controller.editarSolicitud(
          widget.solicitud!.id,
          dias: dias,
          motivo: motivo,
        ),
        ModoSolicitud.reprogramar => await controller.reprogramarSolicitud(
          widget.solicitud!.id,
          dias: dias,
          motivo: motivo,
        ),
      };
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _exito = switch (widget.modo) {
          ModoSolicitud.nueva =>
            'Solicitud creada en estado PENDIENTE · Folio ${resultado.folioVisible}',
          ModoSolicitud.editar =>
            'Solicitud ${resultado.folioVisible} actualizada',
          ModoSolicitud.reprogramar =>
            'Nueva solicitud ${resultado.folioVisible} en PENDIENTE · '
                'la ${widget.solicitud!.folioVisible} quedó REPROGRAMADA',
        };
      });
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (mounted) Navigator.of(context).pop();
    } on AppException catch (e) {
      if (mounted) setState(() => _errorEnvio = e.message);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final usuario = ref.watch(usuarioActualProvider);
    final estado = ref.watch(vacacionesProvider);
    final saldo = estado.value?.saldo;
    final original = widget.solicitud;

    // Al editar o reprogramar, los días de la solicitud original se liberan.
    final liberados = original?.diasComprometidos ?? 0;
    final disponibles = (saldo?.disponibles ?? 0) + liberados;

    final dias = diasDelRango(_inicio, _fin, jornadaUltimoDia: _jornadaFinal);
    final total = totalDias(dias);
    final excede = saldo != null && total > disponibles;
    final restante = disponibles - total;
    final sinPermiso = !usuario.puede(widget.modo.permiso);
    final sinCuenta = estado.hasValue && estado.value!.cuenta == null;

    final errorBloqueo = sinPermiso
        ? 'No tienes permiso para realizar esta acción.'
        : sinCuenta
        ? 'No tienes una cuenta activa de vacaciones.'
        : excede
        ? 'No puedes solicitar más de ${Fmt.dias(disponibles)} disponibles. '
              'Ajusta las fechas para continuar.'
        : null;

    final titulo = switch (widget.modo) {
      ModoSolicitud.nueva => 'Solicitar vacaciones',
      ModoSolicitud.editar => 'Editar solicitud ${original!.folioVisible}',
      ModoSolicitud.reprogramar =>
        'Reprogramar solicitud ${original!.folioVisible}',
    };

    return BottomSheetLayout(
      title: titulo,
      subtitle: saldo == null
          ? null
          : Text(
              '${Fmt.dias(disponibles)} disponibles '
              '(${Fmt.number(saldo.anual)} asignados − '
              '${Fmt.number(saldo.usados)} '
              '${saldo.usados == 1 ? 'usado' : 'usados'})',
              style: context.text.labelMedium?.copyWith(
                color: colors.primary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
      children: [
        GroupedList(
          children: [
            _FilaFecha(
              icono: Icons.flight_takeoff_rounded,
              etiqueta: 'Primer día',
              fecha: _inicio,
              onTap: () => _elegirFecha(esInicio: true),
            ),
            _FilaFecha(
              icono: Icons.flight_land_rounded,
              etiqueta: 'Último día',
              fecha: _fin,
              onTap: () => _elegirFecha(esInicio: false),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: CaptionText('Jornada del último día'),
        ),
        const SizedBox(height: AppSpacing.sm),
        SegmentedControl<JornadaVacacion>(
          selected: _jornadaFinal,
          onChanged: (j) => setState(() => _jornadaFinal = j),
          segments: [
            for (final j in JornadaVacacion.values)
              Segment(
                value: j,
                label: '${j.etiqueta} (${Fmt.number(j.cantidad)})',
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: StatValue(
                  label: 'Días a descontar',
                  value: Fmt.dias(total),
                  valueStyle: context.text.headlineMedium,
                  valueColor: excede ? colors.error : colors.primary,
                  labelOnTop: true,
                ),
              ),
              StatValue(
                label: 'Saldo restante',
                value: Fmt.dias(restante < 0 ? 0 : restante),
                valueStyle: context.text.titleLarge,
                crossAxisAlignment: CrossAxisAlignment.end,
                labelOnTop: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FeedbackBanner(
          message: errorBloqueo ?? _errorEnvio,
          type: FeedbackType.error,
          textAlign: TextAlign.start,
        ),
        if (errorBloqueo != null || _errorEnvio != null)
          const SizedBox(height: AppSpacing.lg),
        MotivoField(
          controller: _motivo,
          label: _motivoObligatorio
              ? 'Motivo (obligatorio · 3 a 500 caracteres)'
              : 'Motivo (opcional · 3 a 500 caracteres)',
          hint: _motivoObligatorio
              ? 'Ej. Cambio de fechas'
              : 'Ej. Descanso anual',
          onChanged: (_) {
            if (_errorEnvio != null) setState(() => _errorEnvio = null);
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        FeedbackBanner(message: _exito, type: FeedbackType.success),
        if (_exito != null) const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: switch (widget.modo) {
            ModoSolicitud.nueva => 'Enviar solicitud de vacaciones',
            ModoSolicitud.editar => 'Guardar cambios',
            ModoSolicitud.reprogramar => 'Reprogramar solicitud',
          },
          loading: _enviando,
          onPressed:
              (saldo == null ||
                  errorBloqueo != null ||
                  dias.isEmpty ||
                  _exito != null)
              ? null
              : () => _enviar(dias),
        ),
      ],
    );
  }
}

class _FilaFecha extends StatelessWidget {
  const _FilaFecha({
    required this.icono,
    required this.etiqueta,
    required this.fecha,
    required this.onTap,
  });

  final IconData icono;
  final String etiqueta;
  final DateTime fecha;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return GroupedTile(
      icon: icono,
      title: etiqueta,
      titleStyle: context.text.titleMedium,
      onTap: onTap,
      trailing: Text(Fmt.numericDate(fecha), style: context.mono(primary)),
    );
  }
}
