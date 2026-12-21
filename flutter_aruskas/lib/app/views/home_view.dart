import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/finance_controller.dart';
import '../models/transaction_model.dart';
import '../services/connectivity_service.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import 'widgets/shared_widgets.dart';

class HomeView extends StatelessWidget {
  const HomeView({
    super.key,
    required this.financeController,
    required this.authController,
    required this.connectivityService,
    required this.onOpenForm,
    required this.onOpenDetail,
  });

  final FinanceController financeController;
  final AuthController authController;
  final ConnectivityService connectivityService;
  final Future<void> Function({bool openCamera}) onOpenForm;
  final Future<void> Function(TransactionModel tx) onOpenDetail;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        financeController,
        authController,
        connectivityService.isOnline,
      ]),
      builder: (context, _) {
        final monthly = financeController.monthlyTransactions;
        final recent = monthly.take(5).toList();

        return RefreshIndicator(
          onRefresh: financeController.loadTransactions,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ArusKas',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Halo, ${authController.displayName}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  ConnectivityStatusPill(
                    isOnline: connectivityService.isOnline.value,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              MonthSelectorHeader(
                year: financeController.selectedYear,
                month: financeController.selectedMonth,
                onPrevious: () => financeController.shiftMonth(-1),
                onNext: () => financeController.shiftMonth(1),
              ),
              const SizedBox(height: 14),
              _HeroBalanceCard(
                netBalance: financeController.netBalance,
                totalIncome: financeController.totalIncome,
                totalExpense: financeController.totalExpense,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => onOpenForm(openCamera: true),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      icon: const Icon(Icons.document_scanner_rounded),
                      label: const Text('Scan Nota'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => onOpenForm(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      icon: const Icon(Icons.edit_note_rounded),
                      label: const Text('Catat Manual'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Transaksi Terbaru',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (monthly.isNotEmpty)
                    TextButton(
                      onPressed: () => financeController.setTab(1),
                      child: const Text('Lihat Semua'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (financeController.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (financeController.errorMessage != null)
                EmptyStateCard(
                  icon: Icons.error_outline_rounded,
                  title: 'Gagal Memuat Data',
                  description: financeController.errorMessage!,
                  actionLabel: 'Coba Lagi',
                  onAction: financeController.loadTransactions,
                )
              else if (recent.isEmpty)
                EmptyStateCard(
                  icon: Icons.account_balance_wallet_rounded,
                  title: 'Belum ada catatan bulan ini',
                  description:
                      'Mulai dengan memindai struk belanja atau catat pemasukan dan pengeluaran secara manual.',
                  actionLabel: 'Catat Manual',
                  onAction: () => onOpenForm(),
                )
              else
                ...recent.map(
                  (tx) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TransactionRowCard(
                      transaction: tx,
                      onTap: () => onOpenDetail(tx),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroBalanceCard extends StatelessWidget {
  const _HeroBalanceCard({
    required this.netBalance,
    required this.totalIncome,
    required this.totalExpense,
  });

  final int netBalance;
  final int totalIncome;
  final int totalExpense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [AppTheme.emeraldPrimary, Color(0xFF148A68)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saldo Bersih Bulan Ini',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            FormatUtils.formatRupiah(netBalance),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  icon: Icons.arrow_downward_rounded,
                  label: 'Pemasukan',
                  amount: FormatUtils.formatRupiah(totalIncome),
                  badgeColor: AppTheme.emeraldContainer,
                  iconColor: AppTheme.onEmeraldContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  icon: Icons.arrow_upward_rounded,
                  label: 'Pengeluaran',
                  amount: FormatUtils.formatRupiah(totalExpense),
                  badgeColor: AppTheme.expenseContainer,
                  iconColor: AppTheme.onExpenseContainer,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.amount,
    required this.badgeColor,
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final String amount;
  final Color badgeColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: badgeColor,
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 11,
                  ),
                ),
                Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
