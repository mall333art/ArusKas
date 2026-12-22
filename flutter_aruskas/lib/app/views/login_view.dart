import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../firebase_options.dart';
import '../controllers/auth_controller.dart';
import '../routes/app_routes.dart';
import '../services/connectivity_service.dart';
import '../theme/app_theme.dart';
import 'widgets/shared_widgets.dart';

class LoginView extends GetView<AuthController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityService>();
    final isFirebasePlatform = DefaultFirebaseOptions.isSupportedPlatform;

    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final isOnline = connectivity.isOnline.value;
          final loading = controller.isLoading.value;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ConnectivityStatusPill(isOnline: isOnline),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppTheme.emeraldContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 38,
                        color: AppTheme.emeraldPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'ArusKas',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Catat pemasukan, scan nota OCR offline, dan sinkronkan ke Cloud Firestore.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (!isFirebasePlatform) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE5C7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.desktop_windows_rounded,
                              color: Color(0xFF3E2000)),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Mode Linux Desktop: Firebase Auth & Google Sign-In aktif di target Android & Chrome. Gunakan Mode Tamu di bawah untuk pengujian SQLite lokal.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF3E2000),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  TextField(
                    controller: controller.emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email',
                      hintText: 'nama@email.com',
                      prefixIcon: const Icon(Icons.email_outlined),
                      errorText: controller.emailError.value,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller.passwordController,
                    obscureText: controller.obscurePassword.value,
                    decoration: InputDecoration(
                      labelText: 'Kata Sandi',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      errorText: controller.passwordError.value,
                      suffixIcon: IconButton(
                        onPressed: controller.togglePasswordVisibility,
                        icon: Icon(
                          controller.obscurePassword.value
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        tooltip: 'Tampilkan atau sembunyikan sandi',
                      ),
                    ),
                  ),
                  if (controller.authError.value != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.expenseContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppTheme.onExpenseContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              controller.authError.value!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.onExpenseContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: loading ? null : controller.signInWithEmail,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Masuk dengan Email'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: loading ? null : controller.signInWithGoogle,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    icon: const Icon(Icons.login_rounded),
                    label: const Text('Masuk dengan Google'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Belum punya akun?'),
                      TextButton(
                        onPressed: loading
                            ? null
                            : () {
                                controller.clearFormErrors();
                                Get.toNamed(Routes.register);
                              },
                        child: const Text('Daftar Sekarang'),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  OutlinedButton.icon(
                    onPressed: loading ? null : controller.continueAsGuest,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(Icons.offline_bolt_outlined),
                    label: const Text('Masuk sebagai Tamu (Offline Lokal)'),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
