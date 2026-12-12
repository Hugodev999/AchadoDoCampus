import 'package:achadodocampus/estruturas/arvore_cadastro.dart';
import 'package:achadodocampus/estruturas/pilha_buscas.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a pilha retira as buscas em ordem inversa à inserção', () {
    final pilha = PilhaBuscas()
      ..empilhar('mochila')
      ..empilhar('caderno');

    expect(pilha.desempilhar(), 'caderno');
    expect(pilha.desempilhar(), 'mochila');
    expect(pilha.desempilhar(), isNull);
  });

  test(
    'o histórico sobe buscas repetidas e guarda as quatro mais recentes',
    () {
      final pilha = PilhaBuscas();
      for (final busca in ['a', 'b', 'c', 'd', ' a ', 'e', ' ']) {
        pilha.empilhar(busca);
      }
      expect(pilha.doTopo, ['e', 'a', 'd', 'c']);
      pilha.limpar();
      expect(pilha.isNotEmpty, isFalse);
    },
  );

  test(
    'a árvore percorre da categoria para os tipos apresentados ao perfil',
    () {
      const arvore = ArvoreCadastro();
      expect(arvore.categorias, contains('Documentos'));
      expect(arvore.tiposPara('Documentos', equipe: true), [
        'PERDIDO',
        'ENCONTRADO',
      ]);
      expect(arvore.tiposPara('Vestuário', equipe: false), ['PERDIDO']);
      expect(arvore.tiposPara(null, equipe: true), isEmpty);
      expect(arvore.tiposPara('Desconhecida', equipe: true), isEmpty);
    },
  );
}
