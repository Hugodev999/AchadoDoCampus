import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'api_service.dart';
import 'found_item_page.dart';
import 'reivindicacoes_repository.dart';

class ReivindicacoesPage extends StatelessWidget {
  final bool equipe;

  const ReivindicacoesPage({super.key, this.equipe = false});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(equipe ? 'Fila de reivindicações' : 'Minhas reivindicações'),
    ),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [ReivindicacoesSection(equipe: equipe)],
    ),
  );
}

class _ReivindicacoesViewModel extends ChangeNotifier {
  final ReivindicacoesRepository _repository = ReivindicacoesRepository();
  final bool equipe;
  List<ApiReivindicacao> pedidos = [];
  final Set<String> atualizando = {};
  bool carregando = true;
  String? erro;
  bool _descartado = false;

  _ReivindicacoesViewModel({required this.equipe});

  Future<void> carregar() async {
    carregando = true;
    erro = null;
    notifyListeners();
    try {
      final novos = await _repository.listar(equipe: equipe);
      if (!_descartado) pedidos = novos;
    } on ApiException catch (e) {
      if (!_descartado) erro = e.message;
    } finally {
      if (!_descartado) {
        carregando = false;
        notifyListeners();
      }
    }
  }

  Future<ApiReivindicacao?> atualizar(
    String id,
    AcaoReivindicacao acao, {
    String? justificativa,
  }) async {
    if (!atualizando.add(id)) return null;
    notifyListeners();
    try {
      final atualizado = await _repository.atualizar(
        id,
        acao,
        justificativa: justificativa,
      );
      if (!_descartado) {
        pedidos = pedidos
            .map((pedido) => pedido.id == id ? atualizado : pedido)
            .toList();
      }
      return atualizado;
    } finally {
      if (!_descartado) {
        atualizando.remove(id);
        notifyListeners();
      }
    }
  }

  Future<Uint8List?> foto(String id) => _repository.foto(id);

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}

class ReivindicacoesSection extends StatefulWidget {
  final bool equipe;

  const ReivindicacoesSection({super.key, this.equipe = false});

  @override
  State<ReivindicacoesSection> createState() => _ReivindicacoesSectionState();
}

class _ReivindicacoesSectionState extends State<ReivindicacoesSection> {
  late final _model = _ReivindicacoesViewModel(equipe: widget.equipe);

