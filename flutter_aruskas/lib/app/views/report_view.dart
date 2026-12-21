import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../controllers/finance_controller.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import 'widgets/shared_widgets.dart';

class ReportView extends StatelessWidget {
  const ReportView({
    super.key,
    required this.financeController,
  });

  final FinanceController financeController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: financeController,
      builder: (context, _) {
        final monthly = financeController.monthlyTransactions;
        final points = financeController.dailyCashflow;
        final categories = financeController.expenseByCategory;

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
              year: financeController.selectedYear,
              month: financeController.selectedMonth,
              onPrevious: () => financeController.shiftMonth(-1),
              onNext: () => financeController.shiftMonth(1),
            ),
            const SizedBox(height: 12),
            Builder(
              builder: (btnContext) => FilledButton.icon(
                onPressed: () async {
                  final error =
                      await financeController.exportAndShareCsv(btnContext);
                  if (error != null && btnContext.mounted) {
                    ScaffoldMessenger.of(btnContext).showSnackBar(
                      SnackBar(content: Text(error)),
                    );
                  }
                },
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
                    value: FormatUtils.formatRupiahCompact(
                      financeController.totalIncome,
                    ),
                    color: AppTheme.emeraldPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatCard(
                    label: 'Pengeluaran',
                    value: FormatUtils.formatRupiahCompact(
                      financeController.totalExpense,
                    ),
                    color: AppTheme.expenseCoral,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatCard(
                    label: 'Selisih',
                    value: FormatUtils.formatRupiahCompact(
                      financeController.netBalance,
                    ),
                    color: financeController.netBalance >= 0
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
                      Text(
                        'Arus Kas Harian',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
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
              if (categories.isNotEmpty) ...[
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengeluaran per Kategori',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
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
                                final color = AppTheme.chartPalette[
                                    idx % AppTheme.chartPalette.length];
                                return PieChartSectionData(
                                  color: color,
                                  value: item.totalAmount.toDouble(),
                                  title: '${(item.percentage * 100).round()}%',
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
                          final color = AppTheme
                              .chartPalette[idx % AppTheme.chartPalette.length];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(item.category)),
                                Text(
                                  '${(item.percentage * 100).round()}%',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  FormatUtils.formatRupiah(item.totalAmount),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ],
        );
      },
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
