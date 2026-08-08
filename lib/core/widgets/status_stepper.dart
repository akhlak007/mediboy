import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../../features/orders/domain/models/order_model.dart';

class StatusStepper extends StatelessWidget {
  final OrderStatus currentStatus;

  const StatusStepper({super.key, required this.currentStatus});

  int get _activeStepIndex {
    switch (currentStatus) {
      case OrderStatus.pending:
        return 0;
      case OrderStatus.confirmed:
        return 1;
      case OrderStatus.onTheWay:
        return 2;
      case OrderStatus.delivered:
        return 3;
      case OrderStatus.cancelled:
        return -1; // Branch override
      case OrderStatus.processing:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (currentStatus == OrderStatus.cancelled) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.spaceMd),
        decoration: BoxDecoration(
          color: AppColors.statusCancelledBg,
          borderRadius: AppRadius.borderLg,
          border: Border.all(
            color: AppColors.statusCancelledForeground.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.cancel,
              color: AppColors.statusCancelledForeground,
              size: 24,
            ),
            const SizedBox(width: AppSpacing.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order Cancelled',
                    style: AppTypography.h4.copyWith(
                      color: AppColors.statusCancelledForeground,
                    ),
                  ),
                  Text(
                    'This order has been cancelled.',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final steps = [
      {
        'number': '1',
        'label': 'Pending',
        'colorBg': AppColors.statusPendingBg,
        'colorFg': AppColors.statusPendingForeground,
      },
      {
        'number': '2',
        'label': 'Confirmed',
        'colorBg': AppColors.statusConfirmedBg,
        'colorFg': AppColors.statusConfirmedForeground,
      },
      {
        'number': '3',
        'label': 'On the Way',
        'colorBg': AppColors.statusOnTheWayBg,
        'colorFg': AppColors.statusOnTheWayForeground,
      },
      {
        'number': '4',
        'label': 'Delivered',
        'colorBg': AppColors.statusDeliveredBg,
        'colorFg': AppColors.statusDeliveredForeground,
      },
    ];

    return Column(
      children: [
        Row(
          children: List.generate(steps.length, (index) {
            final isPassed = index <= _activeStepIndex;
            final isCurrent = index == _activeStepIndex;
            final step = steps[index];

            final circleBg = isPassed
                ? (step['colorBg'] as Color)
                : AppColors.surfaceSecondary;
            final circleFg = isPassed
                ? (step['colorFg'] as Color)
                : AppColors.textMuted;

            return Expanded(
              child: Row(
                children: [
                  // Step Circle
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: circleBg,
                      shape: BoxShape.circle,
                      border: isCurrent
                          ? Border.all(color: circleFg, width: 2)
                          : null,
                    ),
                    child: Center(
                      child: isPassed && index < _activeStepIndex
                          ? Icon(Icons.check, size: 18, color: circleFg)
                          : Text(
                              step['number'] as String,
                              style: AppTypography.pillLabel.copyWith(
                                color: circleFg,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  // Connecting Line (except last item)
                  if (index < steps.length - 1)
                    Expanded(
                      child: Container(
                        height: 3,
                        color: index < _activeStepIndex
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: AppSpacing.spaceSm),
        // Step Labels
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(steps.length, (index) {
            final isPassed = index <= _activeStepIndex;
            final step = steps[index];
            final fg = isPassed
                ? (step['colorFg'] as Color)
                : AppColors.textMuted;

            return Expanded(
              child: Text(
                step['label'] as String,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(
                  color: fg,
                  fontWeight: isPassed ? FontWeight.w600 : FontWeight.w400,
                  fontSize: 10,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
