import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';

/// Logo de KAIS: usa la versión verde en modo claro y la blanca en oscuro.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.width, this.height});

  static const _light = 'assets/images/kais_logo_light.png';
  static const _dark = 'assets/images/kais_logo_dark.png';

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      context.isDark ? _dark : _light,
      width: width,
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'Logo de KAIS',
      gaplessPlayback: true,
    );
  }
}
