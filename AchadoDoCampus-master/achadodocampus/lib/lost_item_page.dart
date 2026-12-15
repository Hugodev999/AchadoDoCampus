import 'package:flutter/material.dart';

import 'api_service.dart';
import 'campus_widgets.dart';
import 'found_item_page.dart';

class _ItemPerdidoRepository {
  final ApiService _api = ApiService();

  Future<ApiItem> buscar(String id) => _api.fetchItem(id);

  Future<List<ApiCorrespondencia>> sugerir(String id) =>
      _api.fetchCorrespondencias(id);

  Future<List<ApiComentario>> listar(String id) => _api.fetchComentarios(id);

  Future<ApiComentario> comentar(String id, String texto, String? respostaA) =>
      _api.criarComentario(id, texto, respostaA: respostaA);
}

class _ItemPerdidoViewModel extends ChangeNotifier {
  final String id;
  final _repository = _ItemPerdidoRepository();
  ApiItem? item;
  List<ApiComentario> comentarios = [];
  List<ApiCorrespondencia> correspondencias = [];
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
      await Future.wait([carregarComentarios(), _carregarCorrespondencias()]);
    }
  }

  Future<void> _carregarCorrespondencias() async {
    try {
      final sugestoes = await _repository.sugerir(id);
      if (_descartado) return;
      correspondencias = sugestoes;
      notifyListeners();
    } on ApiException {
      // O detalhe e os comentários continuam disponíveis.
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

  Future<bool> comentar(String texto, {String? respostaA}) async {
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
      final novo = await _repository.comentar(id, texto, respostaA);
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
  final _foco = FocusNode();
  final _scroll = ScrollController();
  final Set<String> _respostasAbertas = {};
  ApiComentario? _respondendo;
  late final _model = _ItemPerdidoViewModel(widget.itemId);

  @override
  void initState() {
    super.initState();
    _model.carregarItem();
  }

  @override
  void dispose() {
    _texto.dispose();
    _foco.dispose();
    _scroll.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_form.currentState!.validate()) return;
    final pai = _respondendo?.id;
    final enviado = await _model.comentar(_texto.text.trim(), respostaA: pai);
    if (enviado && mounted) {
      _texto.clear();
      if (pai == null) {
        _mostrarComentarios();
      } else {
        setState(() {
          _respostasAbertas.add(pai);
          _respondendo = null;
        });
      }
    }
  }

  void _mostrarComentarios() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final item = _model.item;
      final disponivel =
          item != null && !_model.carregandoItem && _model.erroItem == null;
      final podeComentar = disponivel && !_model.resolvido;
      final total = _model.comentarios.length;
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: campusHeader(
          context,
          'Detalhes',
          subtitle:
              podeComentar &&
                  !_model.carregandoComentarios &&
                  _model.erroComentarios == null
              ? total == 1
                    ? '1 comentário'
                    : '$total comentários'
              : null,
        ),
        body: _model.carregandoItem
            ? const Center(child: CircularProgressIndicator())
            : disponivel
            ? Column(
                children: [
                  Expanded(child: _detalhe(item)),
                  if (podeComentar) _compositor(),
                ],
              )
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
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
                ),
              ),
      );
    },
  );

  Widget _detalhe(ApiItem item) {
    final local = item.local;
    final data = item.criadoEm.toLocal();
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      children: [
        if (item.imagens.isNotEmpty) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: AspectRatio(
              aspectRatio: 1.65,
              child: Image.network(
                _api.imageUrl(item.imagens.first),
                headers: _api.imageHeaders,
                fit: BoxFit.cover,
                semanticLabel: 'Foto de ${item.titulo}',
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: campusSubtle,
                  child: Center(child: Text('Foto indisponível.')),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        Row(
          children: [
            _avatar(item.autorNome, cor: campusInfo, texto: campusBlue),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.autorNome,
                    style: const TextStyle(
                      color: campusInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    item.timeAgo,
                    style: const TextStyle(color: campusMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (_model.resolvido)
              const CampusBadge('Resolvido')
            else
              const CampusBadge(
                'Perdido',
                foreground: Color(0xFFB91C1C),
                background: Color(0xFFFFEEEE),
              ),
          ],
        ),
        const SizedBox(height: 13),
        Text(
          item.titulo,
          style: const TextStyle(
            color: campusInk,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (item.descricao.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            item.descricao,
            style: const TextStyle(color: campusMuted, height: 1.55),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 5,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (local.isNotEmpty)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: campusMuted,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      local,
                      style: const TextStyle(color: campusMuted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            Text(
              '${formatarDataAchado(data)} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(data), alwaysUse24HourFormat: true)}',
              style: const TextStyle(color: campusMuted, fontSize: 12),
            ),
          ],
        ),
        const Divider(height: 28, color: campusSubtle),
        if (!_model.resolvido) ...[
          for (final achado in _model.correspondencias)
            _correspondencia(achado),
          FilledButton(
            style: campusPrimaryStyle(),
            onPressed: _comentariosDisponiveis
                ? () {
                    setState(() => _respondendo = null);
                    _foco.requestFocus();
                    _mostrarComentarios();
                  }
                : null,
            child: const Text('Tenho informações'),
          ),
          const Divider(height: 28, color: campusSubtle),
        ],
        const Text(
          'Comentários e atualizações',
          style: TextStyle(color: campusInk, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        if (_model.resolvido)
          Text(
            _model.erroEnvio ??
                'Comentários indisponíveis para itens resolvidos.',
            style: const TextStyle(color: campusMuted),
          )
        else if (_model.carregandoComentarios)
          const LinearProgressIndicator()
        else if (_model.erroComentarios case final erro?) ...[
          Text(erro),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _model.carregarComentarios,
              child: const Text('Recarregar comentários'),
            ),
          ),
        ] else if (_model.comentarios.isEmpty)
          const Text(
            'Nenhum comentário ainda.',
            style: TextStyle(color: campusMuted),
          )
        else
          ..._conversas(),
      ],
    );
  }

  Widget _correspondencia(ApiCorrespondencia achado) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: campusInfo,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => FoundItemPage.open(context, achado.id),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Possível correspondência',
                style: const TextStyle(
                  color: campusBlue,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                achado.local.isEmpty
                    ? 'A Central registrou um achado da mesma categoria.'
                    : 'Achado da mesma categoria. Local aproximado: ${achado.local}.',
                style: const TextStyle(color: campusMuted, fontSize: 13),
              ),
              if (achado.mesmoLocal) ...[
                const SizedBox(height: 6),
                const CampusBadge(
                  'Mesmo local',
                  foreground: campusBlue,
                  background: Colors.white,
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  List<Widget> _conversas() {
    final comentarios = _model.comentarios;
    final idsPrincipais = {
      for (final comentario in comentarios)
        if (comentario.respostaA == null && comentario.id != null)
          comentario.id!,
    };
    final respostas = <String, List<ApiComentario>>{};
    for (final comentario in comentarios) {
      final pai = comentario.respostaA;
      if (pai != null && idsPrincipais.contains(pai)) {
        (respostas[pai] ??= []).add(comentario);
      }
    }
    return [
      for (final comentario in comentarios)
        if (!idsPrincipais.contains(comentario.respostaA)) ...[
          _comentario(comentario),
          if (comentario.id case final id? when idsPrincipais.contains(id))
            _acoesComentario(comentario, id, respostas[id] ?? const []),
        ],
    ];
  }

  Widget _acoesComentario(
    ApiComentario comentario,
    String id,
    List<ApiComentario> respostas,
  ) {
    final aberto = _respostasAbertas.contains(id);
    return Padding(
      padding: const EdgeInsets.only(left: 34, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            children: [
              if (respostas.isNotEmpty)
                TextButton.icon(
                  onPressed: () => setState(() {
                    if (aberto) {
                      _respostasAbertas.remove(id);
                    } else {
                      _respostasAbertas.add(id);
                    }
                  }),
                  icon: Icon(
                    aberto ? Icons.expand_less : Icons.expand_more,
                    size: 16,
                  ),
                  label: Text(
                    aberto
                        ? 'Ocultar respostas'
                        : respostas.length == 1
                        ? 'Ver 1 resposta'
                        : 'Ver ${respostas.length} respostas',
                  ),
                ),
              TextButton(
                onPressed: _comentariosDisponiveis
                    ? () {
                        setState(() => _respondendo = comentario);
                        _foco.requestFocus();
                      }
                    : null,
                child: const Text('Responder'),
              ),
            ],
          ),
          if (aberto)
            for (final resposta in respostas) _comentario(resposta),
        ],
      ),
    );
  }

  Widget _comentario(ApiComentario comentario) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _avatar(
          comentario.autorNome,
          cor: const Color(0xFFEFEAFF),
          texto: const Color(0xFF6439B2),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: campusSubtle,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 7,
                  children: [
                    Text(
                      comentario.autorNome,
                      style: const TextStyle(
                        color: campusInk,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    if (comentario.criadoEm case final data?)
                      Text(
                        _tempoComentario(data),
                        style: const TextStyle(
                          color: campusMuted,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  comentario.texto,
                  style: const TextStyle(color: campusMuted, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  String _tempoComentario(DateTime data) {
    final idade = DateTime.now().difference(data);
    if (idade.inMinutes < 1) return 'agora';
    if (idade.inMinutes < 60) return 'há ${idade.inMinutes} min';
    if (idade.inHours < 24) return 'há ${idade.inHours}h';
    return MaterialLocalizations.of(context).formatCompactDate(data.toLocal());
  }

  bool get _comentariosDisponiveis =>
      !_model.enviando &&
      !_model.carregandoComentarios &&
      _model.erroComentarios == null;

  Widget _compositor() => campusFooter(
    Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_respondendo case final comentario?)
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Respondendo a ${comentario.autorNome}',
                    style: const TextStyle(
                      color: campusMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Cancelar resposta',
                  onPressed: _model.enviando
                      ? null
                      : () => setState(() => _respondendo = null),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          if (_model.erroEnvio case final erro?)
            Text(
              erro,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: _avatar(
                  _api.userName,
                  cor: campusBlue,
                  texto: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _texto,
                  focusNode: _foco,
                  readOnly: !_comentariosDisponiveis,
                  minLines: 1,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: _respondendo == null
                        ? 'Adicionar comentário…'
                        : 'Adicionar resposta…',
                    filled: true,
                    fillColor: campusSubtle,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: IconButton(
                      tooltip: 'Enviar comentário',
                      onPressed: _comentariosDisponiveis ? _enviar : null,
                      icon: _model.enviando
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_outlined, color: campusBlue),
                    ),
                  ),
                  validator: (texto) => (texto?.trim().isEmpty ?? true)
                      ? 'Escreva um comentário.'
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _avatar(String nome, {required Color cor, required Color texto}) =>
      CircleAvatar(
        radius: 16,
        backgroundColor: cor,
        foregroundColor: texto,
        child: Text(
          campusInitials(nome),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
        ),
      );
}
