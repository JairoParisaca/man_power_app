import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_power_app/core/theme/transition/theme_transition.dart';

void main() {
  testWidgets('durante la transición la vista marcada no se mueve ni se '
      'recrea: sigue en su lugar, ya con el tema nuevo', (tester) async {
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

    final barra = find.byKey(const Key('barra'));
    final estadoAntes = tester.element(barra);

    await tester.tap(find.text('Cambiar'));
    await tester.pump();
    await tester.pump();
    // Misma instancia, dentro de MaterialApp y ya con el tema nuevo.
    expect(find.text('dark'), findsOneWidget);
    expect(
      find.ancestor(of: barra, matching: find.byType(MaterialApp)),
      findsOneWidget,
    );
    expect(tester.element(barra), same(estadoAntes));
    expect(tester.getRect(barra).bottom, greaterThan(540));

    await tester.pumpAndSettle();
    expect(tester.element(barra), same(estadoAntes));
    expect(find.text('dark'), findsOneWidget);
  });
}
