import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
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

  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  final Rxn<User> currentUser = Rxn<User>();
  final RxBool isLoading = false.obs;
  final RxBool obscurePassword = true.obs;
  final RxnString authError = RxnString();
  final RxnString nameError = RxnString();
  final RxnString emailError = RxnString();
  final RxnString passwordError = RxnString();
  final RxnString confirmPasswordError = RxnString();

  StreamSubscription<User?>? _authSub;

  String get activeUserId =>
      currentUser.value?.uid ?? DatabaseService.localGuestUserId;

  bool get isGuest => currentUser.value == null;

  String get displayName {
    final user = currentUser.value;
    if (user == null) return 'Tamu (Lokal)';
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
        await _handleAuthenticatedUser(user);
      } else if (user == null && previousUid != null) {
        if (Get.isRegistered<FinanceController>()) {
          await Get.find<FinanceController>().loadTransactions();
        }
      }
    });
  }

  void togglePasswordVisibility() {
    obscurePassword.value = !obscurePassword.value;
  }

  void clearFormErrors() {
    authError.value = null;
    nameError.value = null;
    emailError.value = null;
    passwordError.value = null;
    confirmPasswordError.value = null;
  }

  Future<void> _handleAuthenticatedUser(User user) async {
    await _authService.setGuestMode(false);
    final migrated = await _databaseService.migrateGuestTransactionsToUser(
      user.uid,
    );
    if (Get.isRegistered<FinanceController>()) {
      final finance = Get.find<FinanceController>();
      await finance.loadTransactions();
      await finance.syncWithFirestore(showFeedback: false);
    }
    if (migrated > 0) {
      Get.snackbar(
        'Catatan Digabungkan',
        '$migrated catatan lokal digabungkan ke akun Anda.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  bool _validateLoginFields() {
    clearFormErrors();
    var valid = true;
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || !GetUtils.isEmail(email)) {
      emailError.value = 'Masukkan alamat email yang valid.';
      valid = false;
    }
    if (password.length < 6) {
      passwordError.value = 'Kata sandi minimal 6 karakter.';
      valid = false;
    }
    return valid;
  }

  bool _validateRegisterFields() {
    clearFormErrors();
    var valid = true;
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirm = confirmPasswordController.text;

    if (name.length < 2) {
      nameError.value = 'Nama lengkap minimal 2 karakter.';
      valid = false;
    }
    if (email.isEmpty || !GetUtils.isEmail(email)) {
      emailError.value = 'Masukkan alamat email yang valid.';
      valid = false;
    }
    if (password.length < 6) {
      passwordError.value = 'Kata sandi minimal 6 karakter.';
      valid = false;
    }
    if (confirm != password) {
      confirmPasswordError.value = 'Konfirmasi kata sandi tidak cocok.';
      valid = false;
    }
    return valid;
  }

  Future<void> signInWithEmail() async {
    if (!_validateLoginFields()) return;
    if (!isOnline) {
      authError.value =
          'Perangkat sedang offline. Sambungkan internet untuk masuk atau pilih Mode Tamu.';
      return;
    }

    isLoading.value = true;
    authError.value = null;
    try {
      final credential = await _authService.signInWithEmail(
        email: emailController.text,
        password: passwordController.text,
      );
      if (credential.user != null) {
        await _handleAuthenticatedUser(credential.user!);
      }
      passwordController.clear();
      Get.offAllNamed(Routes.shell);
    } catch (e) {
      authError.value = e.toString().replaceFirst('Bad state: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> registerWithEmail() async {
    if (!_validateRegisterFields()) return;
    if (!isOnline) {
      authError.value =
          'Perangkat sedang offline. Sambungkan internet untuk mendaftar akun.';
      return;
    }

    isLoading.value = true;
    authError.value = null;
    try {
      final credential = await _authService.registerWithEmail(
        name: nameController.text,
        email: emailController.text,
        password: passwordController.text,
      );
      if (credential.user != null) {
        await _handleAuthenticatedUser(credential.user!);
      }
      passwordController.clear();
      confirmPasswordController.clear();
      Get.offAllNamed(Routes.shell);
      Get.snackbar(
        'Akun Terdaftar',
        'Selamat datang di ArusKas! Data Anda siap disinkronkan.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      authError.value = e.toString().replaceFirst('Bad state: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signInWithGoogle() async {
    authError.value = null;
    if (!isOnline) {
      authError.value =
          'Perangkat sedang offline. Sambungkan internet untuk masuk dengan Google.';
      return;
    }

    isLoading.value = true;
    try {
      final credential = await _authService.signInWithGoogle();
      final user = credential?.user;
      if (user != null) {
        await _handleAuthenticatedUser(user);
        if (Get.currentRoute == Routes.login ||
            Get.currentRoute == Routes.register) {
          Get.offAllNamed(Routes.shell);
        }
      }
    } catch (e) {
      authError.value = e.toString().replaceFirst('Bad state: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> continueAsGuest() async {
    clearFormErrors();
    await _authService.setGuestMode(true);
    Get.offAllNamed(Routes.shell);
  }

  Future<void> signOut() async {
    await _authService.signOut();
    currentUser.value = null;
    clearFormErrors();
    if (Get.isRegistered<FinanceController>()) {
      final finance = Get.find<FinanceController>();
      finance.setTab(0);
      await finance.loadTransactions();
    }
    Get.offAllNamed(Routes.login);
  }

  @override
  void onClose() {
    _authSub?.cancel();
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}
