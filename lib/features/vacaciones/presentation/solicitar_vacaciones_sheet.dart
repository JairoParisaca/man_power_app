import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/theme/tokens/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/vacaciones.dart';
import 'vacaciones_providers.dart';

/// Abre el bottom sheet "Solicitar vacaciones" desde cualquier pantalla.
Future<void> showSolicitarVacacionesSheet(BuildContext context) =>
    showAppBottomSheet<void>(
      context,
      builder: (_) => const SolicitarVacacionesSheet(),
    );

class SolicitarVacacionesSheet extends ConsumerStatefulWidget {
  const SolicitarVacacionesSheet({super.key});

  @override
  ConsumerState<SolicitarVacacionesSheet> createState() =>
      _SolicitarVacacionesSheetState();
}

class _SolicitarVacacionesSheetState
    extends ConsumerState<SolicitarVacacionesSheet> {
  final _nota = TextEditingController();
  late final DateTime _hoy = DateUtils.dateOnly(DateTime.now());
  late DateTime _inicio = _hoy.add(const Duration(days: 20));
  late DateTime _fin = _inicio.add(const Duration(days: 2));
  bool _enviando = false;
  String? _exito;
  String? _errorEnvio;

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha({required bool esInicio}) async {
    final elegida = await showAdaptiveDatePicker(
      context: context,
      initialDate: esInicio ? _inicio : _fin,
      firstDate: esInicio ? _hoy : _inicio,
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

  Future<void> _enviar() async {
    setState(() {
      _enviando = true;
      _errorEnvio = null;
    });
    try {
      final solicitud = await ref
          .read(vacacionesProvider.notifier)
          .solicitarVacaciones(inicio: _inicio, fin: _fin, nota: _nota.text);
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _exito =
            'Solicitud enviada a Recursos Humanos · Folio ${solicitud.folioVisible}';
      });
      await Future<void>.delayed(const Duration(milliseconds: 900));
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
    final estado = ref.watch(vacacionesProvider);
    final saldo = estado.value?.saldo;

    final dias = calcularDiasSolicitados(_inicio, _fin);
    final maximo = saldo?.maxSolicitable ?? 0;
    final excede = saldo != null && dias > maximo;
    final restante = ((saldo?.disponibles ?? 0) - dias).clamp(0, 999);
    final errorLimite = excede
        ? 'No puedes solicitar más de ${Fmt.days(maximo)} disponibles. '
              'Ajusta las fechas para continuar.'
        : null;

    return BottomSheetLayout(
      title: 'Solicitar vacaciones',
      subtitle: saldo == null
          ? null
          : Text(
              '${Fmt.days(saldo.disponibles)} disponibles '
              '(${saldo.asignados} asignados − ${saldo.pedidos} '
              '${saldo.pedidos == 1 ? 'usado' : 'usados'})',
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: StatValue(
                  label: 'Días a descontar',
                  value: Fmt.days(dias),
                  valueStyle: context.text.headlineMedium,
                  valueColor: excede ? colors.error : colors.primary,
                  labelOnTop: true,
                ),
              ),
              StatValue(
                label: 'Saldo restante',
                value: Fmt.days(restante),
                valueStyle: context.text.titleLarge,
                crossAxisAlignment: CrossAxisAlignment.end,
                labelOnTop: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FeedbackBanner(
          message: errorLimite ?? _errorEnvio,
          type: FeedbackType.error,
          textAlign: TextAlign.start,
        ),
        if (errorLimite != null || _errorEnvio != null)
          const SizedBox(height: AppSpacing.lg),
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: AppRadius.lgAll,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CaptionText('Nota para Recursos Humanos (opcional)'),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _nota,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                style: context.text.bodyMedium,
                decoration: InputDecoration(
                  hintText: 'Ej. Viaje familiar de fin de año',
                  hintStyle: context.text.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FeedbackBanner(message: _exito, type: FeedbackType.success),
        if (_exito != null) const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: 'Enviar solicitud de vacaciones',
          loading: _enviando,
          onPressed: (saldo == null || excede || dias == 0 || _exito != null)
              ? null
              : _enviar,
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