  @override
  void initState() {
    super.initState();
    _model.carregar();
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Future<void> _executar(
    ApiReivindicacao pedido,
    AcaoReivindicacao acao, {
    String? justificativa,
  }) async {
    try {
      final atualizado = await _model.atualizar(
        pedido.id,
        acao,
        justificativa: justificativa,
      );
      if (mounted &&
          acao == AcaoReivindicacao.entregar &&
          atualizado?.status == 'CONCLUIDA') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Entrega registrada.')),
        );
      }
    } on ApiException catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(erro.message)));
      if (erro.statusCode == 409) await _model.carregar();
    }
  }

  Future<void> _recusar(ApiReivindicacao pedido) async {
    final justificativa = await showDialog<String>(
      context: context,
      builder: (_) => const _JustificativaDialog(),
    );
    if (justificativa != null && mounted) {
      await _executar(
        pedido,
        AcaoReivindicacao.recusar,
        justificativa: justificativa,
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final pedidos = widget.equipe
          ? _model.pedidos.where(
              (p) =>
                  p.status == 'EM_ANALISE' ||
                  p.status == 'PROPRIEDADE_CONFIRMADA',
            )
          : _model.pedidos;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.equipe ? 'Análise e entrega' : 'Minhas reivindicações',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Atualizar reivindicações',
                onPressed: _model.carregando || _model.atualizando.isNotEmpty
                    ? null
                    : _model.carregar,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          if (_model.carregando)
            const Center(child: CircularProgressIndicator())
          else if (_model.erro case final erro?)
            Text(erro)
          else if (pedidos.isEmpty)
            Text(
              widget.equipe
                  ? 'Nenhuma reivindicação aguardando ação.'
                  : 'Você ainda não enviou reivindicações.',
            )
          else
            for (final pedido in pedidos) _cartao(pedido),
        ],
      );
    },
  );

  Widget _cartao(ApiReivindicacao pedido) {
    final atualizando = _model.atualizando.contains(pedido.id);
    final status = switch (pedido.status) {
      'EM_ANALISE' => 'Em análise',
      'APROVADA' => 'Aprovada',
      'RECUSADA' => 'Recusada',
      'PROPRIEDADE_CONFIRMADA' => 'Propriedade confirmada',
      'CONCLUIDA' => 'Concluída',
      'CANCELADA' => 'Cancelada',
      _ => pedido.status,
    };
    return Card(
      key: ValueKey(pedido.id),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(status, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            Text(pedido.descricao),
            Text('${pedido.local} · ${formatarDataAchado(pedido.data)}'),
            if (pedido.justificativaRecusa case final motivo?) ...[
              const SizedBox(height: 8),
              Text('Justificativa: $motivo'),
            ],
            TextButton(
              onPressed: () => FoundItemPage.open(context, pedido.itemId),
              child: const Text('Ver achado'),
            ),
            if (widget.equipe && pedido.status == 'EM_ANALISE')
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: atualizando
                        ? null
                        : () => _executar(pedido, AcaoReivindicacao.aprovar),
                    child: const Text('Aprovar'),
                  ),
                  OutlinedButton(
                    onPressed: atualizando ? null : () => _recusar(pedido),
                    child: const Text('Recusar'),
                  ),
                ],
              ),
            if (widget.equipe && pedido.status == 'PROPRIEDADE_CONFIRMADA')
              FilledButton(
                onPressed: atualizando
                    ? null
                    : () => _executar(pedido, AcaoReivindicacao.entregar),
                child: const Text('Registrar entrega'),
              ),
            if (!widget.equipe && pedido.status == 'APROVADA') ...[
              _FotoReivindicacao(
                key: ValueKey(pedido.id),
                carregar: () => _model.foto(pedido.id),
              ),
              const SizedBox(height: 8),
              Text(
                'Este item é seu?',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: atualizando
                        ? null
                        : () => _executar(pedido, AcaoReivindicacao.confirmar),
                    child: const Text('Sim, é meu item'),
                  ),
                  OutlinedButton(
                    onPressed: atualizando
                        ? null
                        : () => _executar(pedido, AcaoReivindicacao.negar),
                    child: const Text('Não é meu item'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FotoReivindicacao extends StatefulWidget {
  final Future<Uint8List?> Function() carregar;

  const _FotoReivindicacao({super.key, required this.carregar});

  @override
  State<_FotoReivindicacao> createState() => _FotoReivindicacaoState();
}

class _FotoReivindicacaoState extends State<_FotoReivindicacao> {
  late Future<Uint8List?> _foto = widget.carregar();

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _foto,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const LinearProgressIndicator();
      }
      if (snapshot.hasError) {
        return TextButton(
          onPressed: () => setState(() => _foto = widget.carregar()),
          child: const Text('Tentar carregar a foto novamente'),
        );
      }
      final foto = snapshot.data;
      if (foto == null) {
        return const Text('Este achado não tem foto cadastrada.');
      }
      return Image.memory(
        foto,
        height: 200,
        width: double.infinity,
        fit: BoxFit.contain,
        semanticLabel: 'Foto do achado',
        errorBuilder: (_, _, _) =>
            const Text('Não foi possível exibir a foto do achado.'),
      );
    },
  );
}

class _JustificativaDialog extends StatefulWidget {
  const _JustificativaDialog();

  @override
  State<_JustificativaDialog> createState() => _JustificativaDialogState();
}

class _JustificativaDialogState extends State<_JustificativaDialog> {
  final _form = GlobalKey<FormState>();
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Recusar reivindicação'),
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _motivo,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Justificativa'),
        maxLines: 3,
        validator: (valor) =>
            valor!.trim().isEmpty ? 'Informe o motivo da recusa.' : null,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, _motivo.text.trim());
          }
        },
        child: const Text('Recusar'),
      ),
    ],
  );
}
