import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'api_service.dart';
import 'reivindicacoes_page.dart';

const Color _profileBlue = Color(0xFF2563EB);
const Color _profileInk = Color(0xFF15233B);
const Color _profileMuted = Color(0xFF8192AE);
const Color _profileBackground = Color(0xFFF5F8FC);

class ProfilePage extends StatefulWidget {
  final VoidCallback onLogout;
  final bool abrirReivindicacoes;

  const ProfilePage({
    super.key,
    required this.onLogout,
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
  final TextEditingController _currentPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  ApiUser? _user;
  Uint8List? _selectedPhotoBytes;
  bool _loading = true;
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
        backgroundColor: isError ? const Color(0xFFDC2626) : const Color(0xFF15803D),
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
        title: Text(title, style: const TextStyle(color: _profileInk, fontWeight: FontWeight.w800)),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(description, style: const TextStyle(color: _profileMuted, height: 1.4)),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller,
                autofocus: true,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Senha atual',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
              backgroundColor: destructive ? const Color(0xFFDC2626) : _profileBlue,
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
      description: 'Por segurança, informe sua senha atual para atualizar seus dados.',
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
      _showMessage('A nova senha precisa ter pelo menos 6 caracteres.', isError: true);
      return;
    }
    if (nova != confirmacao) {
      _showMessage('A confirmação não corresponde à nova senha.', isError: true);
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
      _showMessage('Não foi possível selecionar ou enviar essa imagem.', isError: true);
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Excluir conta?', style: TextStyle(fontWeight: FontWeight.w800)),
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
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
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
      Navigator.of(context).pop(true);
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
    return Scaffold(
      backgroundColor: _profileBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Meu perfil',
          style: TextStyle(color: _profileInk, fontSize: 18, fontWeight: FontWeight.w800),
        ),
        iconTheme: const IconThemeData(color: _profileInk),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _profileBlue))
          : _error != null
              ? _buildError()
              : _buildContent(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.person_off_outlined, size: 42, color: _profileMuted),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: _profileMuted)),
            const SizedBox(height: 12),
            FilledButton(onPressed: _loadProfile, child: const Text('Tentar novamente')),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    final user = _user!;
    const reivindicacoes = _Card(child: ReivindicacoesSection());
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
      children: [
        if (widget.abrirReivindicacoes) ...[
          reivindicacoes,
          const SizedBox(height: 14),
        ],
        _Card(
          child: Column(
            children: [
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: const Color(0xFFE8F0FF),
                    backgroundImage: _profileImage(),
                    child: _profileImage() == null
                        ? Text(
                            _initials(user.nome),
                            style: const TextStyle(color: _profileBlue, fontSize: 26, fontWeight: FontWeight.w800),
                          )
                        : null,
                  ),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _profileBlue,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: _uploadingPhoto
                        ? const Padding(
                            padding: EdgeInsets.all(7),
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : IconButton(
                            padding: EdgeInsets.zero,
                            iconSize: 17,
                            onPressed: _choosePhoto,
                            tooltip: 'Trocar foto',
                            icon: const Icon(Icons.camera_alt_outlined, color: Colors.white),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(user.nome, style: const TextStyle(color: _profileInk, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(user.email, style: const TextStyle(color: _profileMuted, fontSize: 13)),
              const SizedBox(height: 8),
              const Text('Toque na câmera para alterar sua foto', style: TextStyle(color: _profileMuted, fontSize: 11)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_api.isEquipe) ...[
          _Card(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.assignment_outlined),
              title: const Text('Fila de reivindicações'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => const ReivindicacoesPage(equipe: true)),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (!widget.abrirReivindicacoes) ...[
          reivindicacoes,
          const SizedBox(height: 14),
        ],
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
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save_outlined, size: 18),
                  label: Text(_savingProfile ? 'Salvando...' : 'Salvar alterações'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _profileBlue,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
              _input(controller: _currentPasswordController, label: 'Senha atual', icon: Icons.lock_outline, obscure: true),
              const SizedBox(height: 12),
              _input(controller: _newPasswordController, label: 'Nova senha', icon: Icons.lock_reset_outlined, obscure: true),
              const SizedBox(height: 12),
              _input(controller: _confirmPasswordController, label: 'Confirmar nova senha', icon: Icons.verified_user_outlined, obscure: true),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _savingPassword ? null : _changePassword,
                  icon: _savingPassword
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.key_outlined, size: 18),
                  label: Text(_savingPassword ? 'Atualizando...' : 'Alterar senha'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _profileBlue,
                    side: const BorderSide(color: Color(0xFFCBD9F5)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
              const Text('Sessão', style: TextStyle(color: _profileInk, fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Encerre o acesso neste dispositivo.', style: TextStyle(color: _profileMuted, fontSize: 12)),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.logout, color: _profileMuted),
                title: const Text('Sair da conta', style: TextStyle(color: _profileInk, fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_right, color: _profileMuted),
                onTap: widget.onLogout,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7F7),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFFECACA)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: const Icon(Icons.delete_forever_outlined, color: Color(0xFFDC2626)),
            title: const Text('Excluir minha conta', style: TextStyle(color: Color(0xFFB91C1C), fontWeight: FontWeight.w800)),
            subtitle: const Text('A exclusão é permanente e não pode ser desfeita.', style: TextStyle(color: Color(0xFFB45353), fontSize: 11)),
            trailing: _deletingAccount
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFDC2626)))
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE4EAF3))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE4EAF3))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _profileBlue, width: 1.4)),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'.toUpperCase();
  }
}

class _Card extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget child;

  const _Card({this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE9EEF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!, style: const TextStyle(color: _profileInk, fontSize: 15, fontWeight: FontWeight.w800)),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(subtitle!, style: const TextStyle(color: _profileMuted, fontSize: 11, height: 1.35)),
            ],
            const SizedBox(height: 16),
          ],
          child,
        ],
      ),
    );
  }
}
