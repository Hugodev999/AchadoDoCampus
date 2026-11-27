import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:achadodocampus/home_page.dart';

void main() {
  testWidgets('dashboard mostra estatísticas e permite publicar item', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: HomePage(userEmail: 'teste@email.com')),
    );

    expect(find.text('Estatísticas do\ncampus'), findsOneWidget);
    expect(find.text('74'), findsNWidgets(2));
    expect(find.text('52'), findsOneWidget);
    expect(find.text('70%'), findsOneWidget);
    expect(find.text('Distribuição dos itens perdidos'), findsOneWidget);

    final donut = find.byKey(const ValueKey('distribution-donut'));
    final donutRect = tester.getRect(donut);
    await tester.tapAt(donutRect.center + const Offset(42, -23));
    await tester.pumpAndSettle();
    expect(find.text('25'), findsNWidgets(2));
    expect(find.text('Eletrônicos'), findsNWidgets(2));

    await tester.tapAt(donutRect.center);
    await tester.pumpAndSettle();
    expect(find.text('itens'), findsOneWidget);

    await tester.tap(find.text('Eletrônicos').last);
    await tester.pumpAndSettle();
    expect(find.text('25'), findsNWidgets(2));

    await tester.tap(find.text('Eletrônicos').last);
    await tester.pumpAndSettle();
    expect(find.text('itens'), findsOneWidget);

    final locationsChart = find.byKey(const ValueKey('locations-chart'));
    final chartSemantics = find.byKey(
      const ValueKey('locations-chart-semantics'),
    );
    await tester.ensureVisible(locationsChart);
    await tester.pumpAndSettle();
    final chartRect = tester.getRect(locationsChart);
    expect(tester.widget<Semantics>(chartSemantics).properties.label, isEmpty);
    await tester.tapAt(
      Offset(chartRect.left + chartRect.width * 0.52, chartRect.top + 80),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Semantics>(chartSemantics).properties.label,
      isNotEmpty,
    );

    await tester.tapAt(Offset(chartRect.left + 20, chartRect.top + 80));
    await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(chartSemantics).properties.label, isEmpty);

    await tester.tap(find.text('7d'));
    await tester.pumpAndSettle();
    expect(find.text('7d'), findsOneWidget);

    final increaseCategory = find.byTooltip('Aumentar Categoria: Eletrônicos');
    await tester.ensureVisible(increaseCategory);
    await tester.tap(increaseCategory);
    await tester.pumpAndSettle();
    expect(find.text('75 itens'), findsOneWidget);
    expect(find.text('26'), findsOneWidget);

    final increaseLostAtLocation = find.byTooltip('Aumentar Perdidos').first;
    await tester.ensureVisible(increaseLostAtLocation);
    await tester.tap(increaseLostAtLocation);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Itens perdidos'));
    await tester.pumpAndSettle();
    expect(find.text('75'), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'Chave encontrada na biblioteca',
    );
    await tester.tap(find.text('Publicar item'));
    await tester.pumpAndSettle();

    expect(find.text('Chave encontrada na biblioteca'), findsOneWidget);
  });
}
