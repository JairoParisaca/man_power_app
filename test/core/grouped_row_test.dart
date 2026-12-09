import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_power_app/core/theme/app_theme.dart';
import 'package:man_power_app/core/widgets/widgets.dart';

void main() {
  testWidgets('un grupo largo solo construye las filas visibles', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: PageScrollView(
            children: [
              const SectionHeader(title: 'Mis solicitudes'),
              ...GroupedRow.rows([
                for (var i = 0; i < 300; i++) Text('Fila $i'),
              ]),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Fila 0'), findsOneWidget);
    expect(find.text('Fila 299'), findsNothing);
    expect(find.byType(GroupedRow).evaluate().length, lessThan(60));
    // Entre filas del grupo no hay espacio extra: se tocan.
    final a = tester.getBottomLeft(find.byType(GroupedRow).at(0)).dy;
    final b = tester.getTopLeft(find.byType(GroupedRow).at(1)).dy;
    expect(b, a);
  });
}
