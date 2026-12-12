import 'package:flutter/material.dart';

import 'api_service.dart';

class _ItemPerdidoRepository {
  final ApiService _api = ApiService();

  Future<ApiItem> buscar(String id) => _api.fetchItem(id);

  Future<List<ApiComentario>> listar(String id) => _api.fetchComentarios(id);

  Future<ApiComentario> comentar(String id, String texto) =>
      _api.criarComentario(id, texto);
}

class _ItemPerdidoViewModel extends ChangeNotifier {
  final String id;
  final _repository = _ItemPerdidoRepository();
  ApiItem? item;
  List<ApiComentario> comentarios = [];
  String? erroItem;
  String? erroComentarios;
  String? erroEnvio;
  bool carregandoItem = true;
  bool carregandoComentarios = false;
  bool enviando = false;
  bool resolvido = false;
  bool _descartado = false;

  _ItemPerdidoViewModel(this.id);

  Future<void> carregarItem() async {
    carregandoItem = true;
    erroItem = null;
    notifyListeners();
    try {
      final detalhe = await _repository.buscar(id);
      if (_descartado) return;
      if (!detalhe.isLost) throw ApiException('Item perdido não encontrado.');
      item = detalhe;
      resolvido = detalhe.status == 'RESOLVIDO';
    } on ApiException catch (erro) {
      if (!_descartado) erroItem = erro.message;
    } finally {
      if (!_descartado) {
        carregandoItem = false;
        notifyListeners();
      }
    }
    if (!_descartado && erroItem == null && !resolvido) {
      await carregarComentarios();
    }
  }

  Future<void> carregarComentarios() async {
    carregandoComentarios = true;
    erroComentarios = null;
    notifyListeners();
    try {
      final novos = await _repository.listar(id);
      if (!_descartado) comentarios = novos;
    } on ApiException catch (erro) {
      if (!_descartado) {
        erroComentarios = erro.message;
        resolvido = erro.statusCode == 409;
      }
    } finally {
      if (!_descartado) {
        carregandoComentarios = false;
        notifyListeners();
      }
    }
  }

  Future<bool> comentar(String texto) async {
    if (enviando ||
        carregandoComentarios ||
        erroComentarios != null ||
        resolvido) {
      return false;
    }
    enviando = true;
    erroEnvio = null;
    notifyListeners();
    try {
      final novo = await _repository.comentar(id, texto);
      if (_descartado) return false;
      comentarios = [...comentarios, novo];
      return true;
    } on ApiException catch (erro) {
      if (!_descartado) {
        erroEnvio = erro.message;
        resolvido = erro.statusCode == 409;
      }
      return false;
    } finally {
      if (!_descartado) {
        enviando = false;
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

class LostItemPage extends StatefulWidget {
  final String itemId;

  const LostItemPage({super.key, required this.itemId});

  static Future<void> open(BuildContext context, String id) => Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => LostItemPage(itemId: id)));

  @override
  State<LostItemPage> createState() => _LostItemPageState();
}

class _LostItemPageState extends State<LostItemPage> {
  final _api = ApiService();
  final _texto = TextEditingController();
  final _form = GlobalKey<FormState>();
  late final _model = _ItemPerdidoViewModel(widget.itemId);

  @override
  void initState() {
    super.initState();
    _model.carregarItem();
  }

  @override
  void dispose() {
    _texto.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_form.currentState!.validate()) return;
    final enviado = await _model.comentar(_texto.text.trim());
    if (enviado && mounted) _texto.clear();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detalhe do item perdido')),
    body: ListenableBuilder(
      listenable: _model,
      builder: (context, _) {
        if (_model.carregandoItem) {
          return const Center(child: CircularProgressIndicator());
        }
        final item = _model.item;
        if (item == null || _model.erroItem != null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_model.erroItem ?? 'Item perdido indisponível.'),
                TextButton(
                  onPressed: _model.carregarItem,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (item.imagens.isNotEmpty)
              Image.network(
                _api.imageUrl(item.imagens.first),
                headers: _api.imageHeaders,
                height: 200,
                fit: BoxFit.contain,
                semanticLabel: 'Foto de ${item.titulo}',
                errorBuilder: (_, _, _) => const Text('Foto indisponível.'),
              ),
            Text(item.titulo, style: Theme.of(context).textTheme.headlineSmall),
            if (item.descricao.isNotEmpty) Text(item.descricao),
            const SizedBox(height: 10),
            Text('Publicado por ${item.autorNome}'),
            Text('Local: ${item.local}'),
            Text(
              'Status: ${_model.resolvido
                  ? 'Resolvido'
                  : item.status == 'ABERTO'
                  ? 'Aberto'
                  : item.status}',
            ),
            const Divider(height: 28),
            Text('Comentários', style: Theme.of(context).textTheme.titleLarge),
            if (_model.resolvido)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text('Comentários indisponíveis para itens resolvidos.'),
              )
            else
              ..._secaoComentarios(),
          ],
        );
      },
    ),
  );

  List<Widget> _secaoComentarios() => [
    const SizedBox(height: 10),
    if (_model.carregandoComentarios)
      const LinearProgressIndicator()
    else if (_model.erroComentarios case final erro?) ...[
      Text(erro),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _model.enviando ? null : _model.carregarComentarios,
          child: const Text('Recarregar comentários'),
        ),
      ),
    ] else if (_model.comentarios.isEmpty)
      const Text('Nenhum comentário ainda.')
    else
      for (final comentario in _model.comentarios)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(comentario.autorNome),
          subtitle: Text(comentario.texto),
          trailing: comentario.criadoEm == null
              ? null
              : Text(
                  MaterialLocalizations.of(context)
                      .formatCompactDate(comentario.criadoEm!.toLocal()),
                ),
        ),
    const SizedBox(height: 12),
    Form(
      key: _form,
      child: TextFormField(
        controller: _texto,
        enabled: !_model.enviando,
        maxLines: 3,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Escreva um comentário',
          border: OutlineInputBorder(),
        ),
        validator: (texto) =>
            (texto?.trim().isEmpty ?? true) ? 'Escreva um comentário.' : null,
      ),
    ),
    if (_model.erroEnvio case final erro?)
      Text(erro, style: TextStyle(color: Theme.of(context).colorScheme.error)),
    const SizedBox(height: 8),
    FilledButton(
      onPressed:
          _model.enviando ||
              _model.carregandoComentarios ||
              _model.erroComentarios != null
          ? null
          : _enviar,
      child: Text(_model.enviando ? 'Enviando...' : 'Comentar'),
    ),
  ];
}
