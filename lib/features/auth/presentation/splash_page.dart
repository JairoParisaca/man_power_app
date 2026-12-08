import 'package:flutter/material.dart';

import '../../../core/theme/tokens/app_spacing.dart';
import '../../../core/widgets/widgets.dart';

/// Pantalla breve mientras se restaura la sesión guardada.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLogo(width: 120, height: 64),
            SizedBox(height: AppSpacing.xl),
            CircularProgressIndicator.adaptive(),
          ],
        ),
      ),
    );
  }
}
