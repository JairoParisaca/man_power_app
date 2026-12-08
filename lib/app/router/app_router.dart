import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/login_page.dart';
import '../shell/main_shell.dart';
import 'app_destinations.dart';
import 'app_routes.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouterProvider = Provider<GoRouter>((ref) {
  // Notifica al router cuando cambia la sesión para reevaluar `redirect`.
  final sesion = ValueNotifier<bool>(ref.read(authControllerProvider) != null);
  ref.listen(
    authControllerProvider,
    (_, empleado) => sesion.value = empleado != null,
  );
  ref.onDispose(sesion.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: AppRoutes.login,
    debugLogDiagnostics: kDebugMode,
    refreshListenable: sesion,
    redirect: (context, state) {
      final autenticado = sesion.value;
      final enLogin = state.matchedLocation == AppRoutes.login;
      if (!autenticado) return enLogin ? null : AppRoutes.login;
      if (enLogin) return AppRoutes.inicio;
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginPage()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          for (final d in appDestinations)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: d.path,
                  builder: (context, _) => d.builder(context),
                ),
              ],
            ),
        ],
      ),
    ],
  );
});
