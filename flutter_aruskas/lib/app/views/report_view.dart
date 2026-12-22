import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/finance_controller.dart';
import '../models/transaction_model.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import 'widgets/shared_widgets.dart';

class ReportView extends GetView<FinanceController> {
  const ReportView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final monthly = controller.monthlyTransactions;
      final points = controller.dailyCashflow;
      final incomeCategories = controller.incomeByCategory;
      final expenseCategories = controller.expenseByCategory;

      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Text(
            'Laporan Keuangan',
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
          Builder(
            builder: (btnContext) => FilledButton.icon(
              onPressed: () => controller.exportAndShareCsv(btnContext),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              icon: const Icon(Icons.file_download_rounded),
              label: const Text('Ekspor & Bagikan CSV'),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Pemasukan',
                  value:
                      FormatUtils.formatRupiahCompact(controller.totalIncome),
                  color: AppTheme.emeraldPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  label: 'Pengeluaran',
                  value:
                      FormatUtils.formatRupiahCompact(controller.totalExpense),
                  color: AppTheme.expenseCoral,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  label: 'Selisih',
                  value: FormatUtils.formatRupiahCompact(controller.netBalance),
                  color: controller.netBalance >= 0
                      ? AppTheme.emeraldPrimary
                      : AppTheme.expenseCoral,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (monthly.isEmpty)
            const EmptyStateCard(
              icon: Icons.bar_chart_rounded,
              title: 'Belum ada grafik bulan ini',
              description:
                  'Catat pemasukan atau pindai nota pengeluaran pada bulan ini untuk melihat visualisasi arus kas.',
            )
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Arus Kas Harian',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const _LegendChip(
                          label: 'Masuk',
                          color: AppTheme.emeraldPrimary,
                        ),
                        const SizedBox(width: 10),
                        const _LegendChip(
                          label: 'Keluar',
                          color: AppTheme.expenseCoral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 190,
                      child: BarChart(
                        BarChartData(
                          barTouchData: BarTouchData(enabled: true),
                          gridData: const FlGridData(show: true),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (val, _) {
                                  final day = val.toInt();
                                  if (day == 1 ||
                                      day == 15 ||
                                      day == points.length) {
                                    return Text(
                                      '$day',
                                      style: const TextStyle(fontSize: 10),
                                    );
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),
                            ),
                          ),
                          barGroups: points
                              .map(
                                (p) => BarChartGroupData(
                                  x: p.day,
                                  barRods: [
                                    BarChartRodData(
                                      toY: p.income.toDouble(),
                                      color: AppTheme.emeraldPrimary,
                                      width: 4,
                                    ),
                                    BarChartRodData(
                                      toY: p.expense.toDouble(),
                                      color: AppTheme.expenseCoral,
                                      width: 4,
                                    ),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (incomeCategories.isNotEmpty) ...[
              const SizedBox(height: 14),
              _CategoryPieCard(
                title: 'Pemasukan per Kategori',
                type: TransactionType.income,
                totalAmount: controller.totalIncome,
                accentColor: AppTheme.emeraldPrimary,
                categories: incomeCategories,
              ),
            ],
            if (expenseCategories.isNotEmpty) ...[
              const SizedBox(height: 14),
              _CategoryPieCard(
                title: 'Pengeluaran per Kategori',
                type: TransactionType.expense,
                totalAmount: controller.totalExpense,
                accentColor: AppTheme.expenseCoral,
                categories: expenseCategories,
              ),
            ],
          ],
        ],
      );
    });
  }
}

class _CategoryPieCard extends StatelessWidget {
  const _CategoryPieCard({
    required this.title,
    required this.type,
    required this.totalAmount,
    required this.accentColor,
    required this.categories,
  });

  final String title;
  final TransactionType type;
  final int totalAmount;
  final Color accentColor;
  final List<CategorySummary> categories;

  static const Map<String, Color> _incomeColors = {
    'Gaji': Color(0xFF0D6E52),
    'Uang Saku': Color(0xFF008B8B),
    'Freelance': Color(0xFF2B6CB0),
    'Bonus': Color(0xFF2F855A),
    'Lainnya': Color(0xFF546E7A),
  };

  static const Map<String, Color> _expenseColors = {
    'Makan & Minum': Color(0xFFC84B31),
    'Transportasi': Color(0xFFD9822B),
    'Belanja': Color(0xFF6B46C1),
    'Tagihan & Kos': Color(0xFF2B6CB0),
    'Pulsa & Kuota': Color(0xFF3949AB),
    'Hiburan': Color(0xFFC2185B),
    'Kesehatan': Color(0xFFB71C1C),
    'Lainnya': Color(0xFF8D6E63),
  };

  static const List<Color> _incomeFallback = [
    Color(0xFF0D6E52),
    Color(0xFF008B8B),
    Color(0xFF2B6CB0),
    Color(0xFF2F855A),
    Color(0xFF546E7A),
  ];

  static const List<Color> _expenseFallback = [
    Color(0xFFC84B31),
    Color(0xFFD9822B),
    Color(0xFF6B46C1),
    Color(0xFF2B6CB0),
    Color(0xFFC2185B),
    Color(0xFF3949AB),
    Color(0xFF8D6E63),
  ];

  Color _colorFor(String category, int index) {
    if (type == TransactionType.income) {
      return _incomeColors[category] ??
          _incomeFallback[index % _incomeFallback.length];
    }
    return _expenseColors[category] ??
        _expenseFallback[index % _expenseFallback.length];
  }

  String _formatPercent(double percentage) {
    final pct = percentage * 100;
    if (pct > 0 && pct < 1) return '<1%';
    return '${pct.round()}%';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withAlpha(28),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    FormatUtils.formatRupiah(totalAmount),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 180,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 42,
                  sections: List.generate(categories.length, (idx) {
                    final item = categories[idx];
                    final color = _colorFor(item.category, idx);
                    final pct = item.percentage * 100;
                    return PieChartSectionData(
                      color: color,
                      value: item.totalAmount.toDouble(),
                      title: pct >= 5 ? _formatPercent(item.percentage) : '',
                      radius: 44,
                      titleStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ...List.generate(categories.length, (idx) {
              final item = categories[idx];
              final color = _colorFor(item.category, idx);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      ArusKasCategories.iconFor(item.category),
                      size: 16,
                      color: color,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      _formatPercent(item.percentage),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      FormatUtils.formatRupiah(item.totalAmount),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
