import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_power_app/app/app.dart';
import 'package:man_power_app/core/storage/preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const KaisApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('login lleva a Inicio y se navega por las pestañas', (
    tester,
  ) async {
    await _pumpApp(tester);
    expect(find.text('Bienvenido'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'mgarcia.kais');
    await tester.enterText(find.byType(TextField).at(1), 'secreto123');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Hoy'), findsOneWidget);
    expect(find.text('Mariana García'), findsOneWidget);
    expect(find.text('Checar entrada mañana'), findsOneWidget);

    final checar = find.text('Checar entrada mañana');
    await tester.tap(checar);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Checar salida almuerzo'), findsOneWidget);

    await tester.tap(find.text('Asistencias').last);
    await tester.pumpAndSettle();
    expect(find.text('Registros recientes'), findsOneWidget);

    await tester.tap(find.text('Vacaciones').last);
    await tester.pumpAndSettle();
    expect(find.text('Mis solicitudes'), findsOneWidget);

    await tester.tap(find.text('Perfil').last);
    await tester.pumpAndSettle();
    expect(find.text('jairo.fpl'), findsOneWidget);
  });

  testWidgets('el botón + abre el bottom sheet de vacaciones', (tester) async {
    await _pumpApp(tester);
    await tester.enterText(find.byType(TextField).at(0), 'mgarcia.kais');
    await tester.enterText(find.byType(TextField).at(1), 'secreto123');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Solicitar vacaciones'));
    await tester.pumpAndSettle();
    expect(find.text('Enviar solicitud de vacaciones'), findsOneWidget);
    expect(find.text('3 días'), findsOneWidget);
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
