import 'package:flutter/material.dart';

import '../controllers/finance_controller.dart';
import '../models/transaction_model.dart';
import 'widgets/shared_widgets.dart';

class HistoryView extends StatelessWidget {
  const HistoryView({
    super.key,
    required this.financeController,
    required this.onOpenDetail,
  });

  final FinanceController financeController;
  final Future<void> Function(TransactionModel tx) onOpenDetail;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: financeController,
      builder: (context, _) {
        final type = financeController.typeFilter;
        final selectedCategory = financeController.categoryFilter;
        final items = financeController.filteredHistory;

        final availableCategories = switch (type) {
          TransactionType.expense => ArusKasCategories.expenseCategories,
          TransactionType.income => ArusKasCategories.incomeCategories,
          null => {
              ...ArusKasCategories.expenseCategories,
              ...ArusKasCategories.incomeCategories,
            }.toList(),
        };

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            Text(
              'Riwayat Transaksi',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            MonthSelectorHeader(
              year: financeController.selectedYear,
              month: financeController.selectedMonth,
              onPrevious: () => financeController.shiftMonth(-1),
              onNext: () => financeController.shiftMonth(1),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: financeController.updateSearchQuery,
              decoration: const InputDecoration(
                hintText: 'Cari merchant, kategori, atau catatan…',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  selected: type == null,
                  onSelected: (_) => financeController.updateTypeFilter(null),
                  label: const Text('Semua'),
                ),
                FilterChip(
                  selected: type == TransactionType.expense,
                  onSelected: (_) =>
                      financeController.updateTypeFilter(TransactionType.expense),
                  label: const Text('Pengeluaran'),
                ),
                FilterChip(
                  selected: type == TransactionType.income,
                  onSelected: (_) =>
                      financeController.updateTypeFilter(TransactionType.income),
                  label: const Text('Pemasukan'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: selectedCategory == null,
                      onSelected: (_) =>
                          financeController.updateCategoryFilter(null),
                      label: const Text('Semua Kategori'),
                    ),
                  ),
                  ...availableCategories.map(
                    (cat) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: selectedCategory == cat,
                        onSelected: (_) =>
                            financeController.updateCategoryFilter(
                          selectedCategory == cat ? null : cat,
                        ),
                        label: Text(cat),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const EmptyStateCard(
                icon: Icons.history_rounded,
                title: 'Tidak ada data ditemukan',
                description:
                    'Tidak ada transaksi yang cocok dengan filter atau kata kunci saat ini.',
              )
            else
              ...items.map(
                (tx) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TransactionRowCard(
                    transaction: tx,
                    onTap: () => onOpenDetail(tx),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
