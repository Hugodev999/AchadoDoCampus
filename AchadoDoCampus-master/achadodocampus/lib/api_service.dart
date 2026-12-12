import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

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
  final DateTime criadoEm;
  final int comentarios;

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
      criadoEm: DateTime.parse(json['criadoEm'] as String),
      comentarios: (json['comentarios'] as List<dynamic>?)?.length ?? 0,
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

class ApiStats {
  final int perdidos;
  final int encontrados;
  final List<ApiCategoryStat> categorias;
  final List<ApiLocationStat> locais;

  const ApiStats({
    required this.perdidos,
    required this.encontrados,
    required this.categorias,
    required this.locais,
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
    );
  }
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

  String get userName => _userName;
  bool get isLoggedIn => _token != null;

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

  void _requireSession(http.Response response) {
    if (response.statusCode == 401 || response.statusCode == 403) {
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
  }

  void logout() {
    _token = null;
    _userName = 'Usuário';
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
  }) async {
    final response = await _post('/itens', {
      'tipo': tipo,
      'titulo': titulo,
      'descricao': descricao,
      'local': local,
      'categoria': categoria,
    });
    _requireSession(response);
    if (response.statusCode == 400) {
      throw ApiException('Preencha o título, o local e a categoria.', 400);
    }
    if (response.statusCode != 201) {
      throw ApiException(
        'Erro ao publicar o item (${response.statusCode}).',
        response.statusCode,
      );
    }
    return ApiItem.fromJson(_decode(response) as Map<String, dynamic>);
  }
}
