import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cafeitsh_app/ui/tema.dart';
import 'package:cafeitsh_app/ui/widgets/pestanas_azules.dart';

void main() {
  testWidgets('la banda de pestañas usa el azul de Caja y conserva el hijo', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaCafeteria.tema(),
        home: const Scaffold(
          body: PestanasAzules(child: Text('Contenido de pestañas')),
        ),
      ),
    );

    expect(find.text('Contenido de pestañas'), findsOneWidget);

    final Container banda = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(PestanasAzules),
            matching: find.byType(Container),
          )
          .first,
    );
    final BoxDecoration decoracion = banda.decoration! as BoxDecoration;
    expect(decoracion.color, TemaCafeteria.azulCaja);
  });
}
