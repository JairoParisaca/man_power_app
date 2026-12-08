import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_power_app/app/app.dart';
import 'package:man_power_app/app/bootstrap.dart';
import 'package:man_power_app/core/config/app_config.dart';
import 'package:man_power_app/core/network/network_providers.dart';
import 'package:man_power_app/core/storage/token_storage.dart';
import 'package:man_power_app/core/utils/business_clock.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_api_backend.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  // Martes 8 dic 2026, 11:00 en Bolivia.
  BusinessClock.nowUtc = () => DateTime.utc(2026, 12, 8, 15);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...appOverrides(
          prefs: prefs,
          config: const AppConfig(apiBaseUrl: 'https://test.local/api'),
        ),
        apiTransportProvider.overrideWithValue(FakeApiBackend()),
        tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
      ],
      child: const KaisApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).at(0), 'mgarcia');
  await tester.enterText(find.byType(TextField).at(1), 'secreto123');
  await tester.tap(find.text('Iniciar sesión'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('credenciales inválidas muestran el error de la API', (
    tester,
  ) async {
    await _pumpApp(tester);
    await tester.enterText(find.byType(TextField).at(0), 'mgarcia');
    await tester.enterText(find.byType(TextField).at(1), '12');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Credenciales invalidas'), findsOneWidget);
  });

  testWidgets('login lleva a Inicio y se navega por las pestañas', (
    tester,
  ) async {
    await _pumpApp(tester);
    expect(find.text('Bienvenido'), findsOneWidget);
    await _login(tester);

    expect(find.text('Hoy'), findsOneWidget);
    expect(find.text('Mariana García'), findsOneWidget);
    expect(find.text('Contabilidad · #1042'), findsOneWidget);
    expect(find.text('Marca en el biométrico'), findsOneWidget);
    expect(find.text('07:30 – 16:30'), findsOneWidget);

    await tester.tap(find.text('Asistencias').last);
    await tester.pumpAndSettle();
    expect(find.text('Registros recientes'), findsOneWidget);
    await tester.tap(find.textContaining('Marcaciones ('));
    await tester.pumpAndSettle();
    expect(find.text('Marcaciones brutas'), findsOneWidget);
    expect(find.text('Página 1 de 1'), findsOneWidget);

    await tester.tap(find.text('Vacaciones').last);
    await tester.pumpAndSettle();
    expect(find.text('Mis solicitudes'), findsOneWidget);
    expect(find.text('11.5 días'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Periodos y movimientos'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Adquisición anual'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ver detalle ›'),
      -300,
      scrollable: find.byType(Scrollable).last,
    );

    // Detalle de la solicitud pendiente.
    await tester.tap(find.text('Ver detalle ›'));
    await tester.pumpAndSettle();
    expect(find.text('Detalle de solicitud'), findsOneWidget);
    expect(find.text('PENDIENTE'), findsOneWidget);
    expect(find.text('Anular solicitud'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Cerrar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Perfil').last);
    await tester.pumpAndSettle();
    expect(find.text('jairo.fpl'), findsOneWidget);
    expect(find.text('Empleado móvil'), findsOneWidget);
  });

  testWidgets('el botón + abre el bottom sheet de vacaciones', (tester) async {
    await _pumpApp(tester);
    await _login(tester);

    await tester.tap(find.bySemanticsLabel('Solicitar vacaciones'));
    await tester.pumpAndSettle();
    expect(find.text('Enviar solicitud de vacaciones'), findsOneWidget);
    expect(find.text('3 días'), findsOneWidget);
    expect(find.text('Mañana (0.5)'), findsOneWidget);

    await tester.tap(find.text('Mañana (0.5)'));
    await tester.pumpAndSettle();
    expect(find.text('2.5 días'), findsOneWidget);
  });

  testWidgets('el interruptor cambia a modo oscuro', (tester) async {
    await _pumpApp(tester);
    final ctx = tester.element(find.text('Bienvenido'));
    expect(Theme.of(ctx).brightness, Brightness.light);

    await tester.tap(
      find.bySemanticsLabel('Cambiar entre modo claro y modo oscuro'),
    );
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Bienvenido'))).brightness,
      Brightness.dark,
    );
    expect(find.text('Oscuro'), findsOneWidget);
  });
}
