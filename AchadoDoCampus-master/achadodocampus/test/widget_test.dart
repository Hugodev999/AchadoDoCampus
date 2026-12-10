import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:achadodocampus/home_page.dart';

void main() {
  testWidgets('busca pesquisa itens e aplica filtro por encontrados', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: HomePage(userEmail: 'teste@email.com')),
    );

    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();

    expect(find.text('Buscar itens'), findsOneWidget);
    expect(find.text('6 itens próximos ao campus'), findsOneWidget);

    final searchField = find.byType(TextField);
    await tester.enterText(searchField, 'iPhone 14');
    await tester.pumpAndSettle();
    expect(find.text('iPhone 14 Preto'), findsOneWidget);
    expect(find.text('1 item próximo ao campus'), findsOneWidget);

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Buscas Recentes'), findsOneWidget);
    await tester.tap(find.text('Limpar'));
    await tester.pumpAndSettle();

    expect(find.text('Buscas Recentes'), findsNothing);
    expect(find.text('6 itens próximos ao campus'), findsOneWidget);
    expect(tester.widget<TextField>(searchField).controller!.text, isEmpty);

    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Encontrados'));
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();

    expect(find.text('3 itens próximos ao campus'), findsOneWidget);
  });

  testWidgets('início mostra publicações e permite abrir o dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: HomePage(userEmail: 'teste@email.com')),
    );

    expect(find.text('Achados do Campus'), findsOneWidget);
    expect(find.text('Mochila preta perdida'), findsOneWidget);
    expect(find.text('Tenho informações'), findsNWidgets(2));

    await tester.tap(find.text('Itens encontrados'));
    await tester.pumpAndSettle();
    expect(find.text('Chaves encontradas no RU'), findsOneWidget);

    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();
    expect(find.text('Estatísticas do\ncampus'), findsOneWidget);

    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
    expect(find.text('Mochila preta perdida'), findsOneWidget);
  });

  testWidgets('dashboard mostra estatísticas e permite publicar item', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: HomePage(userEmail: 'teste@email.com')),
    );

    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();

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
