import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/tokens/app_spacing.dart';
import '../../../core/utils/business_clock.dart';
import '../../../core/utils/dias_habiles.dart';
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

  /// Al editar o reprogramar, mientras no se toquen fechas ni jornada se
  /// envían exactamente los días registrados (el PATCH reemplaza el
  /// conjunto completo: fechas sueltas y medias jornadas se conservan).
  bool _fechasCambiadas = false;

  /// La escritura se envió pero se perdió la respuesta (timeout o corte):
  /// puede haberse registrado. Se conserva el borrador y, antes de ofrecer
  /// otro envío, se consulta el historial (no hay clave de idempotencia).
  bool _porConfirmar = false;
  bool _comprobando = false;
  String? _avisoConfirmacion;
  List<DiaSolicitud> _diasEnviados = const [];
  Set<int> _idsPrevios = const {};
  String? _exito;
  String? _errorEnvio;

  bool get _motivoObligatorio => widget.modo == ModoSolicitud.reprogramar;

  /// Primer día que se puede pedir: hoy, o el lunes si hoy es fin de semana.
  DateTime get _primerDia => _hoy.habilSiguiente;

  @override
  void initState() {
    super.initState();
    final s = widget.solicitud;
    if (s != null) {
      _inicio = s.fechaDesde.isAfter(_hoy)
          ? s.fechaDesde.habilSiguiente
          : _primerDia;
      _fin = s.fechaHasta.isBefore(_inicio)
          ? _inicio
          : _ultimoHabilHasta(s.fechaHasta);
      _jornadaFinal = s.dias.isEmpty
          ? JornadaVacacion.completa
          : s.dias.last.jornada;
      _motivo = TextEditingController(
        text: widget.modo == ModoSolicitud.editar ? s.motivoSolicitud : '',
      );
    } else {
      // Por defecto: hoy y el siguiente día hábil.
      _inicio = _primerDia;
      _fin = _inicio.sumarHabiles(1);
      _jornadaFinal = JornadaVacacion.completa;
      _motivo = TextEditingController();
    }
    _fijarJornadaSiVariosDias();
  }

  /// [d] si es hábil; si no, el viernes anterior (sin bajar de [_inicio]).
  DateTime _ultimoHabilHasta(DateTime d) {
    var r = DateTime(d.year, d.month, d.day);
    while (r.esFinDeSemana && r.isAfter(_inicio)) {
      r = DateTime(r.year, r.month, r.day - 1);
    }
    return r;
  }

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  /// Último día elegible: fin del año siguiente, ampliado si la solicitud
  /// guardada llega más lejos (si no, el selector no podría abrirse).
  DateTime get _ultimaFecha {
    final limite = DateTime(_hoy.year + 1, 12, 31);
    final guardada = widget.solicitud?.fechaHasta;
    final hasta = guardada != null && guardada.isAfter(limite)
        ? guardada
        : limite;
    return _fin.isAfter(hasta) ? _fin : hasta;
  }

  /// Selector nativo de fecha (calendario en Android, rueda en iOS).
  /// Sábados y domingos no se pueden elegir.
  Future<DateTime?> _fecha({
    required String titulo,
    required DateTime inicial,
    required DateTime desde,
  }) => showAdaptiveDatePicker(
    context: context,
    initialDate: inicial.isBefore(desde) ? desde : inicial,
    firstDate: desde,
    lastDate: _ultimaFecha,
    helpText: titulo,
    selectableDayPredicate: (d) => d.esHabil,
  );

  /// En Android el sistema ofrece un selector de rango (pantalla completa):
  /// las dos fechas se eligen en el mismo calendario. iOS no tiene selector
  /// de rango nativo, así que allí se usan dos ruedas seguidas.
  bool get _conSelectorDeRango {
    final p = Theme.of(context).platform;
    return p != TargetPlatform.iOS && p != TargetPlatform.macOS;
  }

  Future<void> _elegirRango() async {
    final rango = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _inicio, end: _fin),
      firstDate: _primerDia,
      lastDate: _ultimaFecha,
      helpText: 'Primer y último día',
      saveText: 'Listo',
      cancelText: 'Cancelar',
      // Sábados y domingos no se piden.
      selectableDayPredicate: (d, _, _) => d.esHabil,
    );
    if (rango == null || !mounted) return;
    setState(() {
      _errorEnvio = null;
      _fechasCambiadas = true;
      _inicio = DateUtils.dateOnly(rango.start);
      _fin = DateUtils.dateOnly(rango.end);
      _fijarJornadaSiVariosDias();
    });
  }

  /// iOS: "Primer día" pide las dos fechas seguidas: primero el inicio y, al
  /// confirmarlo, el último día. Cancelar el segundo conserva el inicio.
  Future<void> _elegirPrimerDia() async {
    final inicio = await _fecha(
      titulo: 'Primer día',
      inicial: _inicio,
      desde: _primerDia,
    );
    if (inicio == null || !mounted) return;
    setState(() {
      _errorEnvio = null;
      _fechasCambiadas = true;
      _inicio = DateUtils.dateOnly(inicio);
      if (_fin.isBefore(_inicio)) _fin = _inicio;
    });
    await _elegirUltimoDia();
    if (mounted) setState(_fijarJornadaSiVariosDias);
  }

  Future<void> _elegirUltimoDia() async {
    final fin = await _fecha(
      titulo: 'Último día',
      inicial: _fin,
      desde: _inicio,
    );
    if (fin == null || !mounted) return;
    setState(() {
      _errorEnvio = null;
      _fechasCambiadas = true;
      _fin = DateUtils.dateOnly(fin);
      _fijarJornadaSiVariosDias();
    });
  }

  /// Media jornada solo para un día: con varios días queda en completa.
  void _fijarJornadaSiVariosDias() {
    if (diasDelRango(_inicio, _fin).length > 1) {
      _jornadaFinal = JornadaVacacion.completa;
    }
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
      _porConfirmar = false;
      _avisoConfirmacion = null;
    });
    _diasEnviados = dias;
    _idsPrevios = {
      for (final s
          in ref.read(vacacionesProvider).value?.solicitudes ??
              const <SolicitudVacaciones>[])
        s.id,
    };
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
      await _confirmado(resultado);
    } on NetworkException {
      // Sin respuesta: no se sabe si se guardó.
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _porConfirmar = true;
      });
      await _comprobar();
    } on AppException catch (e) {
      if (mounted) setState(() => _errorEnvio = e.message);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _confirmado(SolicitudVacaciones resultado) async {
    if (!mounted) return;
    setState(() {
      _enviando = false;
      _porConfirmar = false;
      _avisoConfirmacion = null;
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
  }

  /// Busca en el historial la escritura cuya respuesta se perdió.
  Future<void> _comprobar() async {
    if (!mounted) return;
    setState(() => _comprobando = true);
    String aviso;
    try {
      ref.invalidate(vacacionesProvider);
      final estado = await ref.read(vacacionesProvider.future);
      if (!mounted) return;
      if (!estado.visible) {
        aviso =
            'No pudimos confirmar si se registró y no tienes permiso para ver '
            'tu historial. Consulta con Recursos Humanos antes de reenviarla.';
      } else {
        final registrada = _buscarRegistrada(estado.solicitudes);
        if (registrada != null) {
          setState(() => _comprobando = false);
          await _confirmado(registrada);
          return;
        }
        aviso =
            'Todavía no aparece en tu historial. Puede tardar unos segundos: '
            'comprueba de nuevo antes de volver a enviarla.';
      }
    } on AppException {
      aviso =
          'Se perdió la conexión y no sabemos si se registró. '
          'Comprueba de nuevo cuando tengas conexión.';
    }
    if (!mounted) return;
    setState(() {
      _comprobando = false;
      _avisoConfirmacion = aviso;
    });
  }

  SolicitudVacaciones? _buscarRegistrada(List<SolicitudVacaciones> lista) {
    String clave(Iterable<DiaSolicitud> dias) =>
        (dias
                .map(
                  (d) =>
                      '${BusinessClock.formatDate(d.fecha)}:${d.jornada.codigo}',
                )
                .toList()
              ..sort())
            .join(',');
    final enviados = clave(_diasEnviados);
    final original = widget.solicitud;
    for (final s in lista) {
      final coincide = switch (widget.modo) {
        ModoSolicitud.nueva =>
          !_idsPrevios.contains(s.id) &&
              s.estado == EstadoSolicitud.pendiente &&
              clave(s.dias) == enviados,
        ModoSolicitud.editar =>
          s.id == original!.id && clave(s.dias) == enviados,
        ModoSolicitud.reprogramar =>
          s.reprogramadaDesdeId == original!.id && clave(s.dias) == enviados,
      };
      if (coincide) return s;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final usuario = ref.watch(usuarioActualProvider);
    final estado = ref.watch(vacacionesProvider);
    final saldo = estado.value?.saldo;
    final original = widget.solicitud;

    // Al editar o reprogramar, la solicitud original deja de contar: si
    // estaba pendiente, sale de los pendientes; si estaba aprobada, su
    // consumo vuelve al saldo.
    final liberadoPendiente = original?.estado == EstadoSolicitud.pendiente
        ? original!.diasComprometidos
        : 0.0;
    final liberadoSaldo = original?.estado == EstadoSolicitud.aprobada
        ? original!.diasComprometidos
        : 0.0;

    // Sin cambios de fecha ni jornada se conservan los días registrados.
    final conservaDias =
        original != null && original.dias.isNotEmpty && !_fechasCambiadas;
    // Media jornada solo si es un único día; con varios días, completa.
    final variosDias = conservaDias
        ? original.dias.length > 1
        : diasDelRango(_inicio, _fin).length > 1;
    final jornada = variosDias ? JornadaVacacion.completa : _jornadaFinal;
    final dias = conservaDias
        ? original.dias
        : diasDelRango(_inicio, _fin, jornadaUltimoDia: jornada);
    final total = totalDias(dias);
    // El saldo solo informa: ManPower registra la solicitud aunque lo supere
    // y el validador decide al aprobar.
    final saldoActual = saldo == null ? null : saldo.saldo + liberadoSaldo;
    final otrosPendientes = saldo == null
        ? 0.0
        : saldo.pendientes - liberadoPendiente;
    final trasAprobar = saldoActual == null
        ? null
        : saldoActual - otrosPendientes - total;
    final excede = trasAprobar != null && trasAprobar < 0;
    final sinPermiso = !usuario.puede(widget.modo.permiso);
    final sinCuenta =
        estado.value?.visible == true && estado.value!.cuenta == null;

    final errorBloqueo = sinPermiso
        ? 'No tienes permiso para realizar esta acción.'
        : sinCuenta
        ? 'No tienes una cuenta activa de vacaciones.'
        : null;
    final aviso = excede
        ? 'Solicitas ${Fmt.dias(total)} y tu saldo actual es de '
              '${Fmt.dias(saldoActual!)}'
              '${otrosPendientes > 0 ? ' (${Fmt.number(otrosPendientes)} ya por aprobar)' : ''}. '
              'Si se registra, quedará pendiente de aprobación.'
        : null;

    final titulo = switch (widget.modo) {
      ModoSolicitud.nueva => 'Solicitar vacaciones',
      ModoSolicitud.editar => 'Editar solicitud ${original!.folioVisible}',
      ModoSolicitud.reprogramar =>
        'Reprogramar solicitud ${original!.folioVisible}',
    };

    return BottomSheetLayout(
      title: titulo,
      subtitle: saldoActual == null
          ? null
          : Text(
              'Saldo ${Fmt.dias(saldoActual)}'
              '${otrosPendientes > 0 ? ' · ${Fmt.number(otrosPendientes)} por aprobar' : ''}',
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
              fecha: conservaDias ? original.fechaDesde : _inicio,
              onTap: _conSelectorDeRango ? _elegirRango : _elegirPrimerDia,
            ),
            _FilaFecha(
              icono: Icons.flight_land_rounded,
              etiqueta: 'Último día',
              fecha: conservaDias ? original.fechaHasta : _fin,
              onTap: _conSelectorDeRango ? _elegirRango : _elegirUltimoDia,
            ),
          ],
        ),
        if (conservaDias) ...[
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: CaptionText(
              'Se conservan los ${original.dias.length} días registrados. '
              'Cambia las fechas para modificarlos.',
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: CaptionText(
            variosDias ? 'Jornada · varios días: completa' : 'Jornada',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        IgnorePointer(
          ignoring: variosDias,
          child: AnimatedOpacity(
            duration: AppMotion.stateChange,
            opacity: variosDias ? 0.45 : 1,
            child: SegmentedControl<JornadaVacacion>(
              selected: jornada,
              onChanged: (j) {
                if (variosDias) return;
                setState(() {
                  _jornadaFinal = j;
                  _fechasCambiadas = true;
                });
              },
              segments: [
                for (final j in JornadaVacacion.values)
                  Segment(
                    value: j,
                    label: '${j.etiqueta} (${Fmt.number(j.cantidad)})',
                  ),
              ],
            ),
          ),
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
                  valueColor: excede ? colors.tertiary : colors.primary,
                  labelOnTop: true,
                ),
              ),
              StatValue(
                label: 'Saldo si se aprueba',
                value: trasAprobar == null ? '—' : Fmt.dias(trasAprobar),
                valueColor: excede ? colors.error : null,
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
        FeedbackBanner(
          message: errorBloqueo == null ? aviso : null,
          type: FeedbackType.warning,
          textAlign: TextAlign.start,
        ),
        if (errorBloqueo == null && aviso != null)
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
        FeedbackBanner(
          message: _porConfirmar
              ? (_avisoConfirmacion ?? 'Comprobando si se registró…')
              : null,
          type: FeedbackType.warning,
          textAlign: TextAlign.start,
        ),
        if (_porConfirmar) const SizedBox(height: AppSpacing.lg),
        if (_porConfirmar) ...[
          PrimaryButton(
            label: 'Comprobar de nuevo',
            icon: Icons.refresh_rounded,
            loading: _comprobando,
            onPressed: _comprobar,
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: LinkButton(
              label: 'Enviar de nuevo',
              trailingIcon: null,
              onPressed: () {
                if (!_comprobando && !_enviando) _enviar(dias);
              },
            ),
          ),
        ] else
          PrimaryButton(
            label: switch (widget.modo) {
              ModoSolicitud.nueva => 'Enviar solicitud de vacaciones',
              ModoSolicitud.editar => 'Guardar cambios',
              ModoSolicitud.reprogramar => 'Reprogramar solicitud',
            },
            loading: _enviando,
            // No depende del saldo: con `crear` y sin `ver` también se envía.
            onPressed: (errorBloqueo != null || dias.isEmpty || _exito != null)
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
