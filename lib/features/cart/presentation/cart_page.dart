import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/bottom_nav/mediboy_bottom_nav.dart';
import '../../../core/widgets/app_bar/mediboy_header.dart';
import '../../address/presentation/providers/address_provider.dart';
import '../../address/presentation/delivery_addresses_sheet.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import '../../../app/router/route_names.dart';
import '../../../features/product/domain/models/product_model.dart';
import '../../../core/widgets/app_image.dart';

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  String _selectedDeliveryType = 'Home Delivery'; // 'Home Delivery' or 'Pickup'

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProvider);
    final activeAddressAsync = ref.watch(activeAddressProvider);
    final authState = ref.watch(authStateProvider);
    final isDesktop = MediaQuery.of(context).size.width > 768;

    final cartItemsList = cartState.items.isNotEmpty
        ? cartState.items
        : [
            _DummyCartItem(
              id: 'prod_1e',
              name: 'GoodGut - 4 billion',
              mrp: '৳25.00',
              qtyText: 'Qty: 30 Capsule',
              totalPrice: 750,
              imageUrl:
                  'https://images.unsplash.com/photo-1584017911766-d451b3d0e843?w=500&auto=format&fit=crop&q=80',
            ),
            _DummyCartItem(
              id: 'prod_1c',
              name: 'Sertal - 100 mg',
              mrp: '৳10.00',
              qtyText: 'Qty: 40 Tablet',
              totalPrice: 400,
              imageUrl:
                  'https://images.unsplash.com/photo-1471864190281-a93a3070b6de?w=500&auto=format&fit=crop&q=80',
            ),
            _DummyCartItem(
              id: 'prod_1b',
              name: 'Sergel - 40 mg',
              mrp: '৳11.00',
              qtyText: 'Qty: 80 Capsule',
              totalPrice: 880,
              imageUrl:
                  'https://images.unsplash.com/photo-1577401239170-897942555fb3?w=500&auto=format&fit=crop&q=80',
            ),
          ];

    final calculatedTotal = cartState.subtotal > 0
        ? cartState.subtotal
        : 2170.0;
    final totalItemCount = cartState.totalItemCount > 0
        ? cartState.totalItemCount
        : 4;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: isDesktop
          ? MediboyHeader(
              activeLocationText:
                  activeAddressAsync.value?.fullAddressText ??
                  'Chasara, Fatullah',
              cartItemCount: totalItemCount,
              cartTotalPrice: calculatedTotal,
              isAuthenticated: authState.status == AuthStatus.authenticated,
              onChangeLocationTap: () => DeliveryAddressesSheet.show(context),
              onSearchTap: () => context.pushNamed(RouteNames.search),
              onCartTap: () => context.pushNamed(RouteNames.cart),
              onLoginTap: () => context.pushNamed(RouteNames.login),
              onNotificationTap: () =>
                  context.pushNamed(RouteNames.notifications),
            )
          : PreferredSize(
              preferredSize: const Size.fromHeight(126),
              child: MediboyHeader(
                activeLocationText:
                    activeAddressAsync.value?.fullAddressText ??
                    'Chasara, Fatullah',
                cartItemCount: totalItemCount,
                cartTotalPrice: calculatedTotal,
                isAuthenticated: authState.status == AuthStatus.authenticated,
                onChangeLocationTap: () => DeliveryAddressesSheet.show(context),
                onSearchTap: () => context.pushNamed(RouteNames.search),
                onCartTap: () => context.pushNamed(RouteNames.cart),
                onLoginTap: () => context.pushNamed(RouteNames.login),
                onNotificationTap: () =>
                    context.pushNamed(RouteNames.notifications),
              ),
            ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600),
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row: Shopping Cart (4 items) + Close Button
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.shopping_bag_outlined,
                        color: Color(0xFF333082),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Shopping Cart ($totalItemCount items)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.goNamed(RouteNames.home);
                        }
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: Color(0xFF94A3B8),
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                  ],
                ),
              ),

              // Subtitle
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Review your items and proceed to checkout',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
              ),
              const Divider(height: 24, color: Color(0xFFF1F5F9)),

              // Cart Items Scroll List
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  itemCount: cartItemsList.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = cartItemsList[index];

                    if (item is _DummyCartItem) {
                      return _buildItemCard(
                        id: item.id,
                        name: item.name,
                        mrp: item.mrp,
                        qtyText: item.qtyText,
                        totalPrice: item.totalPrice,
                        imageUrl: item.imageUrl,
                        onAddMore: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Increased quantity for ${item.name}',
                              ),
                            ),
                          );
                        },
                        onRemove: () {
                          setState(() {
                            cartItemsList.removeAt(index);
                          });
                        },
                      );
                    }

                    // Real CartItemModel
                    final cartItem = item as dynamic;
                    final p = cartItem.product as ProductModel;
                    return _buildItemCard(
                      id: p.id,
                      name: '${p.name} - ${p.strength}',
                      mrp: '৳${p.mrp.toStringAsFixed(2)}',
                      qtyText: 'Qty: ${cartItem.quantity} ${p.form}',
                      totalPrice: cartItem.totalPrice.toInt(),
                      imageUrl: p.imageUrl,
                      onAddMore: () {
                        ref
                            .read(cartProvider.notifier)
                            .updateQuantity(p.id, cartItem.quantity + 1);
                      },
                      onRemove: () {
                        ref.read(cartProvider.notifier).removeFromCart(p.id);
                      },
                    );
                  },
                ),
              ),

              const Divider(height: 24, color: Color(0xFFF1F5F9)),

              // Bottom Section: Total, Delivery Type Selector, Checkout Button
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Total Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          '৳${calculatedTotal.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF333082),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Delivery Type Label
                    const Text(
                      'Delivery Type:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Delivery Type Switcher (Home Delivery vs Pickup)
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(
                              () => _selectedDeliveryType = 'Home Delivery',
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _selectedDeliveryType == 'Home Delivery'
                                    ? const Color(0xFF333082)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFF333082),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.home_outlined,
                                    size: 18,
                                    color:
                                        _selectedDeliveryType == 'Home Delivery'
                                        ? Colors.white
                                        : const Color(0xFF333082),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Home Delivery',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color:
                                          _selectedDeliveryType ==
                                              'Home Delivery'
                                          ? Colors.white
                                          : const Color(0xFF333082),
                                    ),
                                  ),
                                  if (_selectedDeliveryType ==
                                      'Home Delivery') ...[
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(
                              () => _selectedDeliveryType = 'Pickup',
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _selectedDeliveryType == 'Pickup'
                                    ? const Color(0xFF333082)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFCBD5E1),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.shopping_basket_outlined,
                                    size: 18,
                                    color: _selectedDeliveryType == 'Pickup'
                                        ? Colors.white
                                        : const Color(0xFF64748B),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Pickup',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: _selectedDeliveryType == 'Pickup'
                                          ? Colors.white
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                  if (_selectedDeliveryType == 'Pickup') ...[
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Primary Checkout Button
                    ElevatedButton(
                      onPressed: () {
                        context.pushNamed(RouteNames.checkout);
                      },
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
                      child: const Text('Checkout'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: MediboyBottomNav(
        currentIndex: 1,
        cartBadge: totalItemCount,
        orderBadge: 3,
        onTap: (index) => _handleNavigation(context, index),
      ),
    );
  }

  Widget _buildItemCard({
    required String id,
    required String name,
    required String mrp,
    required String qtyText,
    required int totalPrice,
    String? imageUrl,
    required VoidCallback onAddMore,
    required VoidCallback onRemove,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Left Blue Accent Indicator Line
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: 3,
              decoration: BoxDecoration(
                color: const Color(0xFF333082),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thumbnail image container
                Container(
                  width: 50,
                  height: 50,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: AppImage(
                    imageUrl: imageUrl,
                    width: 46,
                    height: 46,
                    fit: BoxFit.cover,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(width: 12),

                // Product details & Add More button
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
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
                        qtyText,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Add More Button
                      OutlinedButton(
                        onPressed: onAddMore,
                        style: OutlinedButton.styleFrom(
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          foregroundColor: const Color(0xFF1E293B),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Add More'),
                      ),
                    ],
                  ),
                ),

                // Right Column: Price & Trash icon
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '৳$totalPrice',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: onRemove,
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: Color(0xFFEF4444),
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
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

class _DummyCartItem {
  final String id;
  final String name;
  final String mrp;
  final String qtyText;
  final int totalPrice;
  final String? imageUrl;

  _DummyCartItem({
    required this.id,
    required this.name,
    required this.mrp,
    required this.qtyText,
    required this.totalPrice,
    this.imageUrl,
  });
}
