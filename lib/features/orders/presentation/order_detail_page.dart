import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_names.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_fetch_error_state.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../../core/widgets/pharmacy_card.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/status_stepper.dart';
import '../domain/models/order_model.dart';
import 'my_orders_page.dart';

final orderDetailProvider = FutureProvider.family((
  ref,
  String orderNumber,
) async {
  return ref.watch(orderRepositoryProvider).getOrderByNumber(orderNumber);
});

class OrderDetailPage extends ConsumerWidget {
  final String orderNumber;

  const OrderDetailPage({super.key, required this.orderNumber});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderDetailProvider(orderNumber));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () {
            if (Navigator.canPop(context)) {
              context.pop();
            } else {
              context.goNamed(RouteNames.orders);
            }
          },
        ),
        title: Text(
          'Order Details ($orderNumber)',
          style: AppTypography.h3.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
      ),
      body: orderAsync.when(
        data: (order) {
          if (order == null) {
            return const Center(child: Text('Order not found'));
          }

          final isCancellable =
              order.status == OrderStatus.pending ||
              order.status == OrderStatus.confirmed;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.spaceLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Order Summary', style: AppTypography.h4),
                const SizedBox(height: AppSpacing.spaceSm),
                // Header Info Box
                Container(
                  padding: const EdgeInsets.all(AppSpacing.spaceLg),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.borderLg,
                    border: Border.fromBorderSide(
                      BorderSide(color: AppColors.border),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Order Number', style: AppTypography.caption),
                              Text(
                                order.orderNumber,
                                style: AppTypography.h3.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                order.time.isNotEmpty
                                    ? '${order.date} • ${order.time}'
                                    : order.date,
                                style: AppTypography.bodySmall,
                              ),
                            ],
                          ),
                          StatusPill.fromOrderStatus(order.status),
                        ],
                      ),
                      const Divider(height: AppSpacing.spaceLg),
                      _DetailRow(
                        label: 'Order No',
                        value: order.orderNumber,
                      ),
                      const SizedBox(height: AppSpacing.spaceSm),
                      _DetailRow(
                        label: 'Status',
                        trailing: StatusPill.fromOrderStatus(order.status),
                      ),
                      const SizedBox(height: AppSpacing.spaceSm),
                      _DetailRow(
                        label: 'Delivery Confirmation Code',
                        value: order.deliveryCode.isEmpty
                            ? 'Not available'
                            : order.deliveryCode,
                      ),
                      const SizedBox(height: AppSpacing.spaceSm),
                      _DetailRow(label: 'Date', value: order.date),
                      const SizedBox(height: AppSpacing.spaceSm),
                      _DetailRow(label: 'Type', value: order.deliveryMethod),
                      const SizedBox(height: AppSpacing.spaceSm),
                      _DetailRow(label: 'Pharmacy', value: order.pharmacy.name),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.spaceXl),

                // Order Status Progress Stepper (1-2-3-4-5)
                Text('Status steps', style: AppTypography.h4),
                const SizedBox(height: AppSpacing.spaceMd),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.spaceLg),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.borderLg,
                    border: Border.fromBorderSide(
                      BorderSide(color: AppColors.border),
                    ),
                  ),
                  child: StatusStepper(currentStatus: order.status),
                ),
                const SizedBox(height: AppSpacing.spaceXl),

                // Pharmacy Info
                Text('Pharmacy Information', style: AppTypography.h4),
                const SizedBox(height: AppSpacing.spaceSm),
                SizedBox(
                  width: double.infinity,
                  child: PharmacyCard(pharmacy: order.pharmacy),
                ),
                const SizedBox(height: AppSpacing.spaceXl),

                // Payment Summary Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Payment Summary', style: AppTypography.h4),
                    Text(
                      'Payment Breakdown / History',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.spaceSm),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.spaceLg),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.borderLg,
                    border: Border.fromBorderSide(
                      BorderSide(color: AppColors.border),
                    ),
                  ),
                  child: Column(
                    children: [
                      _DetailRow(
                        label: 'Status',
                        trailing: StatusPill.fromOrderStatus(order.status),
                      ),
                      const SizedBox(height: AppSpacing.spaceSm),
                      _DetailRow(
                        label: 'Method',
                        trailing: Text(
                          order.paymentMethodRaw.isNotEmpty
                              ? order.paymentMethodRaw
                              : order.paymentMethod.label.toLowerCase(),
                          style: AppTypography.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.spaceSm),
                      _DetailRow(
                        label: 'Payment Status',
                        trailing: StatusPill.fromPaymentStatus(
                          order.paymentStatus,
                        ),
                      ),
                      const Divider(height: AppSpacing.spaceLg),
                      _DetailRow(
                        label: 'Subtotal',
                        value: CurrencyFormatter.format(order.resolvedSubtotal),
                      ),
                      const SizedBox(height: AppSpacing.spaceSm),
                      _DetailRow(
                        label: 'Delivery',
                        subtitle: 'Delivery Fee',
                        value: CurrencyFormatter.format(order.deliveryFee),
                      ),
                      if (order.offerTotal > 0) ...[
                        const SizedBox(height: AppSpacing.spaceSm),
                        _DetailRow(
                          label: 'Offer Total',
                          value: CurrencyFormatter.format(order.offerTotal),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.spaceSm),
                      _DetailRow(
                        label: 'MRP Total',
                        value: CurrencyFormatter.format(order.resolvedMrpTotal),
                      ),
                      const SizedBox(height: AppSpacing.spaceSm),
                      _DetailRow(
                        label: 'Prepaid Amount',
                        value: CurrencyFormatter.format(order.prepaidAmount),
                      ),
                      const Divider(height: AppSpacing.spaceLg),
                      _DetailRow(
                        label: 'Grand Total',
                        value: CurrencyFormatter.format(order.grandTotal),
                        emphasize: true,
                      ),
                      const Divider(height: AppSpacing.spaceLg),
                      _DetailRow(
                        label: 'Paid',
                        value: CurrencyFormatter.format(
                          order.resolvedPaidAmount,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.spaceSm),
                      _DetailRow(
                        label: 'Due',
                        value: CurrencyFormatter.format(
                          order.resolvedDueAmount,
                        ),
                        emphasize: order.resolvedDueAmount > 0,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.spaceXl),

                // Items Breakdown List
                Text(
                  'Ordered Items (${order.itemCount})',
                  style: AppTypography.h4,
                ),
                const SizedBox(height: AppSpacing.spaceSm),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: order.items.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.spaceMd),
                  itemBuilder: (context, index) {
                    final item = order.items[index];
                    final p = item.product;
                    final displayName = (p.strength.isNotEmpty &&
                            !p.name
                                .toLowerCase()
                                .contains(p.strength.toLowerCase()))
                        ? '${p.brandName} (${p.strength})'
                        : p.name;
                    return Container(
                      padding: const EdgeInsets.all(AppSpacing.spaceMd),
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.borderLg,
                        border: Border.fromBorderSide(
                          BorderSide(color: AppColors.border),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSecondary,
                              borderRadius: AppRadius.borderMd,
                            ),
                            child: const Icon(
                              Icons.medication_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.spaceMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  style: AppTypography.h4.copyWith(
                                    fontSize: 14,
                                  ),
                                ),
                                if (p.form.isNotEmpty)
                                  Text(
                                    p.form,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                if (p.genericName.isNotEmpty)
                                  Text(
                                    'Generic: ${p.genericName}',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                const SizedBox(height: 2),
                                Text(
                                  'Qty: ${item.quantity}',
                                  style: AppTypography.caption.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.format(item.totalPrice),
                                style: AppTypography.priceMain.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                              Text(
                                '${CurrencyFormatter.format(item.unitPrice)} x ${item.quantity}',
                                style: AppTypography.caption,
                              ),
                              Text(
                                'Total: ${CurrencyFormatter.format(item.totalPrice)}',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.spaceXl),

                // Delivery Information Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Delivery Information', style: AppTypography.h4),
                    Text(
                      'Delivery Details',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.spaceSm),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.spaceLg),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.borderLg,
                    border: Border.fromBorderSide(
                      BorderSide(color: AppColors.border),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Recipient
                      Row(
                        children: [
                          const Icon(
                            Icons.person_outline_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.spaceSm),
                          Text(
                            'Recipient',
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        order.customerName,
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (order.deliveryContact.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          order.deliveryContact,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const Divider(height: AppSpacing.spaceLg),

                      // Address
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.spaceSm),
                          Text(
                            'Address',
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              order.deliveryMethodRaw.isNotEmpty
                                  ? order.deliveryMethodRaw
                                  : order.deliveryMethod
                                      .toLowerCase()
                                      .replaceAll(' ', '_'),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        order.deliveryAddress,
                        style: AppTypography.bodyMedium,
                      ),
                      const Divider(height: AppSpacing.spaceLg),

                      _DetailRow(
                        label: 'Delivery Person',
                        value: order.assignedDeliveryPerson,
                      ),
                      const SizedBox(height: AppSpacing.spaceSm),
                      _DetailRow(
                        label: 'Delivery Code',
                        value: order.deliveryCode.isEmpty
                            ? 'Not available'
                            : order.deliveryCode,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.spaceXl),

                // Cancel Action Button
                if (isCancellable)
                  AppButton(
                    label: 'Cancel Order',
                    variant: AppButtonVariant.danger,
                    onPressed: () async {
                      await ref
                          .read(orderRepositoryProvider)
                          .cancelOrder(order.orderNumber);
                      ref.invalidate(orderDetailProvider(orderNumber));
                      ref.invalidate(ordersListProvider);
                      ref.invalidate(allOrdersProvider);
                    },
                  ),
              ],
            ),
          );
        },
        loading: () => const OrderDetailSkeleton(),
        error: (error, __) => AppFetchErrorState(
          message: error.toString(),
          onLoadAgain: () {
            ref.invalidate(orderDetailProvider(orderNumber));
          },
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final bool emphasize;

  const _DetailRow({
    required this.label,
    this.subtitle,
    this.value,
    this.trailing,
    this.emphasize = false,
  }) : assert(value != null || trailing != null);

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: emphasize ? AppTypography.h4 : AppTypography.bodyMedium,
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
          ],
        ),
      ),
      const SizedBox(width: AppSpacing.spaceMd),
      Flexible(
        child:
            trailing ??
            Text(
              value!,
              textAlign: TextAlign.right,
              style: emphasize
                  ? AppTypography.h4.copyWith(color: AppColors.primary)
                  : AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
            ),
      ),
    ],
  );
}
