import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/business_clock.dart';
import '../../domain/jornada_en_vivo.dart';

/// Tiempo trabajado hoy ("4h 35m trabajadas") calculado con las marcas y la
/// hora del dispositivo. Mientras haya un tramo abierto se actualiza al
/// cambiar cada minuto.
class TrabajadoEnVivo extends StatefulWidget {
  const TrabajadoEnVivo({
    super.key,
    required this.marcas,
    this.color,
    this.sufijo = 'trabajadas',
  });

  /// Marcas por posición (minuto del día; `null` = sin marcar).
  final List<int?> marcas;
  final Color? color;

  /// Texto pequeño junto a la cifra; `null` para omitirlo.
  final String? sufijo;

  @override
  State<TrabajadoEnVivo> createState() => _TrabajadoEnVivoState();
}

class _TrabajadoEnVivoState extends State<TrabajadoEnVivo> {
  Timer? _timer;

  bool get _enCurso => widget.marcas.where((m) => m != null).length.isOdd;

  @override
  void initState() {
    super.initState();
    _programar();
  }

  @override
  void didUpdateWidget(TrabajadoEnVivo old) {
    super.didUpdateWidget(old);
    _programar();
  }

  void _programar() {
    _timer?.cancel();
    _timer = null;
    if (!_enCurso) return;
    final ahora = BusinessClock.now();
    final espera = Duration(
      seconds: 60 - ahora.second,
      milliseconds: -ahora.millisecond,
    );
    _timer = Timer(espera, () {
      if (!mounted) return;
      setState(() {});
      _programar();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final texto = horasMinutos(
      minutosTrabajados(
        widget.marcas,
        ahora: minutoDelDia(BusinessClock.now()),
      ),
    );
    final sufijo = widget.sufijo;
    return Semantics(
      label: '$texto trabajadas hoy',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: texto,
              style: context.text.displayMedium?.copyWith(
                color: widget.color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (sufijo != null)
              TextSpan(
                text: '  $sufijo',
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.fade,
        softWrap: false,
      ),
    );
  }
}
