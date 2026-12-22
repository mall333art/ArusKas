import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/finance_controller.dart';
import '../routes/app_routes.dart';
import '../services/connectivity_service.dart';
import '../theme/app_theme.dart';
import 'widgets/shared_widgets.dart';

class ProfileView extends GetView<FinanceController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final connectivity = Get.find<ConnectivityService>();

    return Obx(() {
      final user = auth.currentUser.value;
      final isOnline = connectivity.isOnline.value;
      final pendingCount = controller.pendingSyncCount;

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
                                'Mode Tamu (Lokal)',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                'Data tersimpan aman di SQLite perangkat',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Masuk dengan Email atau Google kapan saja untuk menggabungkan catatan lokal dan menyinkronkannya ke Cloud Firestore.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () {
                        auth.clearFormErrors();
                        Get.toNamed(Routes.login);
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Masuk atau Daftar Akun'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed:
                          auth.isLoading.value ? null : auth.signInWithGoogle,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      icon: const Icon(Icons.account_circle_outlined),
                      label: const Text('Masuk Cepat dengan Google'),
                    ),
                  ],
                ),
              ),
            )
          else ...[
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
                            auth.displayName,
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
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.cloud_sync_rounded,
                          color: AppTheme.emeraldPrimary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Sinkronisasi Cloud Firestore',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                pendingCount == 0
                                    ? (controller.lastSyncMessage.value ??
                                        'Semua data lokal telah tersinkron')
                                    : '$pendingCount perubahan menunggu sinkronisasi',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonalIcon(
                      onPressed: controller.isSyncing.value
                          ? null
                          : () => controller.syncWithFirestore(),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                      ),
                      icon: controller.isSyncing.value
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync_rounded),
                      label: Text(
                        controller.isSyncing.value
                            ? 'Menyinkronkan…'
                            : 'Sinkronkan Sekarang',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  SwitchListTile(
                    value: controller.reminderEnabled.value,
                    onChanged: controller.toggleDailyReminder,
                    secondary: const Icon(
                      Icons.notifications_active_rounded,
                      color: AppTheme.emeraldPrimary,
                    ),
                    title: const Text(
                      'Pengingat Catat Harian',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      controller.reminderEnabled.value
                          ? 'Aktif setiap hari pukul ${controller.formattedReminderTime}'
                          : 'Ingatkan saya setiap hari agar tidak lupa mencatat',
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.schedule_rounded),
                    title: const Text('Jam Pengingat'),
                    subtitle: Text(controller.formattedReminderTime),
                    trailing: const Text('Ubah'),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: controller.reminderHour.value,
                          minute: controller.reminderMinute.value,
                        ),
                      );
                      if (picked != null) {
                        await controller.updateReminderTime(picked);
                      }
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: OutlinedButton.icon(
                      onPressed: controller.sendTestNotification,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      icon: const Icon(Icons.notifications_outlined),
                      label: const Text('Kirim Notifikasi Uji Coba'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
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
                          '${controller.allTransactions.length}',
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
                          '${controller.totalReceiptsCount}',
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
              onPressed: () => _confirmSignOut(auth),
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
    });
  }

  void _confirmSignOut(AuthController auth) {
    Get.dialog(
      AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Anda akan kembali ke halaman Login. Data yang telah tersinkron di Cloud Firestore tetap aman untuk sesi berikutnya.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              Get.back();
              await auth.signOut();
            },
            child: const Text(
              'Keluar',
              style: TextStyle(color: AppTheme.expenseCoral),
            ),
          ),
        ],
      ),
    );
  }
}
