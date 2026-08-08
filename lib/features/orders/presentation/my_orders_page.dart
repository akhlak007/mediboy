import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/order_card.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/bottom_nav/mediboy_bottom_nav.dart';
import '../../address/presentation/providers/address_provider.dart';
import '../../address/presentation/delivery_addresses_sheet.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../domain/models/order_model.dart';
import '../../../app/router/route_names.dart';

final orderFilterStatusProvider = StateProvider<OrderStatus?>((ref) => null);
final orderSearchQueryProvider = StateProvider<String>((ref) => '');

final ordersListProvider = FutureProvider<List<OrderModel>>((ref) async {
  final status = ref.watch(orderFilterStatusProvider);
  final query = ref.watch(orderSearchQueryProvider);
  return ref
      .watch(orderRepositoryProvider)
      .getOrders(filterStatus: status, searchQuery: query);
});

class MyOrdersPage extends ConsumerStatefulWidget {
  const MyOrdersPage({super.key});

  @override
  ConsumerState<MyOrdersPage> createState() => _MyOrdersPageState();
}

class _MyOrdersPageState extends ConsumerState<MyOrdersPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedStatus = ref.watch(orderFilterStatusProvider);
    final ordersAsync = ref.watch(ordersListProvider);
    final activeAddressAsync = ref.watch(activeAddressProvider);
    final activeLocationText = activeAddressAsync.when(
      data: (addr) => addr?.fullAddressText ?? 'Select Delivery Address',
      loading: () => 'Loading address...',
      error: (_, __) => 'Select Delivery Address',
    );
    final cartItems = ref.watch(cartProvider).totalItemCount;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          // Home-style Navy App Bar adapted for My Orders
          Container(
            color: AppColors.primary,
            padding: EdgeInsets.fromLTRB(
              14,
              MediaQuery.of(context).padding.top + 8,
              14,
              14,
            ),
            child: Column(
              children: [
                // Top Row: Location Selector, Page Title, Action Badges
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => DeliveryAddressesSheet.show(context),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.white38),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(
                                Icons.location_on_outlined,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activeLocationText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Row(
                                    children: const [
                                      Text(
                                        'Delivery Location',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.white70,
                                        ),
                                      ),
                                      Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 14,
                                        color: Colors.white70,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Action Icons: Notifications & Cart
                    _HeaderIconBadge(
                      icon: Icons.notifications_none_rounded,
                      badge: 3,
                      onTap: () => context.pushNamed(RouteNames.notifications),
                    ),
                    const SizedBox(width: 8),
                    _HeaderIconBadge(
                      icon: Icons.shopping_cart_outlined,
                      badge: cartItems,
                      onTap: () => context.goNamed(RouteNames.cart),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Search & Filter Bar inside navy app bar
                Row(
                  children: [
                    // Status Filter Dropdown Pill
                    PopupMenuButton<OrderStatus?>(
                      onSelected: (value) =>
                          ref.read(orderFilterStatusProvider.notifier).state =
                              value,
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: null,
                          child: Text('All Status'),
                        ),
                        ...OrderStatus.values.map(
                          (s) => PopupMenuItem(value: s, child: Text(s.label)),
                        ),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Text(
                              selectedStatus?.label ?? 'All Status',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Search Input Pill
                    Expanded(
                      child: Container(
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (val) =>
                              ref
                                      .read(orderSearchQueryProvider.notifier)
                                      .state =
                                  val,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF0F172A),
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Search by Order ID',
                            hintStyle: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF94A3B8),
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 18,
                              color: Color(0xFF94A3B8),
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Scrollable Orders Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section Header: My Orders Summary
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text(
                        'Order Summary',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        'Real-time status',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // 4 Stat Cards Row
                  Row(
                    children: const [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.shopping_bag_outlined,
                          count: '2',
                          label: 'Pending',
                          bgColor: Color(0xFFFFF2EE),
                          iconCircleColor: Color(0xFFFF6B4A),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.assignment_outlined,
                          count: '5',
                          label: 'Confirmed',
                          bgColor: Color(0xFFEFF6FF),
                          iconCircleColor: Color(0xFF3B82F6),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.two_wheeler_rounded,
                          count: '1',
                          label: 'On The Way',
                          bgColor: Color(0xFFFFFBEB),
                          iconCircleColor: Color(0xFFF59E0B),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.task_alt_rounded,
                          count: '12',
                          label: 'Delivered',
                          bgColor: Color(0xFFF0FDF4),
                          iconCircleColor: Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Orders List Body
                  ordersAsync.when(
                    data: (orders) {
                      if (orders.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: EmptyState(
                            icon: Icons.assignment_outlined,
                            title: 'No Orders Found',
                            description:
                                'No orders match your filter criteria.',
                            buttonLabel: 'Explore Medicines',
                            onAction: () => context.goNamed(RouteNames.home),
                          ),
                        );
                      }

                      return Column(
                        children: [
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: orders.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final order = orders[index];
                              return OrderCard(
                                order: order,
                                onViewDetails: () {
                                  context.pushNamed(
                                    RouteNames.orderDetail,
                                    pathParameters: {
                                      'orderNumber': order.orderNumber,
                                    },
                                  );
                                },
                                onCancelOrder: () async {
                                  await ref
                                      .read(orderRepositoryProvider)
                                      .cancelOrder(order.orderNumber);
                                  ref.invalidate(ordersListProvider);
                                },
                              );
                            },
                          ),
                          const SizedBox(height: 16),

                          // Pagination Footer Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Showing 1–${orders.length} of 84 orders',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Row(
                                  children: const [
                                    Text(
                                      'Per page: ',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    Text(
                                      '20',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    SizedBox(width: 4),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 16,
                                      color: Color(0xFF64748B),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                      );
                    },
                    loading: () => ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 3,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, __) => LoadingSkeleton.card(height: 160),
                    ),
                    error: (_, __) => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 30),
                      child: Center(child: Text('Error loading orders')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: MediboyBottomNav(
        currentIndex: 2,
        cartBadge: cartItems,
        orderBadge: 3,
        onTap: (index) => _handleNavigation(context, index),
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

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String count;
  final String label;
  final Color bgColor;
  final Color iconCircleColor;

  const _StatCard({
    required this.icon,
    required this.count,
    required this.label,
    required this.bgColor,
    required this.iconCircleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconCircleColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: iconCircleColor),
          ),
          const SizedBox(height: 6),
          Text(
            count,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderIconBadge extends StatelessWidget {
  final IconData icon;
  final int badge;
  final VoidCallback onTap;

  const _HeaderIconBadge({
    required this.icon,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white38),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
        ),
        if (badge > 0)
          Positioned(
            right: -4,
            top: -6,
            child: Container(
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: const BoxDecoration(
                color: Color(0xFFE11D48),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                badge > 9 ? '9+' : '$badge',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
