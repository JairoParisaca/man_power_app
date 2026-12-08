import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_info.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_mode_controller.dart';
import '../core/theme/transition/theme_transition.dart';
import 'router/app_router.dart';

class KaisApp extends ConsumerWidget {
  const KaisApp({super.key});

  /// Límite de escalado de texto: respeta la preferencia del sistema sin
  /// romper el diseño con tamaños extremos.
  static const _maxTextScale = 1.35;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      // Durante la transición líquida el cambio debe ser instantáneo debajo de
      // la mancha; el resto del tiempo se interpola suavemente.
      themeAnimationDuration: ThemeTransition.isRunning(context)
          ? Duration.zero
          : const Duration(milliseconds: 150),
      routerConfig: ref.watch(appRouterProvider),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es'), Locale('es', 'MX'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxTextScale,
        child: child!,
      ),
    );
  }
}
