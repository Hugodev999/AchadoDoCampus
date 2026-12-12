// Usada pelo feed para renderizar os itens na ordem retornada pela API.
class ListaFeed<T> {
  final List<T> _itens;

  ListaFeed([Iterable<T> itens = const []]) : _itens = List.unmodifiable(itens);

  bool get isEmpty => _itens.isEmpty;
  int get length => _itens.length;
  T operator [](int indice) => _itens[indice];
}
