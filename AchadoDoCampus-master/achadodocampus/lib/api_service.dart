import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class ApiItem {
  final String id;
  final String autorNome;
  final String tipo;
  final String titulo;
  final String descricao;
  final String local;
  final String categoria;
  final String status;
  final String? protocolo;
  final DateTime criadoEm;
  final int comentarios;
  final List<String> imagens;

  const ApiItem({
    required this.id,
    required this.autorNome,
    required this.tipo,
    required this.titulo,
    required this.descricao,
    required this.local,
    required this.categoria,
    required this.status,
    required this.criadoEm,
    required this.comentarios,
    required this.imagens,
    this.protocolo,
  });

  bool get isLost => tipo == 'PERDIDO';

  String get timeAgo {
    final difference = DateTime.now().difference(criadoEm);
    if (difference.inMinutes < 1) return 'agora';
    if (difference.inMinutes < 60) return 'há ${difference.inMinutes} min';
    if (difference.inHours < 24) return 'há ${difference.inHours}h';
    return 'há ${difference.inDays}d';
  }

  factory ApiItem.fromJson(Map<String, dynamic> json) {
    return ApiItem(
      id: json['id'] as String,
      autorNome: (json['autorNome'] as String?) ?? 'Anônimo',
      tipo: json['tipo'] as String,
      titulo: json['titulo'] as String,
      descricao: (json['descricao'] as String?) ?? '',
      local: (json['local'] as String?) ?? '',
      categoria: (json['categoria'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'ABERTO',
      protocolo: json['protocolo'] as String?,
      criadoEm: DateTime.parse(json['criadoEm'] as String),
      comentarios: (json['comentarios'] as List<dynamic>?)?.length ?? 0,
      imagens: (json['imagens'] as List<dynamic>?)
              ?.whereType<String>()
              .toList() ??
          const [],
    );
  }
}


class ApiItemMeu {
  final ApiItem item;
  final bool temCorrespondencia;

  ApiItemMeu.fromJson(Map<String, dynamic> json)
      : item = ApiItem.fromJson(json['item'] as Map<String, dynamic>),
        temCorrespondencia = json['temCorrespondencia'] == true;
}

class ApiCorrespondencia {
  final String id;
  final String local;
  final bool mesmoLocal;

  ApiCorrespondencia.fromJson(Map<String, dynamic> json)
      : id = json['id'] as String,
        local = (json['local'] as String?) ?? '',
        mesmoLocal = json['mesmoLocal'] == true;
}

class ApiComentario {
  final String? id;
  final String? respostaA;
  final String autorNome;
  final String texto;
  final DateTime? criadoEm;

  ApiComentario.fromJson(Map<String, dynamic> json)
      : id = json['id'] as String?,
        respostaA = json['respostaA'] as String?,
        autorNome = (json['autorNome'] as String?) ?? 'Anônimo',
        texto = json['texto'] as String,
        criadoEm = DateTime.tryParse(json['criadoEm'] as String? ?? '');
}

class ApiNotification {
  final String id;
  final String tipo;
  final String titulo;
  final String mensagem;
  final String? itemId;
  final String? itemTitulo;
  final bool lida;
  final DateTime criadaEm;

  const ApiNotification({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.mensagem,
    required this.itemId,
    required this.itemTitulo,
    required this.lida,
    required this.criadaEm,
  });

  String get timeAgo {
    final difference = DateTime.now().difference(criadaEm);
    if (difference.isNegative || difference.inMinutes < 1) return 'agora';
    if (difference.inMinutes < 60) return 'há ${difference.inMinutes} min';
    if (difference.inHours < 24) return 'há ${difference.inHours}h';
    if (difference.inDays < 7) return 'há ${difference.inDays}d';
    if (difference.inDays < 30) return 'há ${(difference.inDays / 7).floor()} sem';
    return 'há ${(difference.inDays / 30).floor()} meses';
  }

  factory ApiNotification.fromJson(Map<String, dynamic> json) {
    return ApiNotification(
      id: json['id'] as String,
      tipo: (json['tipo'] as String?) ?? 'SISTEMA',
      titulo: (json['titulo'] as String?) ?? 'Notificação',
      mensagem: (json['mensagem'] as String?) ?? '',
      itemId: json['itemId'] as String?,
      itemTitulo: json['itemTitulo'] as String?,
      lida: (json['lida'] as bool?) ?? false,
      criadaEm: DateTime.parse(json['criadaEm'] as String).toLocal(),
    );
  }
}

class ApiUser {
  final String id;
  final String nome;
  final String email;
  final String? fotoPerfil;
  final DateTime? criadoEm;

  const ApiUser({
    required this.id,
    required this.nome,
    required this.email,
    required this.fotoPerfil,
    required this.criadoEm,
  });

  factory ApiUser.fromJson(Map<String, dynamic> json) {
    return ApiUser(
      id: json['id'] as String,
      nome: (json['nome'] as String?) ?? 'Usuário',
      email: (json['email'] as String?) ?? '',
      fotoPerfil: json['fotoPerfil'] as String?,
      criadoEm: json['criadoEm'] == null
          ? null
          : DateTime.tryParse(json['criadoEm'] as String),
    );
  }
}

class ApiCategoryStat {
  final String nome;
  final int total;

  const ApiCategoryStat({required this.nome, required this.total});

  factory ApiCategoryStat.fromJson(Map<String, dynamic> json) {
    return ApiCategoryStat(
      nome: json['nome'] as String,
      total: (json['total'] as num).toInt(),
    );
  }
}

class ApiLocationStat {
  final String nome;
  final int perdidos;
  final int encontrados;

  const ApiLocationStat({
    required this.nome,
    required this.perdidos,
    required this.encontrados,
  });

  factory ApiLocationStat.fromJson(Map<String, dynamic> json) {
    return ApiLocationStat(
      nome: json['nome'] as String,
      perdidos: (json['perdidos'] as num).toInt(),
      encontrados: (json['encontrados'] as num).toInt(),
    );
  }
}

class ApiRecentItem {
  final String id;
  final String titulo;
  final String local;
  final bool isFound;

  ApiRecentItem.fromJson(Map<String, dynamic> json)
      : id = json['id'] as String,
        titulo = json['titulo'] as String,
        local = (json['local'] as String?) ?? '',
        isFound = json['tipo'] == 'ENCONTRADO';
}

class ApiStats {
  final int perdidos;
  final int encontrados;
  final List<ApiCategoryStat> categorias;
  final List<ApiLocationStat> locais;
  final List<ApiRecentItem> itensRecentes;

  const ApiStats({
    required this.perdidos,
    required this.encontrados,
    required this.categorias,
    required this.locais,
    this.itensRecentes = const [],
  });

  factory ApiStats.fromJson(Map<String, dynamic> json) {
    return ApiStats(
      perdidos: (json['perdidos'] as num).toInt(),
      encontrados: (json['encontrados'] as num).toInt(),
      categorias: (json['categorias'] as List<dynamic>)
          .map((e) => ApiCategoryStat.fromJson(e as Map<String, dynamic>))
          .toList(),
      locais: (json['locais'] as List<dynamic>)
          .map((e) => ApiLocationStat.fromJson(e as Map<String, dynamic>))
          .toList(),
      itensRecentes: (json['itensRecentes'] as List<dynamic>? ?? const [])
          .map((e) => ApiRecentItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ApiReivindicacao {
  final String id;
  final String itemId;
  final String descricao;
  final String local;
  final DateTime data;
  final String status;
  final String? justificativaRecusa;

  ApiReivindicacao.fromJson(Map<String, dynamic> json)
      : id = json['id'] as String,
        itemId = json['itemId'] as String,
        descricao = json['descricao'] as String,
        local = json['local'] as String,
        data = DateTime.parse(json['data'] as String),
        status = json['status'] as String,
        justificativaRecusa = json['justificativaRecusa'] as String?;
}

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  static String get baseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  http.Client _client = http.Client();

  /// Permite trocar o cliente HTTP nos testes (ex.: MockClient).
  @visibleForTesting
  set client(http.Client client) => _client = client;

  String? _token;
  String _userName = 'Usuário';
  String _userEmail = '';
  String? _profilePhotoPath;

  String get userName => _userName;
  String get userEmail => _userEmail;
  String? get profilePhotoPath => _profilePhotoPath;
  bool get isLoggedIn => _token != null;

  bool get isEquipe {
    try {
      final payload = _token?.split('.')[1];
      if (payload == null) return false;
      final claims = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(payload))));
      return claims is Map<String, dynamic> && claims['perfil'] == 'EQUIPE';
    } on FormatException {
      return false;
    } on RangeError {
      return false;
    }
  }

  Map<String, String> get imageHeaders => {
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  String imageUrl(String path) {
    final uri = Uri.tryParse(path);
    if (uri != null && uri.hasScheme) return path;
    return '$baseUrl${path.startsWith('/') ? '' : '/'}$path';
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(const Duration(seconds: 15));
    } on Exception {
      throw ApiException('Não foi possível conectar ao servidor.');
    }
  }

  Future<http.Response> _post(String path, Map<String, dynamic> body) {
    return _send(
      () => _client.post(
        Uri.parse('$baseUrl$path'),
        headers: _headers,
        body: jsonEncode(body),
      ),
    );
  }

  Future<http.Response> _get(String path) {
    return _send(() => _client.get(Uri.parse('$baseUrl$path'), headers: _headers));
  }

  Future<http.Response> _patch(String path) {
    return _send(() => _client.patch(Uri.parse('$baseUrl$path'), headers: _headers));
  }

  Future<http.Response> _patchJson(String path, Map<String, dynamic> body) {
    return _send(() => _client.patch(
          Uri.parse('$baseUrl$path'),
          headers: _headers,
          body: jsonEncode(body),
        ));
  }

  Future<http.Response> _deleteJson(String path, Map<String, dynamic> body) {
    return _send(() => _client.delete(
          Uri.parse('$baseUrl$path'),
          headers: _headers,
          body: jsonEncode(body),
        ));
  }

  String _serverMessage(http.Response response, String fallback) {
    try {
      final decoded = _decode(response);
      if (decoded is Map<String, dynamic>) {
        final message = decoded['detail'] ?? decoded['message'] ?? decoded['error'];
        if (message is String && message.trim().isNotEmpty) return message;
      }
    } catch (_) {
      // Mantém a mensagem amigável quando o servidor não retorna JSON.
    }
    return fallback;
  }

  void _requireSession(http.Response response) {
    if (response.statusCode == 401) {
      _token = null;
      throw ApiException(
        'Sessão expirada. Faça login novamente.',
        response.statusCode,
      );
    }
  }

  dynamic _decode(http.Response response) {
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<void> register(String name, String email, String password) async {
    final response = await _post('/auth/registro', {
      'nome': name,
      'email': email,
      'senha': password,
    });
    if (response.statusCode == 409) {
      throw ApiException('Este e-mail já está cadastrado.', 409);
    }
    if (response.statusCode == 400) {
      throw ApiException(
        'Dados inválidos. A senha precisa ter 6 ou mais caracteres.',
        400,
      );
    }
    if (response.statusCode != 201) {
      throw ApiException(
        'Erro no servidor (${response.statusCode}).',
        response.statusCode,
      );
    }
  }

  Future<void> login(String email, String password) async {
    final response = await _post('/auth/login', {
      'email': email,
      'senha': password,
    });
    if (response.statusCode == 401) {
      throw ApiException('E-mail ou senha incorretos.', 401);
    }
    if (response.statusCode != 200) {
      throw ApiException(
        'Erro no servidor (${response.statusCode}).',
        response.statusCode,
      );
    }
    final data = _decode(response) as Map<String, dynamic>;
    _token = data['token'] as String;
    _userName = data['nome'] as String;
    _userEmail = email;
    _profilePhotoPath = null;
  }

  void logout() {
    _token = null;
    _userName = 'Usuário';
    _userEmail = '';
    _profilePhotoPath = null;
  }

  Future<ApiUser> fetchMyProfile() async {
    final response = await _get('/usuarios/me');
    _requireSession(response);
    if (response.statusCode != 200) {
      throw ApiException(_serverMessage(response, 'Não foi possível carregar seu perfil.'));
    }
    final user = ApiUser.fromJson(_decode(response) as Map<String, dynamic>);
    _userName = user.nome;
    _userEmail = user.email;
    _profilePhotoPath = user.fotoPerfil;
    return user;
  }

  Future<ApiUser> updateMyProfile({
    required String nome,
    required String email,
    required String senhaAtual,
  }) async {
    final response = await _patchJson('/usuarios/me', {
      'nome': nome.trim(),
      'email': email.trim().toLowerCase(),
      'senhaAtual': senhaAtual,
    });
    _requireSession(response);
    if (response.statusCode == 409) {
      throw ApiException('Este e-mail já está sendo utilizado por outra conta.', 409);
    }
    if (response.statusCode != 200) {
      throw ApiException(_serverMessage(response, 'Não foi possível atualizar os dados da conta.'));
    }
    final user = ApiUser.fromJson(_decode(response) as Map<String, dynamic>);
    _userName = user.nome;
    _userEmail = user.email;
    _profilePhotoPath = user.fotoPerfil;
    return user;
  }

  Future<void> changePassword({
    required String senhaAtual,
    required String novaSenha,
  }) async {
    final response = await _patchJson('/usuarios/me/senha', {
      'senhaAtual': senhaAtual,
      'novaSenha': novaSenha,
    });
    _requireSession(response);
    if (response.statusCode != 200) {
      throw ApiException(_serverMessage(response, 'Não foi possível alterar a senha.'));
    }
  }

  Future<ApiUser> uploadProfilePhoto(XFile foto) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/usuarios/me/foto'),
    );
    if (_token != null) request.headers['Authorization'] = 'Bearer $_token';
    try {
      final bytes = await foto.readAsBytes();
      final extension = foto.name.toLowerCase().split('.').last;
      final subtype = extension == 'png' ? 'png' : 'jpeg';
      request.files.add(http.MultipartFile.fromBytes(
        'foto',
        bytes,
        filename: foto.name,
        contentType: MediaType('image', subtype),
      ));
      final streamed = await _client.send(request).timeout(const Duration(seconds: 90));
      final response = await http.Response.fromStream(streamed);
      _requireSession(response);
      if (response.statusCode != 200) {
        throw ApiException(_serverMessage(response, 'Não foi possível atualizar a foto.'));
      }
      final user = ApiUser.fromJson(_decode(response) as Map<String, dynamic>);
      _profilePhotoPath = user.fotoPerfil;
      _userName = user.nome;
      _userEmail = user.email;
      return user;
    } on ApiException {
      rethrow;
    } on Exception {
      throw ApiException('Não foi possível enviar a foto. Verifique sua conexão.');
    }
  }

  Future<void> deleteMyAccount(String senhaAtual) async {
    final response = await _deleteJson('/usuarios/me', {'senhaAtual': senhaAtual});
    if (response.statusCode == 401 || response.statusCode == 403) {
      _requireSession(response);
    }
    if (response.statusCode != 204) {
      throw ApiException(_serverMessage(response, 'Não foi possível excluir a conta.'));
    }
    logout();
  }

  Future<List<ApiItem>> fetchItems({String? tipo, String? busca}) async {
    final params = <String, String>{
      if (tipo != null) 'tipo': tipo,
      if (busca != null && busca.trim().isNotEmpty) 'busca': busca.trim(),
    };
    final path = Uri(
      path: '/itens',
      queryParameters: params.isEmpty ? null : params,
    ).toString();
    final response = await _get(path);
    _requireSession(response);
    if (response.statusCode != 200) {
      throw ApiException(
        'Erro ao carregar os itens (${response.statusCode}).',
        response.statusCode,
      );
    }
    final list = _decode(response) as List<dynamic>;
    return list
        .map((json) => ApiItem.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<ApiItem> fetchItem(String id) async {
    final response = await _get('/itens/${Uri.encodeComponent(id)}');
    _checkResponse(response, 200, 'Não foi possível carregar o item.');
    return ApiItem.fromJson(_decode(response) as Map<String, dynamic>);
  }

  Future<List<ApiItemMeu>> fetchMeusItens() async {
    final response = await _get('/itens/meus');
    _checkResponse(response, 200, 'Não foi possível carregar seus itens.');
    return (_decode(response) as List<dynamic>)
        .map((json) => ApiItemMeu.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<List<ApiItem>> fetchItensSalvos() async {
    final response = await _get('/itens/salvos');
    _checkResponse(response, 200, 'Não foi possível carregar os itens salvos.');
    return (_decode(response) as List<dynamic>)
        .map((json) => ApiItem.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> alterarItemSalvo(String id, {required bool salvar}) async {
    final uri = Uri.parse('$baseUrl/itens/${Uri.encodeComponent(id)}/salvo');
    final response = await _send(() => salvar
        ? _client.put(uri, headers: _headers)
        : _client.delete(uri, headers: _headers));
    _checkResponse(response, 204, 'Não foi possível alterar o item salvo.');
  }

  Future<void> resolverPerdido(String id) async {
    final response = await _post('/itens/${Uri.encodeComponent(id)}/resolver', {});
    _checkResponse(response, 200, 'Não foi possível resolver o item.');
  }

  Future<List<ApiCorrespondencia>> fetchCorrespondencias(String itemId) async {
    final response = await _get('/itens/${Uri.encodeComponent(itemId)}/correspondencias');
    _checkResponse(response, 200, 'Não foi possível carregar correspondências.');
    return (_decode(response) as List<dynamic>)
        .map((json) => ApiCorrespondencia.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<List<ApiComentario>> fetchComentarios(String itemId) async {
    final response = await _get('/itens/${Uri.encodeComponent(itemId)}/comentarios');
    _checkResponse(response, 200, response.statusCode == 409
        ? 'Os comentários deste item estão encerrados.'
        : 'Não foi possível carregar os comentários.');
    return (_decode(response) as List<dynamic>)
        .map((json) => ApiComentario.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<ApiComentario> criarComentario(
    String itemId,
    String texto, {
    String? respostaA,
  }) async {
    final response = await _post('/itens/${Uri.encodeComponent(itemId)}/comentarios', {
      'texto': texto,
      'respostaA': ?respostaA,
    });
    _checkResponse(response, 201, response.statusCode == 409
        ? 'O item foi resolvido e não aceita comentários.'
        : 'Não foi possível enviar o comentário.');
    return ApiComentario.fromJson(_decode(response) as Map<String, dynamic>);
  }

  Future<ApiStats> fetchStats({String periodo = '30d'}) async {
    final response = await _get('/itens/estatisticas?periodo=$periodo');
    _requireSession(response);
    if (response.statusCode != 200) {
      throw ApiException(
        'Erro ao carregar as estatísticas (${response.statusCode}).',
        response.statusCode,
      );
    }
    return ApiStats.fromJson(_decode(response) as Map<String, dynamic>);
  }

  Future<ApiItem> createItem({
    required String tipo,
    required String titulo,
    required String descricao,
    required String local,
    required String categoria,
    List<XFile> imagens = const [],
    Map<String, String> caracteristicas = const {},
  }) async {
    final fields = {
      'tipo': tipo,
      'titulo': titulo,
      'descricao': descricao,
      'local': local,
      'categoria': categoria,
      ...caracteristicas,
    };
    http.Response response;
    if (imagens.isEmpty) {
      response = await _post('/itens', fields);
    } else {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/itens/com-imagens'),
      );
      if (_token != null) {
        request.headers['Authorization'] = 'Bearer $_token';
      }
      request.fields.addAll(fields);

      try {
        for (final imagem in imagens) {
          final bytes = await imagem.readAsBytes();
          final filename = imagem.name;
          final extension = filename.toLowerCase().split('.').last;
          final subtype = extension == 'png' ? 'png' : 'jpeg';
          request.files.add(
            http.MultipartFile.fromBytes(
              'imagens',
              bytes,
              filename: filename,
              contentType: MediaType('image', subtype),
            ),
          );
        }

        final streamed = await _client
            .send(request)
            .timeout(const Duration(seconds: 90));
        response = await http.Response.fromStream(streamed);
      } on Exception {
        throw ApiException('Não foi possível enviar as imagens. Verifique sua conexão.');
      }
    }

    _requireSession(response);
    if (response.statusCode == 403) {
      throw ApiException('Somente a equipe pode registrar achados.', 403);
    }
    if (response.statusCode == 400 || response.statusCode == 413) {
      throw ApiException(
        response.statusCode == 413
            ? 'As imagens excedem o tamanho máximo permitido.'
            : 'Confira os dados e envie somente imagens JPG ou PNG de até 10 MB.',
        response.statusCode,
      );
    }
    if (response.statusCode != 201) {
      throw ApiException(
        'Erro ao publicar o item (${response.statusCode}).',
        response.statusCode,
      );
    }
    return ApiItem.fromJson(_decode(response) as Map<String, dynamic>);
  }

  void _checkResponse(http.Response response, int expected, String fallback) {
    _requireSession(response);
    if (response.statusCode != expected) {
      throw ApiException(fallback, response.statusCode);
    }
  }

  Future<void> criarReivindicacao({
    required String itemId,
    required String descricao,
    required String local,
    required DateTime data,
    required bool declaracao,
  }) async {
    final response = await _post('/reivindicacoes', {
      'itemId': itemId,
      'descricao': descricao,
      'local': local,
      'data': data.toIso8601String().split('T').first,
      'declaracao': declaracao,
    });
    _checkResponse(response, 201, switch (response.statusCode) {
      409 => 'O achado está indisponível ou o limite de pedidos foi atingido.',
      403 => 'Este perfil não pode reivindicar itens.',
      _ => 'Não foi possível enviar a reivindicação.',
    });
  }

  Future<List<ApiReivindicacao>> fetchReivindicacoes({required bool equipe}) async {
    final response = await _get(equipe ? '/reivindicacoes' : '/reivindicacoes/minhas');
    _checkResponse(response, 200, 'Não foi possível carregar as reivindicações.');
    return (_decode(response) as List<dynamic>)
        .map((json) => ApiReivindicacao.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<ApiReivindicacao> alterarReivindicacao(
    String id,
    String acao, {
    String? justificativa,
  }) async {
    final response = await _post('/reivindicacoes/${Uri.encodeComponent(id)}/$acao', {
      'justificativa': ?justificativa,
    });
    _checkResponse(response, 200, switch (response.statusCode) {
      409 => 'O achado ou a reivindicação já mudou. Atualize a lista.',
      403 => 'Este perfil não tem permissão para realizar a ação.',
      _ => 'Não foi possível atualizar a reivindicação.',
    });
    return ApiReivindicacao.fromJson(_decode(response) as Map<String, dynamic>);
  }

  Future<Uint8List?> fetchFotoReivindicacao(String id) async {
    final response = await _get('/reivindicacoes/${Uri.encodeComponent(id)}/foto');
    if (response.statusCode == 404) return null;
    _checkResponse(response, 200, 'Não foi possível carregar a foto do achado.');
    return response.bodyBytes;
  }

  Future<List<ApiNotification>> fetchNotifications() async {
    final response = await _get('/notificacoes');
    _requireSession(response);
    if (response.statusCode != 200) {
      throw ApiException(
        'Erro ao carregar as notificações (${response.statusCode}).',
        response.statusCode,
      );
    }
    final list = _decode(response) as List<dynamic>;
    return list
        .map((json) => ApiNotification.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<int> fetchUnreadNotificationCount() async {
    final response = await _get('/notificacoes/nao-lidas/contagem');
    _requireSession(response);
    if (response.statusCode != 200) {
      throw ApiException(
        'Erro ao carregar a contagem de notificações (${response.statusCode}).',
        response.statusCode,
      );
    }
    final data = _decode(response) as Map<String, dynamic>;
    return (data['naoLidas'] as num).toInt();
  }

  Future<void> markNotificationAsRead(String id) async {
    final response = await _patch('/notificacoes/${Uri.encodeComponent(id)}/lida');
    _requireSession(response);
    if (response.statusCode != 200) {
      throw ApiException(
        'Não foi possível marcar a notificação como lida (${response.statusCode}).',
        response.statusCode,
      );
    }
  }

  Future<void> markAllNotificationsAsRead() async {
    final response = await _patch('/notificacoes/lidas');
    _requireSession(response);
    if (response.statusCode != 204) {
      throw ApiException(
        'Não foi possível marcar todas as notificações como lidas (${response.statusCode}).',
        response.statusCode,
      );
    }
  }

}
