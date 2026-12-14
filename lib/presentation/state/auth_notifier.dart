import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/l10n/uk_strings.dart';
import '../../data/repositories/auth_repository.dart';

/// Стан входу. Токен зберігається лише в пам’яті й додається до кожного запиту
/// заголовком Authorization: Bearer (не cookie – тому CSRF не застосовний).
class AuthNotifier extends ChangeNotifier {
  AuthNotifier(this._repository, this._client);

  final AuthRepository _repository;
  final Dio _client;
  AuthSession? _session;
  bool _busy = false;
  String? _error;

  AuthSession? get session => _session;
  bool get busy => _busy;
  String? get error => _error;

  Future<bool> login(String email, String password) async {
    if (_busy) return false;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final session = await _repository.login(email.trim(), password);
      _client.options.headers['Authorization'] = 'Bearer ${session.token}';
      _session = session;
      return true;
    } catch (error) {
      _error = describeLoginError(error);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void logout() {
    _client.options.headers.remove('Authorization');
    _session = null;
    _error = null;
    notifyListeners();
  }

  static String describeLoginError(Object error) => switch (error) {
        DioException(response: final r) when r?.statusCode == 401 =>
          UkStrings.loginWrong,
        DioException(response: final r) when r?.statusCode == 429 =>
          UkStrings.loginTooMany,
        DioException(type: DioExceptionType.connectionTimeout) ||
        DioException(type: DioExceptionType.receiveTimeout) ||
        DioException(type: DioExceptionType.connectionError) =>
          UkStrings.loginOffline,
        _ => UkStrings.loginFailed,
      };
}
