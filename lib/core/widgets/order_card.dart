import 'package:flutter/material.dart';

import '../../features/orders/domain/models/order_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'status_pill.dart';

class OrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback onViewDetails;
  final VoidCallback? onCancelOrder;
  final VoidCallback? onOrderAgain;

  const OrderCard({
    super.key,
    required this.order,
    required this.onViewDetails,
    this.onCancelOrder,
    this.onOrderAgain,
  });

  bool get _isCancellable =>
      const {OrderStatus.pending, OrderStatus.confirmed}.contains(order.status);

  bool get _isPrepaid {
    final raw = order.paymentMethodRaw.trim().toLowerCase();
    if (raw.isNotEmpty) {
      return raw != 'cod' &&
          raw != 'cash' &&
          raw != 'cash_on_delivery' &&
          raw != 'cash on delivery';
    }
    return order.paymentMethod != PaymentMethod.cashOnDelivery &&
        order.paymentMethod != PaymentMethod.cash;
  }

  @override
  Widget build(BuildContext context) {
    final orderNumDisplay = order.orderNumber.startsWith('#')
        ? order.orderNumber
        : '#${order.orderNumber}';

    final totalDisplay = order.grandTotal.truncateToDouble() == order.grandTotal
        ? order.grandTotal.toStringAsFixed(0)
        : order.grandTotal.toStringAsFixed(2);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.spaceLg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.04),
            offset: Offset(0, 2),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Order Number & Status Pill
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order Number',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      orderNumDisplay,
                      style: AppTypography.h3.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
              StatusPill.fromOrderStatus(order.status),
            ],
          ),
          const SizedBox(height: 6),

          // Row 2: Date & Items count
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 13,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${order.date} • ${order.time}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: AppColors.orderIconLavender,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  size: 13,
                  color: AppColors.statusProcessingForeground,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${order.itemCount} ${order.itemCount == 1 ? 'Item' : 'Items'}',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.spaceSm),
          const Divider(
            color: AppColors.surfaceSecondary,
            height: 1,
            thickness: 1,
          ),
          const SizedBox(height: AppSpacing.spaceSm),

          // Row 3: 4 Columns (Pay-Method, Pay-Status, Prepaid, Grand Total)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: _DetailColumn(
                  label: 'Pay-Method',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceSecondary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.payments_outlined,
                          size: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          order.paymentMethodDisplay,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: _DetailColumn(
                  label: 'Pay-Status',
                  child: Text(
                    order.paymentStatus.label,
                    style: AppTypography.caption.copyWith(
                      color: _paymentStatusColor(order.paymentStatus),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: _DetailColumn(
                  label: 'Prepaid',
                  child: _PrepaidBadge(isPrepaid: _isPrepaid),
                ),
              ),
              Expanded(
                flex: 2,
                child: _DetailColumn(
                  label: 'Grand Total',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(
                          color: AppColors.statusConfirmedForeground,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          '৳',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          totalDisplay,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.spaceLg),

          // Row 4: Action Buttons
          Row(
            children: [
              Expanded(
                child: Material(
                  color: AppColors.surface,
                  borderRadius: AppRadius.borderSm,
                  child: InkWell(
                    onTap: onViewDetails,
                    borderRadius: AppRadius.borderSm,
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.borderSm,
                        border: Border.all(
                          color: AppColors.statusConfirmedForeground.withValues(
                            alpha: 0.35,
                          ),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.statusConfirmedForeground
                                .withValues(alpha: 0.06),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.remove_red_eye_rounded,
                            size: 16,
                            color: AppColors.statusConfirmedForeground,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'View Details',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.button.copyWith(
                                color: AppColors.statusConfirmedForeground,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_isCancellable && onCancelOrder != null) ...[
                const SizedBox(width: AppSpacing.spaceSm),
                Expanded(
                  child: Material(
                    color: AppColors.surface,
                    borderRadius: AppRadius.borderSm,
                    child: InkWell(
                      onTap: onCancelOrder,
                      borderRadius: AppRadius.borderSm,
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.borderSm,
                          border: Border.all(
                            color: AppColors.statusCancelledForeground
                                .withValues(alpha: 0.35),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.statusCancelledForeground
                                  .withValues(alpha: 0.06),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: AppColors.statusCancelledForeground,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Cancel Order',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.button.copyWith(
                                  color: AppColors.statusCancelledForeground,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ] else if (order.status == OrderStatus.delivered &&
                  onOrderAgain != null) ...[
                const SizedBox(width: AppSpacing.spaceSm),
                Expanded(
                  child: Material(
                    color: AppColors.surface,
                    borderRadius: AppRadius.borderSm,
                    child: InkWell(
                      onTap: onOrderAgain,
                      borderRadius: AppRadius.borderSm,
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.borderSm,
                          border: Border.all(
                            color: AppColors.statusDeliveredForeground
                                .withValues(alpha: 0.35),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.statusDeliveredForeground
                                  .withValues(alpha: 0.06),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.replay_rounded,
                              size: 16,
                              color: AppColors.statusDeliveredForeground,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Order Again',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.button.copyWith(
                                  color: AppColors.statusDeliveredForeground,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

Color _paymentStatusColor(PaymentStatus status) => switch (status) {
  PaymentStatus.paid => AppColors.payPaidForeground,
  PaymentStatus.pending => AppColors.statusConfirmedForeground,
  PaymentStatus.partial => AppColors.payPartialForeground,
  PaymentStatus.failed => AppColors.payFailedForeground,
  PaymentStatus.cancelled => AppColors.payCancelledForeground,
  _ => AppColors.textSecondary,
};

class _DetailColumn extends StatelessWidget {
  final String label;
  final Widget child;

  const _DetailColumn({required this.label, required this.child});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: AppTypography.caption.copyWith(
          color: AppColors.textMuted,
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
        ),
      ),
      const SizedBox(height: 4),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: child,
      ),
    ],
  );
}

class _PrepaidBadge extends StatelessWidget {
  final bool isPrepaid;

  const _PrepaidBadge({required this.isPrepaid});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: isPrepaid
          ? AppColors.statusDeliveredBg
          : AppColors.surfaceSecondary,
      borderRadius: AppRadius.borderFull,
    ),
    child: Text(
      isPrepaid ? 'Yes' : 'No',
      style: AppTypography.caption.copyWith(
        color: isPrepaid
            ? AppColors.statusDeliveredForeground
            : AppColors.textSecondary,
        fontWeight: FontWeight.w700,
        fontSize: 11,
      ),
    ),
  );
}
