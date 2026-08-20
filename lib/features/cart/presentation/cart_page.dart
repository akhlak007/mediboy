import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/bottom_nav/mediboy_bottom_nav.dart';
import '../../../core/widgets/app_bar/mediboy_header.dart';
import '../../address/presentation/providers/address_provider.dart';
import '../../address/presentation/delivery_addresses_sheet.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import '../../../app/router/route_names.dart';
import '../../../features/product/domain/models/product_model.dart';
import '../../../core/utils/text_utils.dart';
import '../../../core/widgets/app_image.dart';

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  String _selectedDeliveryType = 'Home Delivery'; // 'Home Delivery' or 'Pickup'
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProvider);
    final activeAddressAsync = ref.watch(activeAddressProvider);
    final authState = ref.watch(authStateProvider);
    final isDesktop = MediaQuery.of(context).size.width > 768;

    final cartItemsList = cartState.items.isNotEmpty
        ? List.from(cartState.items)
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
        : cartItemsList.length;

    final addressText = activeAddressAsync.value?.fullAddressText ??
        'Chasara, Fatullah, Narayanganj';
    final contactNumber = activeAddressAsync.value?.contactNumber ??
        (authState.user?.phone.isNotEmpty == true ? authState.user!.phone : null);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: isDesktop
          ? MediboyHeader(
              activeLocationText: addressText,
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
                activeLocationText: addressText,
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
      body: SafeArea(
        child: Center(
          child: Container(
            width: double.infinity,
            height: double.infinity,
            constraints: const BoxConstraints(maxWidth: 600),
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
              mainAxisSize: MainAxisSize.max,
              children: [
                // ==========================================
                // ZONE 1: TOP SECTION — FIXED (does not scroll)
                // ==========================================
                _CartTopHeader(
                  totalItemCount: totalItemCount,
                  onClose: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.goNamed(RouteNames.home);
                    }
                  },
                ),

                const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

                // ==========================================
                // ZONE 2: MIDDLE SECTION — SCROLLABLE
                // ==========================================
                Expanded(
                  child: cartItemsList.isEmpty
                      ? _buildEmptyCart(context)
                      : Scrollbar(
                          controller: _scrollController,
                          thumbVisibility: cartItemsList.length > 3,
                          radius: const Radius.circular(8),
                          thickness: 4,
                          child: ListView.separated(
                            controller: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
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
                                        duration: const Duration(seconds: 1),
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
                              final displayName = p.name.toLowerCase().contains(p.strength.toLowerCase())
                                  ? p.name
                                  : '${p.name} - ${p.strength}';
                              return _buildItemCard(
                                id: p.id,
                                name: displayName,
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
                                  ref
                                      .read(cartProvider.notifier)
                                      .removeFromCart(p.id);
                                },
                              );
                            },
                          ),
                        ),
                ),

                const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

                // ==========================================
                // ZONE 3: BOTTOM SECTION — FIXED (does not scroll)
                // ==========================================
                _CartBottomFooter(
                  calculatedTotal: calculatedTotal,
                  selectedDeliveryType: _selectedDeliveryType,
                  onDeliveryTypeChanged: (type) {
                    setState(() => _selectedDeliveryType = type);
                  },
                  onCheckout: () {
                    context.pushNamed(RouteNames.checkout);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: MediboyBottomNav(
        currentIndex: 1,
        cartBadge: totalItemCount,
        orderBadge: 3,
        showAuthenticatedBadges: authState.status == AuthStatus.authenticated,
        onTap: (index) => _handleNavigation(
          context,
          index,
          authState.status == AuthStatus.authenticated,
        ),
      ),
    );
  }

  Widget _buildEmptyCart(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.spaceXl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 48,
                color: Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Your Cart is Empty',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Explore available medicines and add items to your cart.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => context.goNamed(RouteNames.home),
              icon: const Icon(Icons.storefront_rounded, size: 18),
              label: const Text('Browse Medicines'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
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
                color: AppColors.primary,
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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

  void _handleNavigation(BuildContext context, int index, bool isAuthenticated) {
    if (index == 4 && !isAuthenticated) {
      context.goNamed(RouteNames.login);
      return;
    }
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

/// =========================================================================
/// 1. Top Section — FIXED Widget
/// =========================================================================
class _CartTopHeader extends StatelessWidget {
  final int totalItemCount;
  final VoidCallback onClose;

  const _CartTopHeader({
    required this.totalItemCount,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Shopping Cart · $totalItemCount ${totalItemCount == 1 ? 'Item' : 'Items'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              IconButton(
                onPressed: onClose,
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
          const SizedBox(height: 2),
          const Text(
            'Review your items and proceed to checkout',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}

/// =========================================================================
/// 3. Bottom Section — FIXED Widget
/// =========================================================================
class _CartBottomFooter extends StatelessWidget {
  final double calculatedTotal;
  final String selectedDeliveryType;
  final ValueChanged<String> onDeliveryTypeChanged;
  final VoidCallback onCheckout;

  const _CartBottomFooter({
    required this.calculatedTotal,
    required this.selectedDeliveryType,
    required this.onDeliveryTypeChanged,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Delivery Type Switcher (Home Delivery vs Pickup)
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => onDeliveryTypeChanged('Home Delivery'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                    decoration: BoxDecoration(
                      color: selectedDeliveryType == 'Home Delivery'
                          ? AppColors.primary
                          : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.home_outlined,
                            size: 16,
                            color: selectedDeliveryType == 'Home Delivery'
                                ? Colors.white
                                : AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Home Delivery',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: selectedDeliveryType == 'Home Delivery'
                                  ? Colors.white
                                  : AppColors.primary,
                            ),
                          ),
                          if (selectedDeliveryType == 'Home Delivery') ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.check_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => onDeliveryTypeChanged('Pickup'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                    decoration: BoxDecoration(
                      color: selectedDeliveryType == 'Pickup'
                          ? AppColors.primary
                          : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFFCBD5E1),
                        width: 1.5,
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.shopping_basket_outlined,
                            size: 16,
                            color: selectedDeliveryType == 'Pickup'
                                ? Colors.white
                                : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Pickup',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: selectedDeliveryType == 'Pickup'
                                  ? Colors.white
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          if (selectedDeliveryType == 'Pickup') ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.check_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Total Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              Text(
                '৳${calculatedTotal.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Primary Checkout Button
          ElevatedButton(
            onPressed: onCheckout,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 44),
              backgroundColor: AppColors.primary,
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
            child: const Text('Proceed to Checkout'),
          ),
        ],
      ),
    );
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
