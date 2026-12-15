import 'package:flutter/foundation.dart';

import 'api_service.dart';

class ItensPerfilRepository {
  final ApiService _api = ApiService();

  Future<List<ApiItemMeu>> meus() => _api.fetchMeusItens();

  Future<List<ApiItem>> salvos() => _api.fetchItensSalvos();

  Future<void> alterarSalvo(ApiItem item, {required bool salvar}) =>
      _api.alterarItemSalvo(item.id, salvar: salvar);

  Future<void> resolver(ApiItem item) => _api.resolverPerdido(item.id);
}

class ItensPerfilViewModel extends ChangeNotifier {
  final _repository = ItensPerfilRepository();
  Future<List<ApiItemMeu>>? meus;
  List<ApiItem> salvos = [];
  String? erroSalvos;
  bool carregandoSalvos = false;
  final Set<String> alterandoSalvos = {};
  bool _descartado = false;

  void carregarMeus() {
    meus = _repository.meus();
    notifyListeners();
  }

  Future<void> resolver(ApiItem item) async {
    await _repository.resolver(item);
    if (!_descartado) carregarMeus();
  }

  Future<void> carregarSalvos() async {
    if (carregandoSalvos || alterandoSalvos.isNotEmpty) return;
    carregandoSalvos = true;
    erroSalvos = null;
    notifyListeners();
    try {
      final itens = await _repository.salvos();
      if (!_descartado) salvos = itens;
    } on ApiException catch (erro) {
      if (!_descartado) erroSalvos = erro.message;
    } finally {
      if (!_descartado) {
        carregandoSalvos = false;
        notifyListeners();
      }
    }
  }

  bool estaSalvo(String id) => salvos.any((item) => item.id == id);

  Future<void> alternarSalvo(ApiItem item) async {
    if (carregandoSalvos || !alterandoSalvos.add(item.id)) return;
    final salvar = !estaSalvo(item.id);
    notifyListeners();
    try {
      await _repository.alterarSalvo(item, salvar: salvar);
      if (_descartado) return;
      salvos = salvar
          ? [item, ...salvos]
          : salvos.where((salvo) => salvo.id != item.id).toList();
    } finally {
      if (!_descartado) {
        alterandoSalvos.remove(item.id);
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}
