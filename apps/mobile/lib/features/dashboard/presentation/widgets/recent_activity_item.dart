import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/models/dashboard_stats.dart';

class RecentActivityItem extends StatelessWidget {
  final RecentActivity activity;

  const RecentActivityItem({super.key, required this.activity});

  IconData get _icon {
    switch (activity.type) {
      case 'invoice_created':
        return Icons.receipt_long_outlined;
      case 'invoice_paid':
        return Icons.check_circle_outline;
      case 'customer_created':
        return Icons.person_add_outlined;
      default:
        return Icons.info_outline;
    }
  }

  Color get _color {
    switch (activity.type) {
      case 'invoice_paid':
        return AppColors.success;
      case 'invoice_created':
        return AppColors.primary;
      case 'customer_created':
        return AppColors.info;
      default:
        return AppColors.textMutedDark;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.borderDark),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(_icon, color: _color, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  AppFormatters.formatRelativeDate(activity.createdAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (activity.amount != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Text(
              AppFormatters.formatXOFCompact(activity.amount!),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: _color,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
