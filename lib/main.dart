import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'core/config/app_info.dart';
import 'core/theme/transition/theme_transition.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final info = await AppInfo.load();

  runApp(
    ProviderScope(
      overrides: appOverrides(prefs: prefs, info: info),
      child: const ThemeTransitionHost(child: KaisApp()),
    ),
  );
}
