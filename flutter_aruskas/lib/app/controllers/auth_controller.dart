import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../services/database_service.dart';
import 'finance_controller.dart';

class AuthController extends GetxController {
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

  final Rxn<User> currentUser = Rxn<User>();
  final RxBool isSigningIn = false.obs;
  final RxnString authError = RxnString();

  StreamSubscription<User?>? _authSub;

  String get activeUserId =>
      currentUser.value?.uid ?? DatabaseService.localGuestUserId;

  String get displayName {
    final user = currentUser.value;
    if (user == null) return 'Pengguna';
    if ((user.displayName ?? '').trim().isNotEmpty) return user.displayName!;
    if ((user.email ?? '').trim().isNotEmpty) return user.email!;
    return 'Pengguna';
  }

  bool get isOnline => _connectivityService.isOnline.value;

  @override
  void onInit() {
    super.onInit();
    currentUser.value = _authService.currentUser;
    _authSub = _authService.authStateChanges().listen((user) async {
      final previousUid = currentUser.value?.uid;
      currentUser.value = user;
      if (user != null && user.uid != previousUid) {
        final migrated = await _databaseService.migrateGuestTransactionsToUser(user.uid);
        if (Get.isRegistered<FinanceController>()) {
          await Get.find<FinanceController>().loadTransactions();
        }
        if (migrated > 0) {
          Get.snackbar(
            'Catatan Digabungkan',
            '$migrated catatan lokal digabungkan ke akun Google Anda.',
            snackPosition: SnackPosition.BOTTOM,
          );
        }
      } else if (user == null && previousUid != null) {
        if (Get.isRegistered<FinanceController>()) {
          final finance = Get.find<FinanceController>();
          finance.setTab(0);
          await finance.loadTransactions();
        }
      }
    });
  }

  Future<void> signInWithGoogle() async {
    authError.value = null;
    if (!_connectivityService.isOnline.value) {
      authError.value =
          'Perangkat sedang offline. Sambungkan internet untuk login dengan Google.';
      return;
    }

    isSigningIn.value = true;
    try {
      await _authService.signInWithGoogle();
    } catch (e) {
      authError.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSigningIn.value = false;
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    if (Get.isRegistered<FinanceController>()) {
      final finance = Get.find<FinanceController>();
      finance.setTab(0);
      await finance.loadTransactions();
    }
  }

  @override
  void onClose() {
    _authSub?.cancel();
    super.onClose();
  }
}
