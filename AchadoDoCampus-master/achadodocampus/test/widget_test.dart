import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:achadodocampus/api_service.dart';
import 'package:achadodocampus/home_page.dart';

Map<String, dynamic> _item(
  String id,
  String tipo,
  String titulo,
  String local,
  String categoria,
) => {
  'id': id,
  'autorNome': 'Ana Souza',
  'tipo': tipo,
  'titulo': titulo,
  'descricao': '',
  'local': local,
  'categoria': categoria,
  'status': 'ABERTO',
  'criadoEm': DateTime.now().toUtc().toIso8601String(),
  'comentarios': <dynamic>[],
};

final _allItems = [
  _item('1', 'PERDIDO', 'iPhone 14 Preto', 'Biblioteca', 'Eletrônicos'),
  _item('2', 'ENCONTRADO', 'Carteira couro', 'Bloco A', 'Documentos'),
  _item('3', 'PERDIDO', 'Mochila preta', 'Biblioteca', 'Outros'),
];

const _stats = {
  'perdidos': 3,
  'encontrados': 1,
  'categorias': [
    {'nome': 'Eletrônicos', 'total': 2},
    {'nome': 'Documentos', 'total': 1},
  ],
  'locais': [
    {'nome': 'Biblioteca', 'perdidos': 2, 'encontrados': 1},
    {'nome': 'Bloco A', 'perdidos': 1, 'encontrados': 0},
  ],
};

const _emptyStats = {
  'perdidos': 0,
  'encontrados': 0,
  'categorias': <dynamic>[],
  'locais': <dynamic>[],
};

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// Simula o backend: GET /itens (com tipo/busca) e GET /itens/estatisticas.
MockClient _fakeBackend(
  List<Uri> requests, {
  Object stats = _stats,
  bool itemsFail = false,
}) {
  final notifications = <Map<String, dynamic>>[
    {
      'id': 'n1',
      'usuarioId': 'u1',
      'tipo': 'NOVO_ITEM',
      'titulo': 'Novo item perdido no campus',
      'mensagem': 'Ana Souza publicou: Mochila preta',
      'itemId': '3',
      'itemTitulo': 'Mochila preta',
      'lida': false,
      'criadaEm': DateTime.now().toUtc().toIso8601String(),
    },
  ];
  return MockClient((request) async {
    requests.add(request.url);
    if (request.url.path == '/notificacoes' && request.method == 'GET') {
      return _json(notifications);
    }
    if (request.url.path == '/notificacoes/nao-lidas/contagem') {
      return _json({'naoLidas': notifications.where((n) => n['lida'] == false).length});
    }
    if (request.method == 'PATCH' && request.url.path == '/notificacoes/lidas') {
      for (final notification in notifications) {
        notification['lida'] = true;
      }
      return http.Response('', 204);
    }
    if (request.method == 'PATCH' && request.url.path.endsWith('/lida')) {
      final id = request.url.path.split('/').elementAt(2);
      final notification = notifications.firstWhere((n) => n['id'] == id);
      notification['lida'] = true;
      return _json(notification);
    }
    if (request.url.path == '/itens/estatisticas') return _json(stats);
    if (request.url.path == '/itens') {
      if (itemsFail) return http.Response('erro', 500);
      final tipo = request.url.queryParameters['tipo'];
      final busca = (request.url.queryParameters['busca'] ?? '').toLowerCase();
      final result = _allItems.where((item) {
        final titulo = (item['titulo'] as String).toLowerCase();
        return (tipo == null || item['tipo'] == tipo) &&
            (busca.isEmpty || titulo.contains(busca));
      }).toList();
      return _json(result);
    }
    return http.Response('não encontrado', 404);
  });
}

Future<void> _openHome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    const MaterialApp(home: HomePage(userEmail: 'teste@email.com')),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('busca consulta a API e mostra só os itens que combinam', (
    tester,
  ) async {
    final requests = <Uri>[];
    ApiService().client = _fakeBackend(requests);
    await _openHome(tester);

    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();
    expect(find.text('Buscar itens'), findsOneWidget);
    expect(find.text('3 itens próximos ao campus'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'iphone');
    await tester.pump(const Duration(milliseconds: 400)); // debounce
    await tester.pumpAndSettle();

    expect(find.text('iPhone 14 Preto'), findsOneWidget);
    expect(find.text('Mochila preta'), findsNothing);
    expect(find.text('1 item próximo ao campus'), findsOneWidget);
    expect(
      requests.any(
        (u) => u.path == '/itens' && u.queryParameters['busca'] == 'iphone',
      ),
      isTrue,
    );

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Buscas Recentes'), findsOneWidget);
  });

  testWidgets('busca sem resultado mostra o estado vazio', (tester) async {
    ApiService().client = _fakeBackend([]);
    await _openHome(tester);

    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Nenhum item encontrado'), findsOneWidget);
  });

  testWidgets('busca mostra erro e permite tentar de novo', (tester) async {
    ApiService().client = _fakeBackend([], itemsFail: true);
    await _openHome(tester);

    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();

    expect(find.text('Erro ao carregar os itens (500).'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });

  testWidgets('dashboard mostra números da API e recarrega ao trocar período', (
    tester,
  ) async {
    final requests = <Uri>[];
    ApiService().client = _fakeBackend(requests);
    await _openHome(tester);

    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('33%'), findsOneWidget); // 1 encontrado / 3 perdidos
    expect(find.text('Distribuição dos itens perdidos'), findsOneWidget);
    expect(find.text('Locais do Campus'), findsOneWidget);

    await tester.tap(find.text('7d'));
    await tester.pumpAndSettle();
    expect(
      requests.any(
        (u) =>
            u.path == '/itens/estatisticas' &&
            u.queryParameters['periodo'] == '7d',
      ),
      isTrue,
    );
  });

  testWidgets('dashboard sem itens no período mostra aviso', (tester) async {
    ApiService().client = _fakeBackend([], stats: _emptyStats);
    await _openHome(tester);

    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('Nenhum item publicado neste período.'), findsOneWidget);
    expect(find.text('Distribuição dos itens perdidos'), findsNothing);
  });

  testWidgets('notificações aparecem e podem ser marcadas como lidas', (tester) async {
    final requests = <Uri>[];
    ApiService().client = _fakeBackend(requests);
    await _openHome(tester);

    await tester.tap(find.text('Notificações'));
    await tester.pumpAndSettle();

    expect(find.text('Novo item perdido no campus'), findsOneWidget);
    expect(find.text('Não lidas (1)'), findsOneWidget);

    await tester.tap(find.text('Novo item perdido no campus'));
    await tester.pumpAndSettle();

    expect(
      requests.any((u) => u.path == '/notificacoes/n1/lida'),
      isTrue,
    );
    await tester.tap(find.text('Não lidas'));
    await tester.pumpAndSettle();
    expect(find.text('Tudo em dia por aqui!'), findsOneWidget);
  });

}
