import 'package:flutter/material.dart';

import '../../features/orders/domain/models/order_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

class StatusStepper extends StatelessWidget {
  final OrderStatus currentStatus;

  const StatusStepper({super.key, required this.currentStatus});

  static const _steps = [
    (OrderStatus.pending, 'Pending', AppColors.statusPendingForeground),
    (OrderStatus.confirmed, 'Confirmed', AppColors.statusConfirmedForeground),
    (
      OrderStatus.processing,
      'Processing',
      AppColors.statusProcessingForeground,
    ),
    (
      OrderStatus.onTheWay,
      'On way',
      AppColors.statusOnTheWayForeground,
    ),
    (OrderStatus.delivered, 'Delivered', AppColors.statusDeliveredForeground),
  ];

  int get _activeStepIndex {
    switch (currentStatus) {
      case OrderStatus.pending:
        return 0;
      case OrderStatus.confirmed:
        return 1;
      case OrderStatus.processing:
      case OrderStatus.packed:
      case OrderStatus.readyForPickup:
        return 2;
      case OrderStatus.shipped:
      case OrderStatus.outForDelivery:
      case OrderStatus.onTheWay:
        return 3;
      case OrderStatus.delivered:
        return 4;
      default:
        final idx = _steps.indexWhere((step) => step.$1 == currentStatus);
        return idx >= 0 ? idx : 0;
    }
  }

  bool get _isTerminalException => const {
    OrderStatus.cancelled,
    OrderStatus.returned,
    OrderStatus.refunded,
  }.contains(currentStatus);

  @override
  Widget build(BuildContext context) {
    if (_isTerminalException) return _TerminalStatus(status: currentStatus);

    final activeIndex = _activeStepIndex.clamp(0, _steps.length - 1);
    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth < 420
            ? 420.0
            : constraints.maxWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: contentWidth,
            child: Column(
              children: [
                Row(
                  children: List.generate(_steps.length, (index) {
                    final step = _steps[index];
                    final completed = index < activeIndex;
                    final active = index == activeIndex;
                    final reached = index <= activeIndex;
                    return Expanded(
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOutCubic,
                            width: active ? 38 : 32,
                            height: active ? 38 : 32,
                            decoration: BoxDecoration(
                              color: reached
                                  ? step.$3.withValues(alpha: 0.14)
                                  : AppColors.surfaceSecondary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: reached ? step.$3 : AppColors.border,
                                width: active ? 2.5 : 1.5,
                              ),
                            ),
                            child: Icon(
                              completed ? Icons.check_rounded : _icon(step.$1),
                              size: 18,
                              color: reached ? step.$3 : AppColors.textMuted,
                            ),
                          ),
                          if (index < _steps.length - 1)
                            Expanded(
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: completed ? 1 : 0),
                                duration: const Duration(milliseconds: 500),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, _) => Stack(
                                  children: [
                                    Container(
                                      height: 3,
                                      color: AppColors.border,
                                    ),
                                    FractionallySizedBox(
                                      widthFactor: value,
                                      child: Container(
                                        height: 3,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              step.$3,
                                              _steps[index + 1].$3,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
                ),
                const SizedBox(height: AppSpacing.spaceSm),
                Row(
                  children: List.generate(
                    _steps.length,
                    (index) => Expanded(
                      child: Text(
                        _steps[index].$2,
                        textAlign: TextAlign.left,
                        style: AppTypography.caption.copyWith(
                          color: index <= activeIndex
                              ? _steps[index].$3
                              : AppColors.textMuted,
                          fontWeight: index == activeIndex
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static IconData _icon(OrderStatus status) => switch (status) {
    OrderStatus.pending => Icons.schedule_rounded,
    OrderStatus.confirmed => Icons.verified_outlined,
    OrderStatus.processing => Icons.autorenew_rounded,
    OrderStatus.packed => Icons.inventory_2_outlined,
    OrderStatus.shipped => Icons.local_shipping_outlined,
    OrderStatus.outForDelivery ||
    OrderStatus.onTheWay => Icons.delivery_dining_rounded,
    OrderStatus.delivered => Icons.check_circle_outline_rounded,
    _ => Icons.circle_outlined,
  };
}

class _TerminalStatus extends StatelessWidget {
  final OrderStatus status;

  const _TerminalStatus({required this.status});

  @override
  Widget build(BuildContext context) {
    final (background, foreground, icon) = switch (status) {
      OrderStatus.cancelled => (
        AppColors.statusCancelledBg,
        AppColors.statusCancelledForeground,
        Icons.cancel_outlined,
      ),
      OrderStatus.returned => (
        AppColors.statusReturnedBg,
        AppColors.statusReturnedForeground,
        Icons.keyboard_return_rounded,
      ),
      _ => (
        AppColors.statusRefundedBg,
        AppColors.statusRefundedForeground,
        Icons.currency_exchange_rounded,
      ),
    };
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      padding: const EdgeInsets.all(AppSpacing.spaceMd),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: foreground.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: foreground),
          const SizedBox(width: AppSpacing.spaceSm),
          Text(
            'Order ${status.label}',
            style: AppTypography.h4.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}
