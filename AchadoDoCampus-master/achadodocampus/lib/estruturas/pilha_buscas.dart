// Usada no histórico de buscas recentes, com a consulta mais nova no topo.
class PilhaBuscas {
  static const _limite = 4;
  final List<String> _buscas = [];

  bool get isNotEmpty => _buscas.isNotEmpty;
  Iterable<String> get doTopo => _buscas.reversed;

  void empilhar(String busca) {
    final termo = busca.trim();
    if (termo.isEmpty) return;
    _buscas.remove(termo);
    _buscas.add(termo);
    if (_buscas.length > _limite) _buscas.removeAt(0);
  }

  String? desempilhar() => _buscas.isEmpty ? null : _buscas.removeLast();

  void limpar() => _buscas.clear();
}
