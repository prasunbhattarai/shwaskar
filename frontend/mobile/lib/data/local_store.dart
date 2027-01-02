import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';

String randomSalt() {
  final random = Random.secure();
  return base64Url.encode(List<int>.generate(16, (_) => random.nextInt(256)));
}

String stretchedHash(String salt, String secret, {int iterations = 20000}) {
  List<int> digest = utf8.encode('$salt\n$secret');
  for (var i = 0; i < iterations; i++) {
    digest = sha256.convert(digest).bytes;
  }
  return '$salt\$${base64Url.encode(digest)}';
}

bool matchesStretchedHash(String stored, String secret) =>
    stretchedHash(stored.split(r'$').first, secret) == stored;

abstract final class StoreKeys {
  static const deviceId = 'device.id';
  static const appLockPin = 'prefs.appLockPin';
  static const lastApiUrl = 'api.lastUrl';
}

class LocalStore {
  LocalStore(this._file);

  final File _file;
  Map<String, String>? _cache;
  Future<void> _saving = Future.value();

  Future<Map<String, String>> _values() async {
    if (_cache != null) return _cache!;
    var values = <String, String>{};
    try {
      if (await _file.exists()) {
        final decoded =
            jsonDecode(await _file.readAsString()) as Map<String, dynamic>;
        values = decoded.map((key, value) => MapEntry(key, '$value'));
      }
    } on FormatException {
      values = {};
    }
    return _cache ??= values;
  }

  Future<String?> read(String key) async => (await _values())[key];

  Future<void> write(String key, String? value) async {
    final values = await _values();
    if (values[key] == value) return;
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
    final content = jsonEncode(values);
    _saving = _saving.catchError((_) {}).then((_) => _save(content));
    await _saving;
  }

  Future<void> _save(String content) async {
    await _file.parent.create(recursive: true);
    final part = File('${_file.path}.tmp');
    await part.writeAsString(content, flush: true);
    await part.rename(_file.path);
  }
}
