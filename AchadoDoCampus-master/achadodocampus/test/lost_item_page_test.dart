import 'dart:convert';

import 'package:achadodocampus/api_service.dart';
import 'package:achadodocampus/lost_item_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _itemId = 'perdido-1';
const _detalhe = '/itens/$_itemId';
const _comentarios = '$_detalhe/comentarios';

http.Response _json(Object dados, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(dados)),
  status,
  headers: {'Content-Type': 'application/json; charset=utf-8'},
);

Map<String, Object> _item(String status) => {
  'id': _itemId,
  'autorNome': 'Ana',
  'tipo': 'PERDIDO',
  'titulo': 'Mochila perdida',
  'descricao': 'Mochila esquecida depois da aula.',
  'local': 'Biblioteca',
  'status': status,
  'criadoEm': '2026-12-12T10:00:00Z',
};

void main() {
  testWidgets('exibe o detalhe, lista comentários e envia pelo endpoint', (
    tester,
  ) async {
    Map<String, dynamic>? enviado;
    ApiService().client = MockClient((request) async {
      if (request.url.path == _detalhe) return _json(_item('ABERTO'));
      if (request.url.path == '$_detalhe/correspondencias') {
        return _json([
          {'id': 'achado-1', 'local': 'Bloco D', 'mesmoLocal': false},
        ]);
      }
      expect(request.url.path, _comentarios);
      if (request.method == 'GET') {
        return _json([
          {'autorNome': 'João', 'texto': 'Pergunte na portaria.'},
        ]);
      }
      expect(request.method, 'POST');
      enviado = jsonDecode(request.body) as Map<String, dynamic>;
      return _json({'autorNome': 'Ana', 'texto': enviado!['texto']}, 201);
    });

    await tester.pumpWidget(
      const MaterialApp(home: LostItemPage(itemId: _itemId)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mochila perdida'), findsOneWidget);
    expect(find.text('Biblioteca'), findsOneWidget);
    expect(find.text('Perdido'), findsOneWidget);
    expect(find.text('Possível correspondência'), findsOneWidget);
    expect(find.text('Pergunte na portaria.'), findsOneWidget);

    await tester.tap(find.text('Tenho informações'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );
    await tester.enterText(find.byType(TextFormField), 'Vou verificar.');
    await tester.tap(find.byTooltip('Enviar comentário'));
    await tester.pumpAndSettle();
    expect(enviado, {'texto': 'Vou verificar.'});
    expect(find.text('Vou verificar.'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets(
    'expande as respostas e envia uma resposta vinculada ao comentário',
    (tester) async {
      Map<String, dynamic>? enviado;
      ApiService().client = MockClient((request) async {
        if (request.url.path == _detalhe) return _json(_item('ABERTO'));
        if (request.url.path == '$_detalhe/correspondencias') return _json([]);
        expect(request.url.path, _comentarios);
        if (request.method == 'GET') {
          return _json([
            {'id': 'c1', 'autorNome': 'João', 'texto': 'Pergunte na portaria.'},
            {
              'id': 'c2',
              'respostaA': 'c1',
              'autorNome': 'Ana',
              'texto': 'A portaria abre às oito.',
            },
          ]);
        }
        enviado = jsonDecode(request.body) as Map<String, dynamic>;
        return _json({'id': 'c3', 'autorNome': 'Ana', ...enviado!}, 201);
      });

      await tester.pumpWidget(
        const MaterialApp(home: LostItemPage(itemId: _itemId)),
      );
      await tester.pumpAndSettle();
      expect(find.text('A portaria abre às oito.'), findsNothing);
      await tester.tap(find.text('Ver 1 resposta'));
      await tester.pumpAndSettle();
      expect(find.text('A portaria abre às oito.'), findsOneWidget);
      await tester.tap(find.text('Responder'));
      await tester.pumpAndSettle();
      expect(find.text('Respondendo a João'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'Vou passar lá.');
      await tester.tap(find.byTooltip('Enviar comentário'));
      await tester.pumpAndSettle();
      expect(enviado, {'texto': 'Vou passar lá.', 'respostaA': 'c1'});
      expect(find.text('Vou passar lá.'), findsOneWidget);
    },
  );

  testWidgets(
    'item resolvido não consulta comentários nem mostra o formulário',
    (tester) async {
      ApiService().client = MockClient((request) async {
        expect(request.url.path, _detalhe);
        return _json(_item('RESOLVIDO'));
      });

      await tester.pumpWidget(
        const MaterialApp(home: LostItemPage(itemId: _itemId)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Resolvido'), findsOneWidget);
      expect(
        find.text('Comentários indisponíveis para itens resolvidos.'),
        findsOneWidget,
      );
      expect(find.byType(TextFormField), findsNothing);
    },
  );
}
