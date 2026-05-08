import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../domain/models/quote_model.dart';

class QuoteStatusBadge extends StatelessWidget {
  final QuoteStatus status;

  const QuoteStatusBadge({super.key, required this.status});

  Color get _color {
    switch (status) {
      case QuoteStatus.accepted:
        return AppColors.statusPaid;
      case QuoteStatus.sent:
        return AppColors.statusSent;
      case QuoteStatus.rejected:
      case QuoteStatus.expired:
        return AppColors.statusOverdue;
      case QuoteStatus.draft:
        return AppColors.statusDraft;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        border: Border.all(color: _color.withOpacity(0.4)),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: _color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
