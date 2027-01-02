import 'dart:async';

import 'package:flutter/widgets.dart';

import 'data/api_client.dart';
import 'data/auth_repository.dart';
import 'data/local_store.dart';
import 'data/patient_repository.dart';
import 'l10n/strings.dart';

class AppController extends ChangeNotifier {
  AppController({
    required ApiClient api,
    required this._store,
    this.lockAfter = const Duration(minutes: 1),
  }) : _api = api,
       _auth = AuthRepository(api),
       patients = PatientRepository(api) {
    api.onSessionEnd = (why) {
      _sessionEnd = why;
      notifyListeners();
    };
  }

  final ApiClient _api;
  final LocalStore _store;
  final AuthRepository _auth;
  final PatientRepository patients;
  final Duration lockAfter;

  static const _checkOnline = Duration(seconds: 30);
  static const _checkOffline = Duration(seconds: 5);

  Session? _session;
  SessionEnd? _sessionEnd;
  bool _online = true;
  String? _pinHash;
  bool _locked = false;
  DateTime? _pausedAt;
  Timer? _timer;
  Future<void>? _checking;
  bool _disposed = false;

  S get strings => const S();
  Session? get session => _session;
  SessionEnd? get sessionEnd => _session == null ? null : _sessionEnd;
  bool get online => _online;
  bool get appLockEnabled => _pinHash != null;
  bool get locked => _locked && _session != null;

  Future<void> start() async {
    _pinHash = await _store.read(StoreKeys.appLockPin);
    unawaited(checkConnection());
  }

  Future<void> checkConnection() => _checking ??= () async {
    _timer?.cancel();
    try {
      final reachable = await _api.checkHealth();
      if (_disposed) return;
      if (_online != reachable) {
        _online = reachable;
        notifyListeners();
      }
      _timer = Timer(_online ? _checkOnline : _checkOffline, checkConnection);
    } finally {
      _checking = null;
    }
  }();

  Future<void> login(String email, String password) async {
    await checkConnection();
    _session = await _auth.login(email, password);
    _sessionEnd = null;
    notifyListeners();
  }

  Future<void> logout() async {
    _session = null;
    _sessionEnd = null;
    _locked = false;
    notifyListeners();
    await _auth.logout();
  }

  Future<void> changePassword(String current, String next) =>
      _auth.changePassword(current, next);

  Future<void> enableAppLock(String pin) async {
    _pinHash = stretchedHash(randomSalt(), pin);
    notifyListeners();
    await _store.write(StoreKeys.appLockPin, _pinHash);
  }

  Future<void> disableAppLock() async {
    _pinHash = null;
    _locked = false;
    notifyListeners();
    await _store.write(StoreKeys.appLockPin, null);
  }

  bool unlock(String pin) {
    final hash = _pinHash;
    if (hash == null || !matchesStretchedHash(hash, pin)) return false;
    _locked = false;
    notifyListeners();
    return true;
  }

  void appPaused() => _pausedAt = DateTime.now();

  void appResumed() {
    final pausedAt = _pausedAt;
    _pausedAt = null;
    unawaited(checkConnection());
    if (appLockEnabled &&
        _session != null &&
        pausedAt != null &&
        DateTime.now().difference(pausedAt) >= lockAfter) {
      _locked = true;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _api.close();
    patients.dispose();
    super.dispose();
  }
}

class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
