import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/finance_controller.dart';
import '../models/transaction_model.dart';
import '../routes/app_routes.dart';
import 'widgets/shared_widgets.dart';

class HistoryView extends GetView<FinanceController> {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final type = controller.typeFilter.value;
      final selectedCategory = controller.categoryFilter.value;
      final items = controller.filteredHistory;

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
            year: controller.selectedYear.value,
            month: controller.selectedMonth.value,
            onPrevious: () => controller.shiftMonth(-1),
            onNext: () => controller.shiftMonth(1),
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: controller.updateSearchQuery,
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
                onSelected: (_) => controller.updateTypeFilter(null),
                label: const Text('Semua'),
              ),
              FilterChip(
                selected: type == TransactionType.expense,
                onSelected: (_) =>
                    controller.updateTypeFilter(TransactionType.expense),
                label: const Text('Pengeluaran'),
              ),
              FilterChip(
                selected: type == TransactionType.income,
                onSelected: (_) =>
                    controller.updateTypeFilter(TransactionType.income),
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
                    onSelected: (_) => controller.updateCategoryFilter(null),
                    label: const Text('Semua Kategori'),
                  ),
                ),
                ...availableCategories.map(
                  (cat) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: selectedCategory == cat,
                      onSelected: (_) => controller.updateCategoryFilter(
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
                  onTap: () => Get.toNamed(
                    AppRoutes.transactionDetail,
                    arguments: tx,
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}
