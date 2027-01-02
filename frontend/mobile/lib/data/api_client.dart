import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../format.dart';
import 'local_store.dart';

class ApiException implements Exception {
  const ApiException(
    this.statusCode,
    this.code,
    this.message, {
    this.retryAfterMinutes = 0,
  });

  final int statusCode;
  final String code;
  final String message;
  final int retryAfterMinutes;

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

class ApiUnreachableException implements Exception {
  const ApiUnreachableException(this.cause);

  final Object cause;

  @override
  String toString() => 'Server unreachable: $cause';
}

enum SessionEnd { expired, elsewhere }

class ApiClient {
  ApiClient({required this._store, String? baseUrl})
    : baseUrl = baseUrl ?? candidateUrls.first;

  static List<String> get candidateUrls {
    const configured = String.fromEnvironment('API_BASE_URL');
    if (configured.isNotEmpty) return [configured];
    const lan = String.fromEnvironment('DEV_LAN_API_URL');
    return [
      'http://127.0.0.1:8000/api/v1',
      if (lan.isNotEmpty) lan,
      'http://10.0.2.2:8000/api/v1',
    ];
  }

  static const _timeout = Duration(seconds: 20);

  String baseUrl;
  final LocalStore _store;
  final _client = http.Client();

  String? _accessToken;
  String? _refreshToken;
  Future<String>? _deviceId;
  Future<bool>? _refreshing;

  void Function(SessionEnd why)? onSessionEnd;

  Future<String> _device() => _deviceId ??= () async {
    final saved = await _store.read(StoreKeys.deviceId);
    if (saved != null) return saved;
    final id = newId();
    await _store.write(StoreKeys.deviceId, id);
    return id;
  }();

  void _keepTokens(Map<String, dynamic> data) {
    final tokens = data['tokens'] as Map<String, dynamic>;
    _accessToken = tokens['accessToken'] as String;
    _refreshToken = tokens['refreshToken'] as String;
  }

  void _forgetTokens() {
    _accessToken = null;
    _refreshToken = null;
  }

  Future<http.Response> _send(
    String method,
    String path,
    Object? body,
    Map<String, String>? query,
  ) async {
    final request =
        http.Request(
            method,
            Uri.parse('$baseUrl$path').replace(queryParameters: query),
          )
          ..headers.addAll({
            'Accept': 'application/json',
            'X-Client-Platform': 'android',
            'X-Client-Version': '1.0.0',
            'X-Device-ID': await _device(),
            if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
          });
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
      request.headers['X-Content-SHA256'] = sha256
          .convert(request.bodyBytes)
          .toString();
    }
    try {
      final streamed = await _client.send(request).timeout(_timeout);
      return await http.Response.fromStream(streamed).timeout(_timeout);
    } on IOException catch (e) {
      throw ApiUnreachableException(e);
    } on TimeoutException catch (e) {
      throw ApiUnreachableException(e);
    } on http.ClientException catch (e) {
      throw ApiUnreachableException(e);
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    final checksum = response.headers['x-content-sha256'];
    if (checksum != null &&
        checksum != sha256.convert(response.bodyBytes).toString()) {
      throw const ApiException(
        0,
        'CHECKSUM_MISMATCH',
        'The reply was damaged on the way. Try again.',
      );
    }
    final ok = response.statusCode >= 200 && response.statusCode < 300;
    if (ok && response.bodyBytes.isEmpty) return {};
    Map<String, dynamic>? body;
    try {
      body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      body = null;
    }
    if (ok && body?['success'] == true) return body!;
    final error = body?['error'] as Map<String, dynamic>?;
    final details = [
      for (final detail in error?['details'] as List<dynamic>? ?? const [])
        '${(detail as Map<String, dynamic>)['field']}: ${detail['issue']}',
    ];
    throw ApiException(
      response.statusCode,
      error?['code'] as String? ?? 'HTTP_${response.statusCode}',
      [
        error?['message'] as String? ?? 'The server returned an error.',
        ...details,
      ].join('\n'),
      retryAfterMinutes: (error?['retryAfterMinutes'] as num?)?.toInt() ?? 0,
    );
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    bool signedIn = true,
  }) async {
    final used = _accessToken;
    var response = await _send(method, path, body, query);
    if (signedIn && response.statusCode == 401 && _refreshToken != null) {
      if (_accessToken != used || await _refresh()) {
        response = await _send(method, path, body, query);
      }
    }
    return _decode(response);
  }

  Future<Map<String, dynamic>> json(
    String method,
    String path, {
    Object? body,
    bool signedIn = true,
  }) async =>
      (await request(method, path, body: body, signedIn: signedIn))['data']
          as Map<String, dynamic>? ??
      {};

  Future<bool> _refresh() => _refreshing ??= () async {
    final used = _refreshToken;
    try {
      final data = await json(
        'POST',
        '/auth/refresh',
        body: {'refreshToken': used},
        signedIn: false,
      );
      if (_refreshToken == used) _keepTokens(data);
      return _refreshToken != null;
    } on ApiException catch (e) {
      if (_refreshToken != used) return _refreshToken != null;
      if (e.statusCode != 401 && e.statusCode != 403) rethrow;
      _forgetTokens();
      onSessionEnd?.call(
        e.code == 'SIGNED_IN_ELSEWHERE'
            ? SessionEnd.elsewhere
            : SessionEnd.expired,
      );
      return false;
    } finally {
      _refreshing = null;
    }
  }();

  Future<bool> checkHealth() async {
    if (await _healthy(baseUrl)) return true;
    final last = await _store.read(StoreKeys.lastApiUrl);
    final urls = candidateUrls;
    for (final url in {if (urls.contains(last)) last!, ...urls}) {
      if (url == baseUrl || !await _healthy(url)) continue;
      baseUrl = url;
      await _store.write(StoreKeys.lastApiUrl, url);
      return true;
    }
    return false;
  }

  Future<bool> _healthy(String url) async {
    try {
      final response = await _client
          .get(Uri.parse('$url/health'))
          .timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final data = await json(
      'POST',
      '/auth/login',
      body: {
        'email': email,
        'password': password,
        'deviceId': await _device(),
        'clientPlatform': 'android',
      },
      signedIn: false,
    );
    _keepTokens(data);
    return data;
  }

  Future<void> logout() async {
    final token = _refreshToken;
    _forgetTokens();
    if (token == null) return;
    try {
      await request(
        'POST',
        '/auth/logout',
        body: {'refreshToken': token},
        signedIn: false,
      );
    } on ApiException {
      return;
    } on ApiUnreachableException {
      return;
    }
  }

  Future<void> changePassword(String current, String next) async => _keepTokens(
    await json(
      'POST',
      '/auth/change-password',
      body: {'currentPassword': current, 'newPassword': next},
    ),
  );

  void close() => _client.close();
}
