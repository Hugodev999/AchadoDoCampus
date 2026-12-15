import 'package:flutter/material.dart';

import 'api_service.dart';
import 'campus_widgets.dart';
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

  Future<void> _reivindicar(ApiItem item) async {
    final enviado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _ReivindicacaoPage(item: item)),
    );
    if (enviado == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reivindicação enviada para análise.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ApiItem>(
    future: _item,
    builder: (context, snapshot) {
      final carregando = snapshot.connectionState != ConnectionState.done;
      final item = snapshot.data;
      final disponivel =
          item?.status == 'DISPONIVEL' || item?.status == 'ABERTO';
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: campusHeader(
          context,
          'Item encontrado',
          subtitle: 'Sob custódia da UnDF',
        ),
        body: carregando
            ? const Center(child: CircularProgressIndicator())
            : item == null || item.isLost
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        snapshot.error?.toString() ?? 'Achado indisponível.',
                      ),
                      TextButton(
                        onPressed: () => setState(
                          () => _item = _api.fetchItem(widget.itemId),
                        ),
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
              )
            : _detalhe(item),
        bottomNavigationBar:
            !carregando &&
                item != null &&
                !item.isLost &&
                !_api.isEquipe &&
                disponivel
            ? campusFooter(
                FilledButton(
                  style: campusPrimaryStyle(),
                  onPressed: () => _reivindicar(item),
                  child: const Text('Reivindicar item'),
                ),
              )
            : null,
      );
    },
  );

  Widget _detalhe(ApiItem item) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
    children: [
      const FoundImageNotice(),
      const SizedBox(height: 18),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          CampusBadge(switch (item.status) {
            'RESERVADO' => 'Reservado',
            'RESOLVIDO' => 'Resolvido',
            _ => 'Encontrado',
          }),
          if (item.protocolo case final protocolo?)
            CampusBadge(
              'Protocolo #$protocolo',
              foreground: campusMuted,
              background: campusSubtle,
            ),
        ],
      ),
      const SizedBox(height: 12),
      Text(
        item.titulo,
        style: const TextStyle(
          color: campusInk,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      if (item.descricao.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(
          item.descricao,
          style: const TextStyle(color: campusMuted, height: 1.55),
        ),
      ],
      const SizedBox(height: 18),
      _informacao('Categoria', item.categoria),
      _informacao('Local aproximado', item.local),
      _informacao(
        'Data aproximada',
        formatarDataAchado(item.criadoEm.toLocal()),
      ),
      _informacao('Responsável', item.autorNome),
      const Divider(height: 30, color: campusSubtle),
      const Text(
        'Como funciona a reivindicação?',
        style: TextStyle(color: campusInk, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      const Text(
        'Você deverá informar características que não aparecem nesta página. A equipe da universidade analisará os dados antes de liberar o item.',
        style: TextStyle(color: campusMuted, height: 1.55),
      ),
    ],
  );

  Widget _informacao(String label, String valor) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: campusSubtle,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: campusMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          valor.isEmpty ? 'Não informado' : valor,
          style: const TextStyle(color: campusInk, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}

class _ReivindicacaoPage extends StatefulWidget {
  final ApiItem item;

  const _ReivindicacaoPage({required this.item});

  @override
  State<_ReivindicacaoPage> createState() => _ReivindicacaoPageState();
}

class _ReivindicacaoPageState extends State<_ReivindicacaoPage> {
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
        itemId: widget.item.id,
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: campusHeader(
      context,
      'Reivindicar item',
      subtitle: widget.item.titulo,
    ),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Descreva características que ajudem a Central de Achados a identificar o seu item.',
            style: TextStyle(color: campusMuted, height: 1.5),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _descricao,
            enabled: !_enviando,
            maxLength: 280,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: _campo('Descreva o seu item').copyWith(
              hintText: 'Ex.: marca, cor ou sinais particulares',
              alignLabelWithHint: true,
            ),
            validator: (valor) {
              final descricao = valor?.trim() ?? '';
              if (descricao.isEmpty) return 'Informe uma descrição.';
              if (descricao.length > 280) return 'Use até 280 caracteres.';
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _local,
            enabled: !_enviando,
            textCapitalization: TextCapitalization.sentences,
            decoration: _campo('Onde você perdeu o item?'),
            validator: (valor) =>
                (valor?.trim().isEmpty ?? true) ? 'Informe o local.' : null,
          ),
          const SizedBox(height: 12),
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
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: campusBlue,
            value: _declaracao,
            onChanged: _enviando
                ? null
                : (valor) => setState(() => _declaracao = valor ?? false),
            title: const Text('Declaro que as informações são verdadeiras.'),
          ),
        ],
      ),
    ),
    bottomNavigationBar: campusFooter(
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_erro case final erro?)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                erro,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          FilledButton(
            style: campusPrimaryStyle(),
            onPressed: _enviando ? null : _enviar,
            child: Text(_enviando ? 'Enviando...' : 'Enviar reivindicação'),
          ),
        ],
      ),
    ),
  );

  InputDecoration _campo(String label) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: campusSubtle,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
  );
}
