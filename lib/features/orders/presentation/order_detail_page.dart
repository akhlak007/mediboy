import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/status_stepper.dart';
import '../../../core/widgets/pharmacy_card.dart';
import '../../../core/widgets/loading_skeleton.dart';

import 'package:go_router/go_router.dart';
import '../../../app/router/route_names.dart';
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
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0F172A)),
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
          style: const TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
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
                  child: Row(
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
                          const SizedBox(height: 4),
                          Text(
                            '${order.date} • ${order.time}',
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                      StatusPill.fromOrderStatus(order.status),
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
                Text('Pharmacy Details', style: AppTypography.h4),
                const SizedBox(height: AppSpacing.spaceSm),
                SizedBox(
                  width: double.infinity,
                  child: PharmacyCard(pharmacy: order.pharmacy),
                ),
                const SizedBox(height: AppSpacing.spaceXl),

                // Payment Info Card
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Payment Method',
                            style: AppTypography.bodyMedium,
                          ),
                          StatusPill.fromPaymentMethod(order.paymentMethod),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.spaceMd),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Payment Status',
                            style: AppTypography.bodyMedium,
                          ),
                          StatusPill.fromPaymentStatus(order.paymentStatus),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.spaceXl),

                // Items Breakdown List
                Text(
                  'Items Ordered (${order.itemCount})',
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
                                  p.name,
                                  style: AppTypography.h4.copyWith(
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  'Generic: ${p.genericName}',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.primary,
                                  ),
                                ),
                                Text(
                                  '${p.form} • ${p.packSize}',
                                  style: AppTypography.bodySmall,
                                ),
                                Text(
                                  p.manufacturer,
                                  style: AppTypography.caption,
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
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.spaceXl),

                // Grand Total Box
                Container(
                  padding: const EdgeInsets.all(AppSpacing.spaceLg),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: AppRadius.borderLg,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Grand Total', style: AppTypography.h3),
                      Text(
                        CurrencyFormatter.format(order.grandTotal),
                        style: AppTypography.h2.copyWith(
                          color: AppColors.primary,
                        ),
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
                    },
                  ),
              ],
            ),
          );
        },
        loading: () => LoadingSkeleton.card(height: 400),
        error: (_, __) =>
            const Center(child: Text('Error loading order details')),
      ),
    );
  }
}
