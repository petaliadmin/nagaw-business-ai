import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';

class InvoiceStatusPieChart extends StatelessWidget {
  final Map<String, int> breakdown;

  const InvoiceStatusPieChart({super.key, required this.breakdown});

  static const _statusColors = {
    'paid': AppColors.success,
    'sent': AppColors.info,
    'draft': AppColors.textMutedDark,
    'overdue': AppColors.error,
    'cancelled': AppColors.warning,
  };

  static const _statusLabels = {
    'paid': 'Payées',
    'sent': 'Envoyées',
    'draft': 'Brouillons',
    'overdue': 'En retard',
    'cancelled': 'Annulées',
  };

  @override
  Widget build(BuildContext context) {
    final total = breakdown.values.fold(0, (a, b) => a + b);
    if (total == 0) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color: AppColors.cardDark,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: AppColors.borderDark),
        ),
        child: const Center(
          child: Text('Aucune facture',
              style: TextStyle(color: AppColors.textMutedDark, fontSize: 13)),
        ),
      );
    }

    final sections = breakdown.entries
        .where((e) => e.value > 0)
        .map((e) {
          final pct = e.value / total * 100;
          return PieChartSectionData(
            value: e.value.toDouble(),
            color: _statusColors[e.key] ?? AppColors.textMutedDark,
            radius: 48,
            title: pct >= 8 ? '${pct.toStringAsFixed(0)}%' : '',
            titleStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          );
        })
        .toList();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.borderDark),
      ),
      child: Row(
        children: [
          SizedBox(
            height: 140,
            width: 140,
            child: PieChart(
              PieChartData(
                sections: sections,
                sectionsSpace: 2,
                centerSpaceRadius: 30,
                pieTouchData: PieTouchData(enabled: false),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: breakdown.entries
                  .where((e) => e.value > 0)
                  .map((e) => _Legend(
                        color: _statusColors[e.key] ?? AppColors.textMutedDark,
                        label: _statusLabels[e.key] ?? e.key,
                        count: e.value,
                        total: total,
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  final int count;
  final int total;

  const _Legend({
    required this.color,
    required this.label,
    required this.count,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondaryDark,
                fontSize: 12,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '$count',
            style: const TextStyle(
              color: AppColors.textPrimaryDark,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
