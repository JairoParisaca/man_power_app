import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_power_app/core/theme/transition/theme_transition.dart';

void main() {
  testWidgets('durante la transición la vista marcada se pinta encima de la '
      'captura con el tema nuevo, y al terminar vuelve a su lugar', (
    tester,
  ) async {
    var modo = ThemeMode.light;
    late StateSetter cambiar;
    await tester.pumpWidget(
      ThemeTransitionHost(
        child: StatefulBuilder(
          builder: (context, setState) {
            cambiar = setState;
            return MaterialApp(
              theme: ThemeData.light(),
              darkTheme: ThemeData.dark(),
              themeMode: modo,
              themeAnimationDuration: Duration.zero,
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => ThemeTransition.run(
                      context,
                      origin: Offset.zero,
                      apply: () => cambiar(() => modo = ThemeMode.dark),
                    ),
                    child: const Text('Cambiar'),
                  ),
                ),
                bottomNavigationBar: SizedBox(
                  height: 60,
                  child: ThemeTransitionForeground(
                    child: Builder(
                      builder: (context) => Text(
                        Theme.of(context).brightness.name,
                        key: const Key('barra'),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    expect(find.text('light'), findsOneWidget);

    await tester.tap(find.text('Cambiar'));
    await tester.pump();
    await tester.pump();
    // Encima de la captura (fuera de MaterialApp) y ya con el tema nuevo.
    final barra = find.byKey(const Key('barra'));
    expect(barra, findsOneWidget);
    expect(find.text('dark'), findsOneWidget);
    expect(
      find.ancestor(of: barra, matching: find.byType(MaterialApp)),
      findsNothing,
    );
    expect(tester.getRect(barra).bottom, greaterThan(540));

    await tester.pumpAndSettle();
    expect(
      find.ancestor(of: barra, matching: find.byType(MaterialApp)),
      findsOneWidget,
    );
    expect(find.text('dark'), findsOneWidget);
  });
}
