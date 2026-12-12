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

  String? _token;
  String _userName = 'Usuário';

  String get userName => _userName;
  bool get isLoggedIn => _token != null;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Future<http.Response> _post(String path, Map<String, dynamic> body) async {
    try {
      return await http
          .post(
            Uri.parse('$baseUrl$path'),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
    } on Exception {
      throw ApiException('Não foi possível conectar ao servidor.');
    }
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
      throw ApiException('Dados inválidos. A senha precisa ter 6 ou mais caracteres.', 400);
    }
    if (response.statusCode != 201) {
      throw ApiException('Erro no servidor (${response.statusCode}).', response.statusCode);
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
      throw ApiException('Erro no servidor (${response.statusCode}).', response.statusCode);
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    _token = data['token'] as String;
    _userName = data['nome'] as String;
  }

  void logout() {
    _token = null;
    _userName = 'Usuário';
  }
}