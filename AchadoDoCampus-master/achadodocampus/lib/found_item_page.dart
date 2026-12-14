import 'package:flutter/material.dart';

import 'api_service.dart';
import 'reivindicacoes_repository.dart';

String formatarDataAchado(DateTime data) {
  String dois(int valor) => valor.toString().padLeft(2, '0');
  return '${dois(data.day)}/${dois(data.month)}/${data.year}';
}

class FoundItemPage extends StatefulWidget {
  final String itemId;

  const FoundItemPage({super.key, required this.itemId});

  static Future<void> open(BuildContext context, String id) => Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => FoundItemPage(itemId: id)));

  @override
  State<FoundItemPage> createState() => _FoundItemPageState();
}

class _FoundItemPageState extends State<FoundItemPage> {
  final _api = ApiService();
  late Future<ApiItem> _item = _api.fetchItem(widget.itemId);

  Future<void> _reivindicar() async {
    final enviado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ReivindicacaoSheet(itemId: widget.itemId),
    );
    if (enviado == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reivindicação enviada para análise.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detalhe do achado')),
    body: FutureBuilder<ApiItem>(
      future: _item,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final item = snapshot.data;
        if (item == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(snapshot.error?.toString() ?? 'Achado indisponível.'),
                TextButton(
                  onPressed: () =>
                      setState(() => _item = _api.fetchItem(widget.itemId)),
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (item.protocolo case final protocolo?)
              Text(protocolo, style: Theme.of(context).textTheme.labelLarge),
            Text(item.titulo, style: Theme.of(context).textTheme.headlineSmall),
            if (item.descricao.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(item.descricao),
            ],
            const SizedBox(height: 16),
            _informacao(Icons.category_outlined, 'Categoria', item.categoria),
            _informacao(Icons.place_outlined, 'Local', item.local),
            _informacao(
              Icons.event_outlined,
              'Data',
              formatarDataAchado(item.criadoEm.toLocal()),
            ),
            _informacao(Icons.person_outline, 'Responsável', item.autorNome),
            if (!_api.isEquipe) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _reivindicar,
                child: const Text('Reivindicar item'),
              ),
            ],
          ],
        );
      },
    ),
  );

  Widget _informacao(IconData icone, String label, String valor) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icone),
    title: Text(label),
    subtitle: Text(valor),
  );
}

class _ReivindicacaoSheet extends StatefulWidget {
  final String itemId;

  const _ReivindicacaoSheet({required this.itemId});

  @override
  State<_ReivindicacaoSheet> createState() => _ReivindicacaoSheetState();
}

class _ReivindicacaoSheetState extends State<_ReivindicacaoSheet> {
  final _repository = ReivindicacoesRepository();
  final _form = GlobalKey<FormState>();
  final _descricao = TextEditingController();
  final _local = TextEditingController();
  DateTime? _data;
  bool _declaracao = false;
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _descricao.dispose();
    _local.dispose();
    super.dispose();
  }

  Future<void> _escolherData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _data ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
      helpText: 'Selecione a data aproximada',
      cancelText: 'Cancelar',
      confirmText: 'Selecionar',
      fieldLabelText: 'Data aproximada',
    );
    if (data != null && mounted) setState(() => _data = data);
  }

  Future<void> _enviar() async {
    final data = _data;
    if (!_form.currentState!.validate()) return;
    if (data == null || !_declaracao) {
      setState(
        () => _erro = data == null
            ? 'Informe a data aproximada.'
            : 'Aceite a declaração de veracidade.',
      );
      return;
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await _repository.criar(
        itemId: widget.itemId,
        descricao: _descricao.text.trim(),
        local: _local.text.trim(),
        data: data,
        declaracao: _declaracao,
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (erro) {
      if (mounted) {
        setState(() {
          _enviando = false;
          _erro = erro.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        24,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Reivindicar item',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descricao,
              enabled: !_enviando,
              maxLength: 280,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Descreva o seu item',
                border: OutlineInputBorder(),
              ),
              validator: (valor) {
                final descricao = valor?.trim() ?? '';
                if (descricao.isEmpty) return 'Informe uma descrição.';
                if (descricao.length > 280) return 'Use até 280 caracteres.';
                return null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _local,
              enabled: !_enviando,
              decoration: const InputDecoration(
                labelText: 'Onde você perdeu o item?',
                border: OutlineInputBorder(),
              ),
              validator: (valor) =>
                  (valor?.trim().isEmpty ?? true) ? 'Informe o local.' : null,
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _enviando ? null : _escolherData,
              icon: const Icon(Icons.event_outlined),
              label: Text(
                _data == null
                    ? 'Selecionar data aproximada'
                    : 'Data aproximada: ${formatarDataAchado(_data!)}',
              ),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _declaracao,
              onChanged: _enviando
                  ? null
                  : (valor) => setState(() => _declaracao = valor ?? false),
              title: const Text('Declaro que as informações são verdadeiras.'),
            ),
            if (_erro != null)
              Text(
                _erro!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              onPressed: _enviando ? null : _enviar,
              child: Text(_enviando ? 'Enviando...' : 'Enviar reivindicação'),
            ),
          ],
        ),
      ),
    ),
  );
}
