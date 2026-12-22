import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../theme/app_theme.dart';

class RegisterView extends GetView<AuthController> {
  const RegisterView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Akun Baru'),
      ),
      body: SafeArea(
        child: Obx(() {
          final loading = controller.isLoading.value;

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Buat Akun ArusKas',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Data transaksi Anda akan tersimpan di perangkat dan disinkronkan ke Firestore.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: controller.nameController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Nama Lengkap',
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  errorText: controller.nameError.value,
                ),
              ),
              const SizedBox(height: 14),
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
                  labelText: 'Kata Sandi (min. 6 karakter)',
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
              const SizedBox(height: 14),
              TextField(
                controller: controller.confirmPasswordController,
                obscureText: controller.obscurePassword.value,
                decoration: InputDecoration(
                  labelText: 'Konfirmasi Kata Sandi',
                  prefixIcon: const Icon(Icons.lock_reset_rounded),
                  errorText: controller.confirmPasswordError.value,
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
                  child: Text(
                    controller.authError.value!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.onExpenseContainer,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              FilledButton(
                onPressed: loading ? null : controller.registerWithEmail,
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
                    : const Text('Daftar & Masuk'),
              ),
            ],
          );
        }),
      ),
    );
  }
}
