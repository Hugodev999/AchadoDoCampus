import 'dart:typed_data';

import 'api_service.dart';

enum AcaoReivindicacao {
  aprovar('aprovar'),
  recusar('recusar'),
  confirmar('confirmar-propriedade'),
  negar('negar-propriedade'),
  entregar('entrega');

  final String rota;
  const AcaoReivindicacao(this.rota);
}

class ReivindicacoesRepository {
  final ApiService _api = ApiService();

  Future<void> criar({
    required String itemId,
    required String descricao,
    required String local,
    required DateTime data,
    required bool declaracao,
  }) => _api.criarReivindicacao(
    itemId: itemId,
    descricao: descricao,
    local: local,
    data: data,
    declaracao: declaracao,
  );

  Future<List<ApiReivindicacao>> listar({required bool equipe}) =>
      _api.fetchReivindicacoes(equipe: equipe);

  Future<ApiReivindicacao> atualizar(
    String id,
    AcaoReivindicacao acao, {
    String? justificativa,
  }) => _api.alterarReivindicacao(id, acao.rota, justificativa: justificativa);

  Future<Uint8List?> foto(String id) => _api.fetchFotoReivindicacao(id);
}
