import 'dart:math';

import 'api_client.dart';

bool isEmail(String text) =>
    text.length <= 254 && RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text);

class Session {
  const Session({
    required this.displayName,
    required this.clinicName,
    required this.email,
  });

  final String displayName;
  final String clinicName;
  final String email;
}

enum AuthFailure {
  wrongCredentials,
  lockedOut,
  deactivated,
  unreachable,
  wrongRole,
}

class AuthException implements Exception {
  const AuthException(this.failure, {this.retryInMinutes = 0});

  final AuthFailure failure;
  final int retryInMinutes;
}

class AuthRepository {
  const AuthRepository(this._api);

  final ApiClient _api;

  static const _roles = {'health_worker', 'clinic_admin'};

  Future<Session> login(String email, String password) async {
    final Map<String, dynamic> data;
    try {
      data = await _api.login(email.trim().toLowerCase(), password);
    } on ApiUnreachableException {
      throw const AuthException(AuthFailure.unreachable);
    } on ApiException catch (e) {
      switch (e.code) {
        case 'ACCOUNT_LOCKED_OUT' || 'RATE_LIMITED':
          throw AuthException(
            AuthFailure.lockedOut,
            retryInMinutes: max(1, e.retryAfterMinutes),
          );
        case 'ACCOUNT_DEACTIVATED':
          throw const AuthException(AuthFailure.deactivated);
        case 'INVALID_CREDENTIALS':
          throw const AuthException(AuthFailure.wrongCredentials);
        default:
          rethrow;
      }
    }
    final user = data['user'] as Map<String, dynamic>;
    if (!_roles.contains(user['role'])) {
      await _api.logout();
      throw const AuthException(AuthFailure.wrongRole);
    }
    final clinic = user['clinic'] as Map<String, dynamic>?;
    return Session(
      displayName: user['displayName'] as String,
      clinicName: clinic?['name'] as String? ?? '',
      email: user['email'] as String,
    );
  }

  Future<void> logout() => _api.logout();

  Future<void> changePassword(String current, String next) =>
      _api.changePassword(current, next);
}
