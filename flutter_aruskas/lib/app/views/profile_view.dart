import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/finance_controller.dart';
import '../services/connectivity_service.dart';
import '../theme/app_theme.dart';
import 'widgets/shared_widgets.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({
    super.key,
    required this.financeController,
    required this.authController,
    required this.connectivityService,
  });

  final FinanceController financeController;
  final AuthController authController;
  final ConnectivityService connectivityService;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        financeController,
        authController,
        connectivityService.isOnline,
      ]),
      builder: (context, _) {
        final user = authController.currentUser;
        final isOnline = connectivityService.isOnline.value;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Akun & Pengaturan',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                ConnectivityStatusPill(isOnline: isOnline),
              ],
            ),
            const SizedBox(height: 16),
            if (user == null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor:
                                Theme.of(context).colorScheme.secondaryContainer,
                            child: const Icon(
                              Icons.person_outline_rounded,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mode Lokal (Tanpa Login)',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  'Login bersifat opsional',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Anda sedang menggunakan ArusKas secara offline tanpa akun. Masuk dengan Google kapan saja saat online—catatan lokal Anda akan otomatis digabungkan.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (!isOnline) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFE5C7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.wifi_off_rounded,
                                color: Color(0xFF3E2000),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Sedang offline. Sambungkan internet hanya jika ingin menautkan akun Google.',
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
                      if (authController.authError != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.expenseContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            authController.authError!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.onExpenseContainer,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: authController.isSigningIn
                            ? null
                            : authController.signInWithGoogle,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                        ),
                        icon: authController.isSigningIn
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.login_rounded),
                        label: const Text('Masuk dengan Google'),
                      ),
                    ],
                  ),
                ),
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppTheme.emeraldContainer,
                        backgroundImage: user.photoURL != null
                            ? NetworkImage(user.photoURL!)
                            : null,
                        child: user.photoURL == null
                            ? const Icon(
                                Icons.person_rounded,
                                size: 28,
                                color: AppTheme.onEmeraldContainer,
                              )
                            : null,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              authController.displayName,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              user.email ?? '',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Card(
              color: AppTheme.emeraldContainer.withValues(alpha: 0.55),
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      color: AppTheme.emeraldPrimary,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Akses Offline Prioritas',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Seluruh catatan transaksi, bukti nota, grafik, dan ekspor CSV tersimpan aman di perangkat dan tetap bekerja penuh tanpa koneksi internet.',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.storage_rounded,
                            color: AppTheme.emeraldPrimary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${financeController.allTransactions.length}',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const Text('Transaksi Lokal'),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.receipt_long_rounded,
                            color: AppTheme.emeraldPrimary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${financeController.totalReceiptsCount}',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const Text('Foto Nota Tersimpan'),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (user != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _confirmSignOut(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.expenseCoral,
                  minimumSize: const Size.fromHeight(50),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Keluar dari Akun'),
              ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari Akun Google?'),
        content: const Text(
          'Aplikasi akan otomatis kembali ke mode lokal tanpa login di Beranda. Data akun Google Anda tetap tersimpan aman hingga Anda masuk kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Keluar dari Akun',
              style: TextStyle(color: AppTheme.expenseCoral),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await authController.signOut();
    }
  }
}
