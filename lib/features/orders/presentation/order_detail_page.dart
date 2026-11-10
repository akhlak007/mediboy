import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/router/route_names.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_fetch_error_state.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../../core/widgets/status_stepper.dart';
import '../domain/models/order_model.dart';
import 'my_orders_page.dart';
import 'order_confirmation_dialog.dart';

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
      backgroundColor: AppColors.background,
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
                // 1. Information Card (Image 1)
                _buildInformationCard(context, order),
                const SizedBox(height: AppSpacing.spaceLg),

                // 2. Status Steps Stepper (do not change status step keep)
                _buildStatusStepsCard(context, order),
                const SizedBox(height: AppSpacing.spaceLg),

                // 3. Payment Summary Card (Image 2)
                _buildPaymentSummaryCard(context, order),
                const SizedBox(height: AppSpacing.spaceLg),

                // 4. Ordered Items Card (Image 3 Top)
                _buildOrderedItemsCard(context, order),
                const SizedBox(height: AppSpacing.spaceLg),

                // 5. Delivery Information Card (Image 3 Bottom)
                _buildDeliveryInformationCard(context, order),
                const SizedBox(height: AppSpacing.spaceLg),

                // 6. Payment History Card (Shown when paid / payment records exist)
                if (order.resolvedPayments.isNotEmpty) ...[
                  _buildPaymentHistoryCard(context, order),
                  const SizedBox(height: AppSpacing.spaceLg),
                ],

                // Cancel Action Button
                if (isCancellable) ...[
                  AppButton(
                    label: 'Cancel Order',
                    variant: AppButtonVariant.danger,
                    onPressed: () async {
                      final confirmed =
                          await showCancelOrderConfirmationDialog(
                        context,
                        order.orderNumber,
                      );
                      if (confirmed != true) return;
                      await ref
                          .read(orderRepositoryProvider)
                          .cancelOrder(order.orderNumber);
                      ref.invalidate(orderDetailProvider(orderNumber));
                      ref.invalidate(ordersListProvider);
                      ref.invalidate(allOrdersProvider);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Order #${order.orderNumber} cancelled successfully.',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.spaceLg),
                ],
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

  Widget _buildInformationCard(BuildContext context, OrderModel order) {
    return _StyledCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.shopping_bag_outlined,
                    size: 22,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Information',
                    style: AppTypography.h3.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              Text(
                'Order Summary',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoBox(
            label: 'Order No',
            child: Text(
              order.orderNumber,
              style: AppTypography.bodyLarge.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _InfoBox(
            label: 'Status',
            child: _StatusBadge(status: order.status),
          ),
          const SizedBox(height: 10),
          _InfoBox(
            label: 'Delivery Confirmation Code',
            child: Text(
              order.deliveryCode.isEmpty ? 'Not available' : order.deliveryCode,
              style: AppTypography.bodyLarge.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _InfoBox(
            label: 'Date',
            child: Text(
              order.date,
              style: AppTypography.bodyLarge.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _InfoBox(
            label: 'Type',
            child: _TypeBadge(type: order.deliveryMethod),
          ),
          const SizedBox(height: 10),
          _InfoBox(
            label: 'Pharmacy',
            subtitle: 'Pharmacy Information',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    order.pharmacy.name,
                    textAlign: TextAlign.right,
                    style: AppTypography.bodyLarge.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.open_in_new_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusStepsCard(BuildContext context, OrderModel order) {
    return _StyledCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status steps',
            style: AppTypography.h4.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.spaceMd),
          StatusStepper(currentStatus: order.status),
        ],
      ),
    );
  }

  Widget _buildPaymentSummaryCard(BuildContext context, OrderModel order) {
    return _StyledCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.credit_card_outlined,
                size: 22,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Payment Summary',
                style: AppTypography.h3.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoBox(
            label: 'Method',
            child: Text(
              order.paymentMethodDisplay,
              style: AppTypography.bodyLarge.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _InfoBox(
            label: 'Payment Status',
            child: _PaymentStatusBadge(status: order.paymentStatus),
          ),
          const SizedBox(height: 16),
          _PaymentLineItem(
            label: 'Subtotal',
            value: CurrencyFormatter.format(order.resolvedSubtotal),
          ),
          const SizedBox(height: 12),
          _PaymentLineItem(
            label: 'Delivery',
            value: CurrencyFormatter.format(order.deliveryFee),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Grand Total',
                style: AppTypography.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                CurrencyFormatter.format(order.grandTotal),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E1B4B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _PaymentLineItem(
            label: 'Prepaid amount',
            value: CurrencyFormatter.format(order.prepaidAmount),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Paid',
                style: AppTypography.bodyMedium.copyWith(
                  color: const Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                CurrencyFormatter.format(order.resolvedPaidAmount),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0D9488),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Color(0xFFE2E8F0), thickness: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Due',
                style: AppTypography.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                CurrencyFormatter.format(order.resolvedDueAmount),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E1B4B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderedItemsCard(BuildContext context, OrderModel order) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.04),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Solid Navy Header (Image 3 Top)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            color: const Color(0xFF0F172A),
            child: Text(
              'Ordered Items (${order.itemCount})',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: order.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final item = order.items[index];
                final p = item.product;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Image Box
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFE2E8F0),
                          width: 1.2,
                        ),
                      ),
                      padding: const EdgeInsets.all(6),
                      child: (p.imageUrl != null && p.imageUrl!.isNotEmpty)
                          ? AppImage(
                              imageUrl: p.imageUrl!,
                              fit: BoxFit.contain,
                              borderRadius: BorderRadius.circular(12),
                            )
                          : const Icon(
                              Icons.medication_rounded,
                              size: 32,
                              color: AppColors.primary,
                            ),
                    ),
                    const SizedBox(width: 14),
                    // Middle Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              text: p.brandName.isNotEmpty ? p.brandName : p.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                              children: [
                                if (p.strength.isNotEmpty) ...[
                                  const TextSpan(text: ' '),
                                  TextSpan(
                                    text: p.strength.startsWith('(')
                                        ? p.strength
                                        : '(${p.strength})',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (p.form.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                p.form,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          // Qty Box
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEEF2FF),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Qty: ${item.quantity}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF3730A3),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Right Prices
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          CurrencyFormatter.format(item.unitPrice),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Total:',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        Text(
                          CurrencyFormatter.format(item.totalPrice),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryInformationCard(BuildContext context, OrderModel order) {
    return _StyledCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 22,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Delivery Information',
                    style: AppTypography.h3.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              Text(
                'Delivery Details',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Recipient Box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    size: 20,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recipient',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        order.customerName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      if (order.deliveryContact.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          order.deliveryContact,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Address Box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Icon(
                    Icons.location_on_outlined,
                    size: 20,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Address',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF94A3B8),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEEF2FF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              order.deliveryMethodRaw.isNotEmpty
                                  ? order.deliveryMethodRaw.toUpperCase()
                                  : order.deliveryMethod
                                      .toUpperCase()
                                      .replaceAll(' ', '_'),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF3730A3),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        order.deliveryAddress,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1E293B),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Divider(color: Color(0xFFE2E8F0)),
                      const SizedBox(height: 6),
                      _DetailRow(
                        label: 'Delivery Person',
                        value: order.assignedDeliveryPerson.isNotEmpty
                            ? order.assignedDeliveryPerson
                            : 'Not assigned',
                      ),
                      const SizedBox(height: 4),
                      _DetailRow(
                        label: 'Delivery Code',
                        value: order.deliveryCode.isEmpty
                            ? 'Not available'
                            : order.deliveryCode,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (order.requiredPrepaid || order.hasOutstandingPrepaid) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ElevatedButton.icon(
                  key: const Key('make_payment_button'),
                  onPressed: () => _showOnlinePaymentInstructions(context, order),
                  icon: const Icon(
                    Icons.credit_card_outlined,
                    size: 18,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Complete Payment Now',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentHistoryCard(BuildContext context, OrderModel order) {
    return _StyledCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.history_rounded,
                size: 22,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.spaceSm),
              Text(
                'Payment History',
                style: AppTypography.h3.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: order.resolvedPayments.length,
            separatorBuilder: (_, __) => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.spaceMd),
              child: Divider(color: AppColors.surfaceSecondary, height: 1),
            ),
            itemBuilder: (context, index) {
              final payment = order.resolvedPayments[index];
              final amountStr =
                  '৳${NumberFormat('#,##0.00').format(payment.amount)}';
              final methodStr = payment.method.isNotEmpty
                  ? payment.method
                  : order.paymentMethodDisplay.toLowerCase();
              final dateStr = payment.date.isNotEmpty
                  ? payment.date
                  : (order.date.isNotEmpty ? order.date : '');

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          amountStr,
                          style: AppTypography.priceMain.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.spaceXs),
                        Text(
                          methodStr,
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (dateStr.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.spaceXs),
                          Text(
                            dateStr,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.spaceMd),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      payment.status.isNotEmpty ? payment.status : 'Paid',
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  void _showOnlinePaymentInstructions(BuildContext context, OrderModel order) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) =>
          _OnlinePaymentInstructionsSheet(order: order),
    );
  }
}

class _OnlinePaymentInstructionsSheet extends StatelessWidget {
  final OrderModel order;

  const _OnlinePaymentInstructionsSheet({required this.order});

  Future<void> _openMessenger(BuildContext context) async {
    final messengerUri = Uri.parse(
      'https://www.facebook.com/people/Mediboy/61568896701991/?rdid=Zizpb0knpjW5eh1Q&share_url=https%3A%2F%2Fwww.facebook.com%2Fshare%2F1CemAFPuc5%2F',
    );
    try {
      final opened = await launchUrl(
        messengerUri,
        mode: LaunchMode.externalApplication,
      );
      if (opened || !context.mounted) return;
    } catch (_) {
      if (!context.mounted) return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Unable to open Messenger support link.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingAmount = order.resolvedDueAmount > 0
        ? order.resolvedDueAmount
        : (order.prepaidAmount > 0 ? order.prepaidAmount : order.grandTotal);
    final pendingFormatted =
        '৳${NumberFormat('#,##0.00').format(pendingAmount)}';
    final orderDisplayId = order.orderNumber.startsWith('#')
        ? order.orderNumber
        : '#${order.orderNumber}';

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Modal Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.credit_card_outlined,
                        size: 24,
                        color: Color(0xFF1E3A8A),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Online Payment Instructions',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        icon: const Icon(
                          Icons.close,
                          color: Color(0xFF64748B),
                          size: 22,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                // Content Body
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Card 1: Pending payment & options
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                              width: 1.2,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  width: 4,
                                  color: const Color(0xFF1E3A8A),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text.rich(
                                          TextSpan(
                                            text:
                                                'You have a pending payment of ',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              color: Color(0xFF334155),
                                              height: 1.45,
                                            ),
                                            children: [
                                              TextSpan(
                                                text: pendingFormatted,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF0F172A),
                                                ),
                                              ),
                                              const TextSpan(
                                                text:
                                                    '. Please send payment to any of the following numbers and confirm via WhatsApp or Messenger after payment.',
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        const _PaymentNumberRow(
                                          badge: 'BK',
                                          badgeBg: Color(0xFFFCE7F3),
                                          badgeFg: Color(0xFFDB2777),
                                          title: 'bKash',
                                          number: '01616815056',
                                        ),
                                        const SizedBox(height: 10),
                                        const _PaymentNumberRow(
                                          badge: 'NG',
                                          badgeBg: Color(0xFFFFEDD5),
                                          badgeFg: Color(0xFFEA580C),
                                          title: 'Nagad',
                                          number: '01616815056',
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Card 2: Final Step
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                              width: 1.2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Final Step',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text.rich(
                                TextSpan(
                                  text:
                                      'After sending the money, kindly message us on our ',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: Color(0xFF475569),
                                    height: 1.45,
                                  ),
                                  children: [
                                    WidgetSpan(
                                      alignment: PlaceholderAlignment.middle,
                                      child: InkWell(
                                        onTap: () => _openMessenger(context),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: const [
                                            Text(
                                              'Messenger Support',
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF1E40AF),
                                              ),
                                            ),
                                            SizedBox(width: 3),
                                            Icon(
                                              Icons.open_in_new_rounded,
                                              size: 13,
                                              color: Color(0xFF1E40AF),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const TextSpan(
                                      text: ' with the following details:',
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              _InstructionItem(
                                index: '1',
                                child: Row(
                                  children: [
                                    const Text(
                                      'Order ID:  ',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                    Text(
                                      orderDisplayId,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              const _InstructionItem(
                                index: '2',
                                child: Text(
                                  'Last 4 digits of the sending number',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              const _InstructionItem(
                                index: '3',
                                child: Text(
                                  'Sent amount',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Close button on the right
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE2E8F0),
                              foregroundColor: const Color(0xFF0F172A),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 26,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Close',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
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
          ),
        ),
      ),
    );
  }
}

class _InstructionItem extends StatelessWidget {
  final String index;
  final Widget child;

  const _InstructionItem({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: Color(0xFFE0E7FF),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              index,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF3730A3),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _PaymentNumberRow extends StatelessWidget {
  final String badge;
  final Color badgeBg;
  final Color badgeFg;
  final String title;
  final String number;

  const _PaymentNumberRow({
    required this.badge,
    required this.badgeBg,
    required this.badgeFg,
    required this.title,
    required this.number,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: number));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$title number $number copied to clipboard'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF1F5F9)),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: badgeBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                badge,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: badgeFg,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const Spacer(),
            Text(
              number,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.content_copy_outlined,
              size: 18,
              color: Color(0xFF475569),
            ),
          ],
        ),
      ),
    );
  }
}

class _StyledCard extends StatelessWidget {
  final Widget child;

  const _StyledCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.04),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String label;
  final String? subtitle;
  final Widget child;

  const _InfoBox({required this.label, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF475569),
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          child,
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final OrderStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    Color border;

    switch (status) {
      case OrderStatus.pending:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFF92400E);
        border = const Color(0xFFFDE68A);
        break;
      case OrderStatus.confirmed:
        bg = const Color(0xFFDBEAFE);
        fg = const Color(0xFF1E40AF);
        border = const Color(0xFFBFDBFE);
        break;
      case OrderStatus.processing:
      case OrderStatus.packed:
      case OrderStatus.readyForPickup:
      case OrderStatus.shipped:
      case OrderStatus.outForDelivery:
      case OrderStatus.onTheWay:
        bg = const Color(0xFFEDE9FE);
        fg = const Color(0xFF5B21B6);
        border = const Color(0xFFDDD6FE);
        break;
      case OrderStatus.delivered:
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF166534);
        border = const Color(0xFFBBF7D0);
        break;
      case OrderStatus.cancelled:
      case OrderStatus.returned:
      case OrderStatus.refunded:
        bg = const Color(0xFFFFE4E6);
        fg = const Color(0xFF9F1239);
        border = const Color(0xFFFECDD3);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _PaymentStatusBadge extends StatelessWidget {
  final PaymentStatus status;

  const _PaymentStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    Color border;

    switch (status) {
      case PaymentStatus.pending:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFF92400E);
        border = const Color(0xFFFDE68A);
        break;
      case PaymentStatus.paid:
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF166534);
        border = const Color(0xFFBBF7D0);
        break;
      case PaymentStatus.partial:
        bg = const Color(0xFFDBEAFE);
        fg = const Color(0xFF1E40AF);
        border = const Color(0xFFBFDBFE);
        break;
      case PaymentStatus.failed:
      case PaymentStatus.chargeback:
      case PaymentStatus.refunded:
      case PaymentStatus.cancelled:
        bg = const Color(0xFFFFE4E6);
        fg = const Color(0xFF9F1239);
        border = const Color(0xFFFECDD3);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final String type;

  const _TypeBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFC7D2FE), width: 1),
      ),
      child: Text(
        type,
        style: const TextStyle(
          color: Color(0xFF3730A3),
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _PaymentLineItem extends StatelessWidget {
  final String label;
  final String value;

  const _PaymentLineItem({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF475569),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: const Color(0xFF64748B),
          ),
        ),
      ),
      const SizedBox(width: AppSpacing.spaceMd),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.right,
          style: AppTypography.bodySmall.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    ],
  );
}
