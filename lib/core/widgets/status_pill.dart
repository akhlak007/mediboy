import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../../features/orders/domain/models/order_model.dart';

class StatusPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;

  const StatusPill({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
  });

  factory StatusPill.fromOrderStatus(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return const StatusPill(
          label: 'Pending',
          backgroundColor: AppColors.statusPendingBg,
          foregroundColor: AppColors.statusPendingForeground,
          icon: Icons.circle,
        );
      case OrderStatus.confirmed:
        return const StatusPill(
          label: 'Confirmed',
          backgroundColor: AppColors.statusConfirmedBg,
          foregroundColor: AppColors.statusConfirmedForeground,
          icon: Icons.circle,
        );
      case OrderStatus.onTheWay:
        return const StatusPill(
          label: 'On the Way',
          backgroundColor: AppColors.statusOnTheWayBg,
          foregroundColor: AppColors.statusOnTheWayForeground,
          icon: Icons.circle,
        );
      case OrderStatus.delivered:
        return const StatusPill(
          label: 'Delivered',
          backgroundColor: AppColors.statusDeliveredBg,
          foregroundColor: AppColors.statusDeliveredForeground,
          icon: Icons.circle,
        );
      case OrderStatus.cancelled:
        return const StatusPill(
          label: 'Cancelled',
          backgroundColor: AppColors.statusCancelledBg,
          foregroundColor: AppColors.statusCancelledForeground,
          icon: Icons.circle,
        );
      case OrderStatus.processing:
        return const StatusPill(
          label: 'Processing',
          backgroundColor: AppColors.statusProcessingBg,
          foregroundColor: AppColors.statusProcessingForeground,
          icon: Icons.autorenew_rounded,
        );
      case OrderStatus.packed:
      case OrderStatus.readyForPickup:
        return StatusPill(
          label: status.label,
          backgroundColor: AppColors.statusPackedBg,
          foregroundColor: AppColors.statusPackedForeground,
          icon: Icons.inventory_2_outlined,
        );
      case OrderStatus.shipped:
        return const StatusPill(
          label: 'Shipped',
          backgroundColor: AppColors.statusShippedBg,
          foregroundColor: AppColors.statusShippedForeground,
          icon: Icons.local_shipping_outlined,
        );
      case OrderStatus.outForDelivery:
        return const StatusPill(
          label: 'Out for Delivery',
          backgroundColor: AppColors.statusOnTheWayBg,
          foregroundColor: AppColors.statusOnTheWayForeground,
          icon: Icons.circle,
        );
      case OrderStatus.returned:
        return const StatusPill(
          label: 'Returned',
          backgroundColor: AppColors.statusReturnedBg,
          foregroundColor: AppColors.statusReturnedForeground,
          icon: Icons.keyboard_return_rounded,
        );
      case OrderStatus.refunded:
        return const StatusPill(
          label: 'Refunded',
          backgroundColor: AppColors.statusRefundedBg,
          foregroundColor: AppColors.statusRefundedForeground,
          icon: Icons.currency_exchange_rounded,
        );
    }
  }

  factory StatusPill.fromPaymentStatus(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.paid:
        return const StatusPill(
          label: 'Paid',
          backgroundColor: AppColors.payPaidBg,
          foregroundColor: AppColors.payPaidForeground,
          icon: Icons.task_alt_rounded,
        );
      case PaymentStatus.partial:
        return const StatusPill(
          label: 'Partial',
          backgroundColor: AppColors.payPartialBg,
          foregroundColor: AppColors.payPartialForeground,
          icon: Icons.pie_chart_outline_rounded,
        );
      case PaymentStatus.pending:
        return const StatusPill(
          label: 'Pending',
          backgroundColor: AppColors.payPendingBg,
          foregroundColor: AppColors.payPendingForeground,
          icon: Icons.pending_actions_rounded,
        );
      case PaymentStatus.failed:
        return const StatusPill(
          label: 'Failed',
          backgroundColor: AppColors.payFailedBg,
          foregroundColor: AppColors.payFailedForeground,
          icon: Icons.error_outline_rounded,
        );
      case PaymentStatus.cancelled:
        return const StatusPill(
          label: 'Cancelled',
          backgroundColor: AppColors.payCancelledBg,
          foregroundColor: AppColors.payCancelledForeground,
          icon: Icons.remove_circle_outline_rounded,
        );
      case PaymentStatus.refunded:
        return const StatusPill(
          label: 'Refunded',
          backgroundColor: AppColors.payRefundedBg,
          foregroundColor: AppColors.payRefundedForeground,
          icon: Icons.replay_rounded,
        );
      case PaymentStatus.chargeback:
        return const StatusPill(
          label: 'Chargeback',
          backgroundColor: AppColors.statusChargebackBg,
          foregroundColor: AppColors.statusChargebackForeground,
          icon: Icons.gpp_bad_outlined,
        );
    }
  }

  factory StatusPill.fromPaymentMethod(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.bKash:
        return const StatusPill(
          label: 'bKash',
          backgroundColor: AppColors.paymentBkashBg,
          foregroundColor: AppColors.paymentBkashForeground,
          icon: Icons.account_balance_wallet_rounded,
        );
      case PaymentMethod.nagad:
        return const StatusPill(
          label: 'Nagad',
          backgroundColor: AppColors.paymentNagadBg,
          foregroundColor: AppColors.paymentNagadForeground,
          icon: Icons.bolt_rounded,
        );
      case PaymentMethod.rocket:
        return const StatusPill(
          label: 'Rocket',
          backgroundColor: AppColors.paymentRocketBg,
          foregroundColor: AppColors.paymentRocketForeground,
          icon: Icons.rocket_launch_rounded,
        );
      case PaymentMethod.cashOnDelivery:
        return const StatusPill(
          label: 'Cash on Delivery',
          backgroundColor: AppColors.methodCashBg,
          foregroundColor: AppColors.methodCashForeground,
          icon: Icons.payments_outlined,
        );
      case PaymentMethod.prepaid:
        return const StatusPill(
          label: 'Prepaid',
          backgroundColor: AppColors.methodPrepaidBg,
          foregroundColor: AppColors.methodPrepaidForeground,
          icon: Icons.credit_card_rounded,
        );
      case PaymentMethod.cash:
        return const StatusPill(
          label: 'Cash',
          backgroundColor: AppColors.methodCashBg,
          foregroundColor: AppColors.methodCashForeground,
          icon: Icons.payments_rounded,
        );
      case PaymentMethod.online:
        return const StatusPill(
          label: 'Online Payment',
          backgroundColor: AppColors.methodPrepaidBg,
          foregroundColor: AppColors.methodPrepaidForeground,
          icon: Icons.language_rounded,
        );
      case PaymentMethod.bankTransfer:
        return const StatusPill(
          label: 'Bank Transfer',
          backgroundColor: AppColors.methodPrepaidBg,
          foregroundColor: AppColors.methodPrepaidForeground,
          icon: Icons.account_balance_outlined,
        );
      case PaymentMethod.cardPayment:
        return const StatusPill(
          label: 'Card Payment',
          backgroundColor: AppColors.methodPrepaidBg,
          foregroundColor: AppColors.methodPrepaidForeground,
          icon: Icons.credit_card_rounded,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.spaceSm + 2,
        vertical: AppSpacing.spaceXs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.borderFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: icon == Icons.circle ? 7 : 13,
              color: foregroundColor,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.pillLabel.copyWith(color: foregroundColor),
          ),
        ],
      ),
    );
  }
}
