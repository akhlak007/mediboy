import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/bottom_nav/mediboy_bottom_nav.dart';
import '../../address/presentation/providers/address_provider.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../orders/domain/models/order_model.dart';
import 'providers/cart_provider.dart';
import '../../../app/router/route_names.dart';
import '../../../core/widgets/app_image.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  PaymentMethod _selectedPaymentMethod = PaymentMethod.cashOnDelivery;
  String _selectedDeliveryType = 'Express';
  bool _useWallet = true;
  double _walletAmount = 50.0;
  final TextEditingController _walletController = TextEditingController(
    text: '50.00',
  );

  @override
  void dispose() {
    _walletController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProvider);
    final activeAddressAsync = ref.watch(activeAddressProvider);
    final authState = ref.watch(authStateProvider);

    final deliveryFee = _selectedDeliveryType == 'Express' ? 37.53 : 65.02;
    final itemsSubtotal = cartState.subtotal > 0 ? cartState.subtotal : 2027.90;
    final grossTotal = itemsSubtotal + deliveryFee;
    final walletDiscount = _useWallet ? _walletAmount : 0.0;
    final dueAmount = grossTotal - walletDiscount;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0F172A)),
          onPressed: () {
            if (Navigator.canPop(context)) {
              context.pop();
            } else {
              context.goNamed(RouteNames.cart);
            }
          },
        ),
        title: const Text(
          'Confirm Order',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          children: [
            // Card 1: Cart Items
            _buildSectionCard(
              iconBgColor: const Color(0xFFFFEDD5),
              iconColor: const Color(0xFFEA580C),
              icon: Icons.assignment_outlined,
              title: 'Cart Items',
              child: Column(
                children: [
                  _buildCartItemTile(
                    name: 'GoodGut 4 billion',
                    mrp: '25.00 Tk',
                    qty: 30,
                    totalPrice: '750.00 Tk',
                    isRx: false,
                    imageUrl:
                        'https://images.unsplash.com/photo-1584017911766-d451b3d0e843?w=500&auto=format&fit=crop&q=80',
                  ),
                  const SizedBox(height: 12),
                  _buildCartItemTile(
                    name: 'Sertal 100 mg',
                    mrp: '10.00 Tk',
                    qty: 40,
                    totalPrice: '400.00 Tk',
                    isRx: true,
                    imageUrl:
                        'https://images.unsplash.com/photo-1471864190281-a93a3070b6de?w=500&auto=format&fit=crop&q=80',
                  ),
                  const SizedBox(height: 12),
                  _buildCartItemTile(
                    name: 'Sergel 40 mg',
                    mrp: '11.00 Tk',
                    qty: 80,
                    totalPrice: '880.00 Tk',
                    isRx: true,
                    imageUrl:
                        'https://images.unsplash.com/photo-1577401239170-897942555fb3?w=500&auto=format&fit=crop&q=80',
                  ),
                  const Divider(height: 24, color: Color(0xFFF1F5F9)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text(
                        'Items Total:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                        ),
                      ),
                      Text(
                        '2170.00 Tk',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Card 2: Prescription Required
            _buildSectionCard(
              iconBgColor: const Color(0xFFDCFCE7),
              iconColor: const Color(0xFF16A34A),
              icon: Icons.description_outlined,
              title: 'Prescription Required',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEFCE8),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFEF08A)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFD97706),
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'This order contains prescription medications. Please upload or select your prescription to proceed.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFFB45309),
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Upload prescription sheet opened'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.upload_outlined, size: 18),
                    label: const Text('Upload & Select'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 42),
                      foregroundColor: const Color(0xFF1E293B),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  ElevatedButton.icon(
                    onPressed: () {
                      context.pushNamed(RouteNames.prescriptions);
                    },
                    icon: const Icon(
                      Icons.assignment_turned_in_outlined,
                      size: 18,
                    ),
                    label: const Text('Select Existing'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 42),
                      backgroundColor: const Color(0xFF333082),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Card 3: Suggest Pharmacy
            _buildSectionCard(
              iconBgColor: const Color(0xFFF3E8FF),
              iconColor: const Color(0xFF9333EA),
              icon: Icons.medication_outlined,
              title: 'Suggest Pharmacy',
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      children: [
                        AppImage(
                          imageUrl: 'assets/images/dummy_pharmacy.png',
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          borderRadius: BorderRadius.circular(10),
                          fallbackIcon: Icons.storefront_rounded,
                        ),
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xE6FFFFFF),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: const [
                                Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: Color(0xFFF59E0B),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  '2.5',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Available',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF16A34A),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Roni Pharma',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '00:24 - 13:28',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: const [
                        Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: Color(0xFF94A3B8),
                        ),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'ddddddddhhhhhhdd',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF94A3B8),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total: 2027.9 Tk',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () {},
                          icon: const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 16,
                          ),
                          label: const Text('Selected'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF333082),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Card 4: Delivery Service
            _buildSectionCard(
              iconBgColor: const Color(0xFFE0F2FE),
              iconColor: const Color(0xFF0284C7),
              icon: Icons.local_shipping_outlined,
              title: 'Delivery Service',
              child: Column(
                children: [
                  // Standard option
                  GestureDetector(
                    onTap: () =>
                        setState(() => _selectedDeliveryType = 'Standard'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _selectedDeliveryType == 'Standard'
                            ? const Color(0xFF333082)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _selectedDeliveryType == 'Standard'
                              ? const Color(0xFF333082)
                              : const Color(0xFFE2E8F0),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.fire_truck_outlined,
                            color: _selectedDeliveryType == 'Standard'
                                ? Colors.white
                                : const Color(0xFF64748B),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Standard',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: _selectedDeliveryType == 'Standard'
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                  ),
                                ),
                                Text(
                                  '24hr+',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: _selectedDeliveryType == 'Standard'
                                        ? Colors.white70
                                        : const Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '65.02 Tk',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _selectedDeliveryType == 'Standard'
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          if (_selectedDeliveryType == 'Standard') ...[
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Express option
                  GestureDetector(
                    onTap: () =>
                        setState(() => _selectedDeliveryType = 'Express'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _selectedDeliveryType == 'Express'
                            ? const Color(0xFF333082)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _selectedDeliveryType == 'Express'
                              ? const Color(0xFF333082)
                              : const Color(0xFFE2E8F0),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            color: _selectedDeliveryType == 'Express'
                                ? Colors.white
                                : const Color(0xFF64748B),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Express',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: _selectedDeliveryType == 'Express'
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                  ),
                                ),
                                Text(
                                  '3-4hr',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: _selectedDeliveryType == 'Express'
                                        ? Colors.white70
                                        : const Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '37.53 Tk',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _selectedDeliveryType == 'Express'
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          if (_selectedDeliveryType == 'Express') ...[
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Card 5: Payment Method
            _buildSectionCard(
              iconBgColor: const Color(0xFFDCFCE7),
              iconColor: const Color(0xFF16A34A),
              icon: Icons.payments_outlined,
              title: 'Payment Method',
              child: Column(
                children: [
                  GestureDetector(
                    onTap: () => setState(
                      () =>
                          _selectedPaymentMethod = PaymentMethod.cashOnDelivery,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Radio<PaymentMethod>(
                            value: PaymentMethod.cashOnDelivery,
                            groupValue: _selectedPaymentMethod,
                            onChanged: (val) =>
                                setState(() => _selectedPaymentMethod = val!),
                            activeColor: const Color(0xFF333082),
                          ),
                          const Icon(
                            Icons.money_rounded,
                            color: Color(0xFF16A34A),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Cash On Delivery (COD)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => setState(
                      () => _selectedPaymentMethod = PaymentMethod.prepaid,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Radio<PaymentMethod>(
                            value: PaymentMethod.prepaid,
                            groupValue: _selectedPaymentMethod,
                            onChanged: (val) =>
                                setState(() => _selectedPaymentMethod = val!),
                            activeColor: const Color(0xFF333082),
                          ),
                          const Icon(
                            Icons.credit_card_rounded,
                            color: Color(0xFF0284C7),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Online Payment',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Card 6: Order Summary & Wallet Discount
            _buildSectionCard(
              iconBgColor: const Color(0xFFF1F5F9),
              iconColor: const Color(0xFF475569),
              icon: Icons.check_circle_outline_rounded,
              title: 'Order Summary',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummaryRow(
                    'Items Total:',
                    '${itemsSubtotal.toStringAsFixed(2)} Tk',
                  ),
                  const SizedBox(height: 6),
                  _buildSummaryRow(
                    'Delivery Charge (${_selectedDeliveryType.toLowerCase()}):',
                    '${deliveryFee.toStringAsFixed(2)} Tk',
                  ),
                  const Divider(height: 20, color: Color(0xFFF1F5F9)),
                  _buildSummaryRow(
                    'Gross Total:',
                    '${grossTotal.toStringAsFixed(2)} Tk',
                    isBold: true,
                  ),
                  const SizedBox(height: 14),

                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: const [
                                Icon(
                                  Icons.account_balance_wallet_outlined,
                                  color: Color(0xFFD97706),
                                  size: 18,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Use Wallet ',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                                Text(
                                  '(Balance: 501.00 Tk)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFFB45309),
                                  ),
                                ),
                              ],
                            ),
                            Switch(
                              value: _useWallet,
                              onChanged: (val) =>
                                  setState(() => _useWallet = val),
                              activeColor: const Color(0xFFF59E0B),
                            ),
                          ],
                        ),
                        if (_useWallet) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Text(
                                'Enter wallet amount ',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                              const Spacer(),
                              const Text(
                                'Min: 50.00 Tk | Max: 100.00 Tk',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 38,
                            child: TextField(
                              controller: _walletController,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFFDE68A),
                                  ),
                                ),
                              ),
                              onChanged: (val) {
                                final d = double.tryParse(val) ?? 0.0;
                                setState(() => _walletAmount = d);
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (_useWallet) ...[
                    _buildSummaryRow(
                      'Wallet Discount:',
                      '- ${walletDiscount.toStringAsFixed(2)} Tk',
                      textColor: const Color(0xFFD97706),
                    ),
                    const SizedBox(height: 8),
                  ],

                  _buildSummaryRow(
                    'Due Amount:',
                    '${dueAmount.toStringAsFixed(2)} Tk',
                    isBold: true,
                    fontSize: 16,
                  ),
                  const SizedBox(height: 16),

                  ElevatedButton.icon(
                    onPressed: () async {
                      if (authState.status != AuthStatus.authenticated) {
                        final proceed = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Login Required'),
                            content: const Text(
                              'Please login or create an account to complete your order.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Login'),
                              ),
                            ],
                          ),
                        );
                        if (proceed == true && context.mounted) {
                          context.pushNamed(RouteNames.login);
                        }
                        return;
                      }

                      final repo = ref.read(orderRepositoryProvider);
                      final newOrder = await repo.createOrder(
                        items: cartState.items,
                        paymentMethod: _selectedPaymentMethod,
                        deliveryAddress:
                            activeAddressAsync.value?.fullAddressText ??
                            'BB. Road',
                      );

                      ref.read(cartProvider.notifier).clearCart();

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Order ${newOrder.orderNumber} placed successfully!',
                            ),
                            backgroundColor:
                                AppColors.statusDeliveredForeground,
                          ),
                        );
                        context.goNamed(
                          RouteNames.orderDetail,
                          pathParameters: {'orderNumber': newOrder.orderNumber},
                        );
                      }
                    },
                    icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                    label: const Text('Place Order'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 44),
                      backgroundColor: const Color(0xFF333082),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  const Center(
                    child: Text(
                      'By placing this order, you agree to our terms and conditions.',
                      style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
      bottomNavigationBar: MediboyBottomNav(
        currentIndex: 1,
        cartBadge: cartState.totalItemCount > 0 ? cartState.totalItemCount : 4,
        orderBadge: 3,
        onTap: (index) => _handleNavigation(context, index),
      ),
    );
  }

  Widget _buildSectionCard({
    required Color iconBgColor,
    required Color iconColor,
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildCartItemTile({
    required String name,
    required String mrp,
    required int qty,
    required String totalPrice,
    required bool isRx,
    String? imageUrl,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: AppImage(
              imageUrl: imageUrl,
              width: 38,
              height: 38,
              fit: BoxFit.cover,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    if (isRx)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Rx',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'MRP: $mrp',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
                Text(
                  'Qty: $qty',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Total: $totalPrice',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    bool isBold = false,
    double fontSize = 13,
    Color textColor = const Color(0xFF0F172A),
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: isBold ? const Color(0xFF0F172A) : const Color(0xFF64748B),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
            color: textColor,
          ),
        ),
      ],
    );
  }

  void _handleNavigation(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.goNamed(RouteNames.home);
        break;
      case 1:
        context.goNamed(RouteNames.cart);
        break;
      case 2:
        context.goNamed(RouteNames.orders);
        break;
      case 3:
        context.goNamed(RouteNames.offers);
        break;
      case 4:
        context.goNamed(RouteNames.profile);
        break;
    }
  }
}
