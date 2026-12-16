import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'api_service.dart';
import 'campus_widgets.dart';
import 'found_item_page.dart';
import 'itens_perfil_repository.dart';
import 'lost_item_page.dart';
import 'reivindicacoes_page.dart';

const Color _profileBlue = campusBlue;
const Color _profileInk = Color(0xFF15233B);
const Color _profileMuted = Color(0xFF8192AE);
const Color _profileBackground = Color(0xFFF5F8FC);

class ProfilePage extends StatefulWidget {
  final VoidCallback onLogout;
  final bool abrirReivindicacoes;
  final ItensPerfilViewModel itens;
  final VoidCallback onDashboard;
  final Widget navegacao;

  const ProfilePage({
    super.key,
    required this.onLogout,
    required this.itens,
    required this.onDashboard,
    required this.navegacao,
    this.abrirReivindicacoes = false,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ApiService _api = ApiService();
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  ApiUser? _user;
  Uint8List? _selectedPhotoBytes;
  bool _loading = true;
  bool _editando = false;
  bool _mostrarSalvos = false;
  bool _savingProfile = false;
  bool _savingPassword = false;
  bool _uploadingPhoto = false;
  bool _deletingAccount = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await _api.fetchMyProfile();
      if (!mounted) return;
      setState(() {
        _user = user;
        _nameController.text = user.nome;
        _emailController.text = user.email;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? const Color(0xFFDC2626)
            : const Color(0xFF15803D),
      ),
    );
  }

  Future<String?> _askCurrentPassword({
    required String title,
    required String description,
    String confirmLabel = 'Continuar',
    bool destructive = false,
  }) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: const TextStyle(
            color: _profileInk,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                description,
                style: const TextStyle(color: _profileMuted, height: 1.4),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller,
                autofocus: true,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Senha atual',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Informe sua senha atual.'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: destructive
                  ? const Color(0xFFDC2626)
                  : _profileBlue,
            ),
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogContext, controller.text);
              }
            },
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _saveProfile() async {
    FocusScope.of(context).unfocus();
    final nome = _nameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    if (nome.isEmpty || email.isEmpty) {
      _showMessage('Preencha seu nome e e-mail.', isError: true);
      return;
    }
    if (nome == _user?.nome && email == _user?.email) {
      _showMessage('Nenhuma alteração para salvar.');
      return;
    }

    final senhaAtual = await _askCurrentPassword(
      title: 'Confirmar alterações',
      description:
          'Por segurança, informe sua senha atual para atualizar seus dados.',
      confirmLabel: 'Salvar dados',
    );
    if (senhaAtual == null || !mounted) return;

    setState(() => _savingProfile = true);
    try {
      final updated = await _api.updateMyProfile(
        nome: nome,
        email: email,
        senhaAtual: senhaAtual,
      );
      if (!mounted) return;
      setState(() {
        _user = updated;
        _nameController.text = updated.nome;
        _emailController.text = updated.email;
      });
      _showMessage('Seus dados foram atualizados.');
    } on ApiException catch (e) {
      if (mounted) _showMessage(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _changePassword() async {
    FocusScope.of(context).unfocus();
    final atual = _currentPasswordController.text;
    final nova = _newPasswordController.text;
    final confirmacao = _confirmPasswordController.text;
    if (atual.isEmpty || nova.isEmpty || confirmacao.isEmpty) {
      _showMessage('Preencha todos os campos de senha.', isError: true);
      return;
    }
    if (nova.length < 6) {
      _showMessage(
        'A nova senha precisa ter pelo menos 6 caracteres.',
        isError: true,
      );
      return;
    }
    if (nova != confirmacao) {
      _showMessage(
        'A confirmação não corresponde à nova senha.',
        isError: true,
      );
      return;
    }

    setState(() => _savingPassword = true);
    try {
      await _api.changePassword(senhaAtual: atual, novaSenha: nova);
      if (!mounted) return;
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      _showMessage('Senha alterada com sucesso.');
    } on ApiException catch (e) {
      if (mounted) _showMessage(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _savingPassword = false);
    }
  }

  Future<void> _choosePhoto() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedPhotoBytes = bytes;
        _uploadingPhoto = true;
      });
      final updated = await _api.uploadProfilePhoto(picked);
      if (!mounted) return;
      setState(() {
        _user = updated;
        _selectedPhotoBytes = null;
        _uploadingPhoto = false;
      });
      _showMessage('Foto de perfil atualizada.');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _uploadingPhoto = false;
        _selectedPhotoBytes = null;
      });
      _showMessage(e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _uploadingPhoto = false;
        _selectedPhotoBytes = null;
      });
      _showMessage(
        'Não foi possível selecionar ou enviar essa imagem.',
        isError: true,
      );
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Excluir conta?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Essa ação é permanente. Seus dados de perfil, itens publicados, fotos desses itens e notificações relacionadas serão removidos.',
          style: TextStyle(height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final senhaAtual = await _askCurrentPassword(
      title: 'Confirmar exclusão',
      description: 'Digite sua senha para excluir permanentemente sua conta.',
      confirmLabel: 'Excluir conta',
      destructive: true,
    );
    if (senhaAtual == null || !mounted) return;

    setState(() => _deletingAccount = true);
    try {
      await _api.deleteMyAccount(senhaAtual);
      if (!mounted) return;
      widget.onLogout();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _deletingAccount = false);
        _showMessage(e.message, isError: true);
      }
    }
  }

  ImageProvider? _profileImage() {
    if (_selectedPhotoBytes != null) return MemoryImage(_selectedPhotoBytes!);
    final path = _user?.fotoPerfil;
    if (path == null || path.isEmpty) return null;
    return NetworkImage(_api.imageUrl(path), headers: _api.imageHeaders);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_editando,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _editando) setState(() => _editando = false);
      },
      child: Scaffold(
        backgroundColor: _editando ? _profileBackground : Colors.white,
        appBar: _editando || _user == null
            ? campusHeader(
                context,
                _editando ? 'Editar perfil' : 'Meu perfil',
                onBack: _editando
                    ? () => setState(() => _editando = false)
                    : null,
              )
            : null,
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: _profileBlue),
              )
            : _error != null
            ? _buildError()
            : _editando
            ? _buildEdicao()
            : _buildVisaoGeral(),
        bottomNavigationBar: _editando ? null : widget.navegacao,
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.person_off_outlined,
              size: 42,
              color: _profileMuted,
            ),
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _profileMuted),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loadProfile,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVisaoGeral() {
    final usuario = _user!;
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: campusBlue,
                  foregroundColor: Colors.white,
                  backgroundImage: _profileImage(),
                  child: _profileImage() == null
                      ? Text(
                          campusInitials(usuario.nome),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        usuario.nome,
                        style: const TextStyle(
                          color: campusInk,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _api.isEquipe ? 'Equipe · UnDF' : 'UnDF',
                        style: const TextStyle(
                          color: campusMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: campusInk,
                    side: const BorderSide(color: Color(0xFFE2EAF5)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => setState(() => _editando = true),
                  child: const Text('Editar'),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: campusSubtle),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.itens,
              builder: (context, _) => FutureBuilder<List<ApiItemMeu>>(
                future: widget.itens.meus,
                builder: (context, snapshot) {
                  final meus = snapshot.data;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                    children: [
                      if (!widget.abrirReivindicacoes) _visaoGeral(meus),
                      Row(
                        children: [
                          _aba('Meus itens', false),
                          _aba('Itens salvos', true),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (_mostrarSalvos)
                        ..._itensSalvos()
                      else ...[
                        const ReivindicacoesSection(noPerfil: true),
                        if (snapshot.connectionState != ConnectionState.done)
                          const LinearProgressIndicator()
                        else if (snapshot.hasError)
                          _erroItens(
                            snapshot.error.toString(),
                            widget.itens.carregarMeus,
                          )
                        else if (meus == null || meus.isEmpty)
                          const Text(
                            'Você ainda não publicou itens.',
                            style: TextStyle(color: campusMuted),
                          )
                        else
                          for (final meu in meus)
                            _itemCard(
                              meu.item,
                              temCorrespondencia: meu.temCorrespondencia,
                              proprio: true,
                            ),
                      ],
                      if (_api.isEquipe)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.assignment_outlined,
                            color: campusBlue,
                          ),
                          title: const Text('Fila de reivindicações'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const ReivindicacoesPage(equipe: true),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _visaoGeral(List<ApiItemMeu>? meus) {
    final resolvidos = meus
        ?.where((meu) => meu.item.status == 'RESOLVIDO')
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Visão geral dos meus itens',
          style: TextStyle(color: campusInk, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        if (meus != null && resolvidos != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _contador('Ativos', meus.length - resolvidos),
              const SizedBox(width: 7),
              _contador(
                'Com match',
                meus.where((meu) => meu.temCorrespondencia).length,
              ),
              const SizedBox(width: 7),
              _contador('Resolvidos', resolvidos),
            ],
          ),
        const SizedBox(height: 10),
        Material(
          color: campusInfo,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFE0EAFF)),
          ),
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            visualDensity: VisualDensity.compact,
            textColor: campusBlue,
            iconColor: campusBlue,
            title: const Text(
              'Estatísticas do campus',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: widget.onDashboard,
          ),
        ),
        const SizedBox(height: 15),
      ],
    );
  }

  Widget _contador(String rotulo, int valor) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: campusSubtle,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$valor',
            style: const TextStyle(
              color: campusInk,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            rotulo,
            style: const TextStyle(color: campusMuted, fontSize: 12),
          ),
        ],
      ),
    ),
  );

  Widget _aba(String rotulo, bool salvos) {
    final selecionada = _mostrarSalvos == salvos;
    return Expanded(
      child: Semantics(
        selected: selecionada,
        child: InkWell(
          onTap: () {
            if (selecionada) return;
            setState(() => _mostrarSalvos = salvos);
            if (salvos) widget.itens.carregarSalvos();
          },
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: selecionada ? campusBlue : campusSubtle,
                  width: 2,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Text(
                rotulo,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selecionada ? campusBlue : campusMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _itensSalvos() {
    final itens = widget.itens;
    if (itens.carregandoSalvos && itens.salvos.isEmpty) {
      return [const LinearProgressIndicator()];
    }
    return [
      if (itens.erroSalvos case final erro?)
        _erroItens(erro, itens.carregarSalvos)
      else if (itens.salvos.isEmpty)
        const Text(
          'Você ainda não salvou itens.',
          style: TextStyle(color: campusMuted),
        ),
      for (final item in itens.salvos) _itemCard(item),
    ];
  }

  Widget _erroItens(String mensagem, VoidCallback tentar) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(mensagem, style: const TextStyle(color: campusMuted)),
      TextButton(onPressed: tentar, child: const Text('Tentar novamente')),
    ],
  );

  Widget _itemCard(
    ApiItem item, {
    bool temCorrespondencia = false,
    bool proprio = false,
  }) {
    final resolvido = item.status == 'RESOLVIDO';
    final podeResolver = proprio && item.isLost && !resolvido;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEAF0F7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _miniatura(item),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    if (resolvido)
                      const CampusBadge('Resolvido')
                    else if (!item.isLost)
                      CampusBadge(
                        item.status == 'RESERVADO' ? 'Reservado' : 'Encontrado',
                      )
                    else
                      const CampusBadge(
                        'Perdido',
                        foreground: Color(0xFFB91C1C),
                        background: Color(0xFFFFEEEE),
                      ),
                    if (temCorrespondencia)
                      const CampusBadge(
                        'Possível correspondência',
                        foreground: campusBlue,
                        background: campusInfo,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.titulo,
                  style: const TextStyle(
                    color: campusInk,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  item.local.isEmpty
                      ? item.timeAgo
                      : '${item.local} · ${item.timeAgo}',
                  style: const TextStyle(color: campusMuted, fontSize: 12),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: campusBlue,
                    padding: const EdgeInsets.symmetric(horizontal: 0),
                  ),
                  onPressed: podeResolver
                      ? () => _gerenciarItem(item)
                      : () => _abrirItem(item),
                  child: Text(podeResolver ? 'Gerenciar item' : 'Ver item'),
                ),
              ],
            ),
          ),
          if (!proprio)
            IconButton(
              tooltip: 'Remover dos salvos',
              icon: const Icon(Icons.bookmark, color: campusBlue),
              onPressed:
                  widget.itens.carregandoSalvos ||
                      widget.itens.alterandoSalvos.contains(item.id)
                  ? null
                  : () async {
                      try {
                        await widget.itens.alternarSalvo(item);
                      } on ApiException catch (erro) {
                        if (mounted) _showMessage(erro.message, isError: true);
                      }
                    },
            ),
        ],
      ),
    );
  }

  Widget _miniatura(ApiItem item) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: SizedBox.square(
      dimension: 66,
      child: item.isLost && item.imagens.isNotEmpty
          ? Image.network(
              _api.imageUrl(item.imagens.first),
              headers: _api.imageHeaders,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: campusSubtle,
                child: Icon(Icons.broken_image_outlined, color: campusMuted),
              ),
            )
          : ColoredBox(
              color: campusInfo,
              child: Icon(
                item.isLost ? Icons.image_outlined : Icons.question_mark,
                color: campusBlue,
              ),
            ),
    ),
  );

  Future<void> _abrirItem(ApiItem item) => item.isLost
      ? LostItemPage.open(context, item.id)
      : FoundItemPage.open(context, item.id);

  Future<void> _gerenciarItem(ApiItem item) async {
    final acao = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.open_in_new),
              title: const Text('Ver publicação'),
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: const Text('Marcar como resolvido'),
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (!mounted || acao == null) return;
    if (!acao) {
      await _abrirItem(item);
      return;
    }
    try {
      await widget.itens.resolver(item);
      if (mounted) _showMessage('Item marcado como resolvido.');
    } on ApiException catch (erro) {
      if (mounted) _showMessage(erro.message, isError: true);
    }
  }

  Widget _buildEdicao() {
    final user = _user!;
    final foto = _profileImage();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        _Card(
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: campusBlue,
                foregroundColor: Colors.white,
                backgroundImage: foto,
                child: foto == null ? Text(campusInitials(user.nome)) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextButton.icon(
                  onPressed: _uploadingPhoto ? null : _choosePhoto,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text(_uploadingPhoto ? 'Enviando...' : 'Trocar foto'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _Card(
          title: 'Dados pessoais',
          subtitle: 'Atualize seu nome e e-mail de acesso.',
          child: Column(
            children: [
              _input(
                controller: _nameController,
                label: 'Nome completo',
                icon: Icons.person_outline,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 13),
              _input(
                controller: _emailController,
                label: 'E-mail',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _savingProfile ? null : _saveProfile,
                  icon: _savingProfile
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined, size: 18),
                  label: Text(
                    _savingProfile ? 'Salvando...' : 'Salvar alterações',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _profileBlue,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _Card(
          title: 'Segurança',
          subtitle: 'Use uma senha forte com pelo menos 6 caracteres.',
          child: Column(
            children: [
              _input(
                controller: _currentPasswordController,
                label: 'Senha atual',
                icon: Icons.lock_outline,
                obscure: true,
              ),
              const SizedBox(height: 12),
              _input(
                controller: _newPasswordController,
                label: 'Nova senha',
                icon: Icons.lock_reset_outlined,
                obscure: true,
              ),
              const SizedBox(height: 12),
              _input(
                controller: _confirmPasswordController,
                label: 'Confirmar nova senha',
                icon: Icons.verified_user_outlined,
                obscure: true,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _savingPassword ? null : _changePassword,
                  icon: _savingPassword
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.key_outlined, size: 18),
                  label: Text(
                    _savingPassword ? 'Atualizando...' : 'Alterar senha',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _profileBlue,
                    side: const BorderSide(color: Color(0xFFCBD9F5)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sessão',
                style: TextStyle(
                  color: _profileInk,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Encerre o acesso neste dispositivo.',
                style: TextStyle(color: _profileMuted, fontSize: 12),
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.logout, color: _profileMuted),
                title: const Text(
                  'Sair da conta',
                  style: TextStyle(
                    color: _profileInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right, color: _profileMuted),
                onTap: widget.onLogout,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Material(
          color: const Color(0xFFFFF7F7),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFFECACA)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: const Icon(
              Icons.delete_forever_outlined,
              color: Color(0xFFDC2626),
            ),
            title: const Text(
              'Excluir minha conta',
              style: TextStyle(
                color: Color(0xFFB91C1C),
                fontWeight: FontWeight.w800,
              ),
            ),
            subtitle: const Text(
              'A exclusão é permanente e não pode ser desfeita.',
              style: TextStyle(color: Color(0xFFB45353), fontSize: 11),
            ),
            trailing: _deletingAccount
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFDC2626),
                    ),
                  )
                : const Icon(Icons.chevron_right, color: Color(0xFFDC2626)),
            onTap: _deletingAccount ? null : _deleteAccount,
          ),
        ),
      ],
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscure = false,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 19, color: _profileMuted),
        filled: true,
        fillColor: const Color(0xFFFAFBFD),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE4EAF3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE4EAF3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _profileBlue, width: 1.4),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget child;

  const _Card({this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE9EEF5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(
                title!,
                style: const TextStyle(
                  color: _profileInk,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    color: _profileMuted,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
            child,
          ],
        ),
      ),
    );
  }
}
