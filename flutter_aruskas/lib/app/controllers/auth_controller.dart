import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../services/database_service.dart';

class AuthController extends ChangeNotifier {
  AuthController({
    required AuthService authService,
    required DatabaseService databaseService,
    required ConnectivityService connectivityService,
  })  : _authService = authService,
        _databaseService = databaseService,
        _connectivityService = connectivityService;

  final AuthService _authService;
  final DatabaseService _databaseService;
  final ConnectivityService _connectivityService;

  User? _currentUser;
  bool _isSigningIn = false;
  String? _authError;
  String? _statusMessage;
  StreamSubscription<User?>? _authSub;
  Future<void> Function({bool resetToHome})? _onSessionChanged;

  User? get currentUser => _currentUser;
  bool get isSigningIn => _isSigningIn;
  String? get authError => _authError;
  String? get statusMessage => _statusMessage;
  bool get isOnline => _connectivityService.isOnline.value;

  String get activeUserId =>
      _currentUser?.uid ?? DatabaseService.localGuestUserId;

  String get displayName {
    final user = _currentUser;
    if (user == null) return 'Pengguna';
    if ((user.displayName ?? '').trim().isNotEmpty) return user.displayName!;
    if ((user.email ?? '').trim().isNotEmpty) return user.email!;
    return 'Pengguna';
  }

  void attachSessionListener(
    Future<void> Function({bool resetToHome}) callback,
  ) {
    _onSessionChanged = callback;
  }

  void init() {
    _currentUser = _authService.currentUser;
    _authSub = _authService.authStateChanges().listen((user) async {
      final previousUid = _currentUser?.uid;
      _currentUser = user;
      notifyListeners();

      if (user != null && user.uid != previousUid) {
        final migrated = await _databaseService.migrateGuestTransactionsToUser(
          user.uid,
        );
        if (migrated > 0) {
          _statusMessage = '$migrated catatan lokal digabungkan ke akun Google Anda.';
          notifyListeners();
        }
        await _onSessionChanged?.call(resetToHome: false);
      } else if (user == null && previousUid != null) {
        await _onSessionChanged?.call(resetToHome: true);
      }
    });
  }

  void clearStatusMessage() {
    if (_statusMessage != null) {
      _statusMessage = null;
      notifyListeners();
    }
  }

  Future<void> signInWithGoogle() async {
    _authError = null;
    if (!_connectivityService.isOnline.value) {
      _authError =
          'Perangkat sedang offline. Sambungkan internet untuk login dengan Google.';
      notifyListeners();
      return;
    }

    _isSigningIn = true;
    notifyListeners();
    try {
      await _authService.signInWithGoogle();
    } catch (e) {
      _authError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isSigningIn = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _currentUser = null;
    _authError = null;
    notifyListeners();
    await _onSessionChanged?.call(resetToHome: true);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
