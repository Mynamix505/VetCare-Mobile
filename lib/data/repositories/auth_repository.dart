import 'package:dio/dio.dart';

import '../../core/constants/api_endpoints.dart';

/// Сесія після входу: JWT і роль користувача (owner, vet, admin).
class AuthSession {
  const AuthSession({required this.token, required this.role});

  final String token;
  final String role;
}

abstract interface class AuthRepository {
  Future<AuthSession> login(String email, String password);
}

/// Вхід через POST /api/v1/auth/login (реліз 2.0: JWT, Rate Limiter).
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._client);

  final Dio _client;

  @override
  Future<AuthSession> login(String email, String password) async {
    final response = await _client.post<Object?>(ApiEndpoints.login,
        data: {'email': email, 'password': password});
    final body = response.data;
    final data = body is Map<String, dynamic> ? body['data'] : null;
    if (data is! Map<String, dynamic> ||
        data['token'] is! String ||
        data['role'] is! String) {
      throw const FormatException('Expected token and role.');
    }
    return AuthSession(
        token: data['token'] as String, role: data['role'] as String);
  }
}
