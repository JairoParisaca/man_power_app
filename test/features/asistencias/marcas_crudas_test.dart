import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_power_app/core/theme/app_theme.dart';
import 'package:man_power_app/features/asistencias/presentation/widgets/tramos_del_dia.dart';

void main() {
  testWidgets('sin tramos, las marcas crudas se muestran solo como horas', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: MarcasEnPildoras.deMarcas([
            DateTime(2026, 12, 9, 7, 38),
            DateTime(2026, 12, 9, 7, 39), // duplicada: no desplaza etiquetas
          ], 4),
        ),
      ),
    );
    expect(find.text('Ent'), findsNothing);
    expect(find.text('Sal'), findsNothing);
    expect(find.text('Marca'), findsNWidgets(4));
    expect(find.text('07:38'), findsOneWidget);
    expect(find.text('--:--'), findsNWidgets(2));
  });
}
