// Usada no formulário de publicação para percorrer categoria → tipo.
class ArvoreCadastro {
  static const _tipos = ['PERDIDO', 'ENCONTRADO'];
  static const _ramos = {
    'Eletrônicos': _tipos,
    'Documentos': _tipos,
    'Vestuário': _tipos,
    'Outros': _tipos,
  };

  const ArvoreCadastro();

  Iterable<String> get categorias => _ramos.keys;

  List<String> tiposPara(String? categoria, {required bool equipe}) {
    final tipos = _ramos[categoria];
    if (tipos == null) return const [];
    return equipe ? tipos : tipos.where((tipo) => tipo == 'PERDIDO').toList();
  }
}
