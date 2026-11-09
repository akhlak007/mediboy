import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';

import '../../../app/router/route_names.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_nav/mediboy_bottom_nav.dart';
import '../../../core/widgets/app_fetch_error_state.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../../core/widgets/order_card.dart';
import '../../../core/widgets/auth_required_state.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../domain/models/order_model.dart';
import 'order_confirmation_dialog.dart';

final orderFilterStatusProvider = StateProvider<OrderStatus?>((ref) => null);
final orderSearchQueryProvider = StateProvider<String>((ref) => '');

const webOrderStatusFilters = <(OrderStatus, String)>[
  (OrderStatus.pending, 'Pending'),
  (OrderStatus.confirmed, 'Confirmed'),
  (OrderStatus.processing, 'Processing'),
  (OrderStatus.onTheWay, 'On Way'),
  (OrderStatus.delivered, 'Delivered'),
  (OrderStatus.cancelled, 'Canceled'),
];

final allOrdersProvider = FutureProvider<List<OrderModel>>((ref) {
  return ref.watch(orderRepositoryProvider).getOrders();
});

final ordersListProvider = FutureProvider<List<OrderModel>>((ref) async {
  final allOrders = await ref.watch(allOrdersProvider.future);
  final filterStatus = ref.watch(orderFilterStatusProvider);
  final searchQuery = ref.watch(orderSearchQueryProvider).trim().toLowerCase();

  return allOrders.where((order) {
    if (filterStatus != null && order.status != filterStatus) return false;
    if (searchQuery.isEmpty) return true;

    return order.orderNumber.toLowerCase().contains(searchQuery);
  }).toList();
});

class MyOrdersPage extends ConsumerStatefulWidget {
  const MyOrdersPage({super.key});

  @override
  ConsumerState<MyOrdersPage> createState() => _MyOrdersPageState();
}

class _MyOrdersPageState extends ConsumerState<MyOrdersPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  int _currentPage = 1;
  static const int _pageSize = 10;

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _resetPage() {
    if (_currentPage != 1) {
      setState(() {
        _currentPage = 1;
      });
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(allOrdersProvider);
    await ref.read(allOrdersProvider.future);
  }

  void _loadAgain() {
    ref.invalidate(allOrdersProvider);
  }

  @override
  Widget build(BuildContext context) {
    final selectedStatus = ref.watch(orderFilterStatusProvider);
    final ordersAsync = ref.watch(ordersListProvider);
    final allOrdersAsync = ref.watch(allOrdersProvider);
    final cartItems = ref.watch(cartProvider).uniqueItemCount;
    final isAuthenticated =
        ref.watch(authStateProvider).status == AuthStatus.authenticated;
    final topPadding = MediaQuery.paddingOf(context).top;

    if (!isAuthenticated) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('My Orders')),
        body: AuthRequiredState(
          title: 'Sign in to view your orders',
          description:
              'To view order history and track deliveries, please log in or create an account.',
          onSignIn: () => context.goNamed(RouteNames.login),
        ),
        bottomNavigationBar: MediboyBottomNav(
          currentIndex: 2,
          cartBadge: cartItems,
          showAuthenticatedBadges: false,
          onTap: (index) => _navigate(context, index, false),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topPadding + 140,
              child: const ColoredBox(color: AppColors.ordersHeader),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.spaceLg,
                      AppSpacing.spaceSm,
                      AppSpacing.spaceLg,
                      AppSpacing.spaceMd,
                    ),
                    child: _OrdersHeader(
                      onBack: () => context.goNamed(RouteNames.home),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.spaceLg,
                    ),
                    child: Column(
                      children: [
                        allOrdersAsync.when(
                          data: (allOrders) => _StatusSummary(
                            orders: allOrders,
                            selectedStatus: selectedStatus,
                            onSelected: (status) {
                              _resetPage();
                              ref
                                      .read(orderFilterStatusProvider.notifier)
                                      .state =
                                  status;
                            },
                          ),
                          loading: () => const StatusSummarySkeleton(),
                          error: (_, __) => _StatusSummary(
                            orders: const [],
                            selectedStatus: selectedStatus,
                            onSelected: (status) {
                              _resetPage();
                              ref
                                      .read(orderFilterStatusProvider.notifier)
                                      .state =
                                  status;
                            },
                          ),
                        ),
                        const SizedBox(height: AppSpacing.spaceMd),
                        _OrderControls(
                          controller: _searchController,
                          selectedStatus: selectedStatus,
                          onSearch: (value) {
                            _resetPage();
                            ref.read(orderSearchQueryProvider.notifier).state =
                                value;
                          },
                          onStatusChanged: (status) {
                            _resetPage();
                            ref.read(orderFilterStatusProvider.notifier).state =
                                status;
                          },
                        ),
                        const SizedBox(height: AppSpacing.spaceMd),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ordersAsync.when(
                      data: (orders) {
                        if (orders.isEmpty) {
                          return EmptyState(
                            icon: Icons.receipt_long_outlined,
                            title: 'No Orders Found',
                            description: 'No orders match your current search.',
                            buttonLabel: 'Clear Filters',
                            onAction: () {
                              _searchController.clear();
                              _resetPage();
                              ref
                                      .read(orderSearchQueryProvider.notifier)
                                      .state =
                                  '';
                              ref
                                      .read(orderFilterStatusProvider.notifier)
                                      .state =
                                  null;
                            },
                          );
                        }

                        final totalCount = orders.length;
                        final totalPages = (totalCount / _pageSize)
                            .ceil()
                            .clamp(1, 99999);
                        final safeCurrentPage = _currentPage.clamp(
                          1,
                          totalPages,
                        );
                        final startIndex = (safeCurrentPage - 1) * _pageSize;
                        final endIndex = (startIndex + _pageSize).clamp(
                          0,
                          totalCount,
                        );
                        final pagedOrders = orders.sublist(
                          startIndex,
                          endIndex,
                        );

                        return Column(
                          children: [
                            Expanded(
                              child: RefreshIndicator(
                                onRefresh: _refresh,
                                child: ListView.builder(
                                  controller: _scrollController,
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSpacing.spaceLg,
                                    0,
                                    AppSpacing.spaceLg,
                                    AppSpacing.spaceMd,
                                  ),
                                  itemCount: pagedOrders.length,
                                  itemBuilder: (context, index) {
                                    final order = pagedOrders[index];
                                    return Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: AppSpacing.spaceLg,
                                      ),
                                      child: OrderCard(
                                        order: order,
                                        onViewDetails: () => context.pushNamed(
                                          RouteNames.orderDetail,
                                          pathParameters: {
                                            'orderNumber': order.orderNumber,
                                          },
                                        ),
                                        onCancelOrder: () async {
                                          final confirmed =
                                              await showCancelOrderConfirmationDialog(
                                            context,
                                            order.orderNumber,
                                          );
                                          if (confirmed != true) return;
                                          await ref
                                              .read(orderRepositoryProvider)
                                              .cancelOrder(order.orderNumber);
                                          ref.invalidate(allOrdersProvider);
                                          ref.invalidate(ordersListProvider);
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
                                        onOrderAgain: () async {
                                          for (final item in order.items) {
                                            await ref
                                                .read(cartProvider.notifier)
                                                .addToCart(
                                                  item.product,
                                                  quantity: item.quantity,
                                                );
                                            if (ref
                                                    .read(cartProvider)
                                                    .errorMessage !=
                                                null) {
                                              if (!context.mounted) return;
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    ref
                                                        .read(cartProvider)
                                                        .errorMessage!,
                                                  ),
                                                ),
                                              );
                                              return;
                                            }
                                          }
                                        },
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            _PaginationFooter(
                              totalCount: totalCount,
                              currentPage: safeCurrentPage,
                              totalPages: totalPages,
                              pageSize: _pageSize,
                              onPageChanged: _onPageChanged,
                            ),
                          ],
                        );
                      },
                      loading: () => ListView.builder(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.spaceLg,
                          0,
                          AppSpacing.spaceLg,
                          AppSpacing.spaceXl,
                        ),
                        itemCount: 3,
                        itemBuilder: (_, __) => const Padding(
                          padding: EdgeInsets.only(bottom: AppSpacing.spaceLg),
                          child: OrderCardSkeleton(),
                        ),
                      ),
                      error: (error, __) => AppFetchErrorState(
                        message: error.toString(),
                        onLoadAgain: _loadAgain,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: MediboyBottomNav(
          currentIndex: 2,
          cartBadge: cartItems,
          showAuthenticatedBadges: isAuthenticated,
          onTap: (index) => _navigate(context, index, isAuthenticated),
        ),
      ),
    );
  }

  void _navigate(BuildContext context, int index, bool isAuthenticated) {
    if (index == 4 && !isAuthenticated) {
      context.goNamed(RouteNames.login);
      return;
    }
    context.goNamed(
      [
        RouteNames.home,
        RouteNames.cart,
        RouteNames.orders,
        RouteNames.offers,
        RouteNames.profile,
      ][index],
    );
  }
}

class _OrdersHeader extends StatelessWidget {
  final VoidCallback onBack;

  const _OrdersHeader({required this.onBack});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      InkWell(
        onTap: onBack,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.ordersHeader,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: const Icon(
            Icons.chevron_left_rounded,
            size: 24,
            color: AppColors.surface,
          ),
        ),
      ),
      const SizedBox(width: AppSpacing.spaceMd),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'My Orders',
            style: AppTypography.h3.copyWith(
              color: AppColors.surface,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Track my all orders',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.surface.withValues(alpha: 0.72),
              fontSize: 12,
            ),
          ),
        ],
      ),
    ],
  );
}

class _StatusSummary extends StatelessWidget {
  final List<OrderModel> orders;
  final OrderStatus? selectedStatus;
  final ValueChanged<OrderStatus?> onSelected;

  const _StatusSummary({
    required this.orders,
    required this.selectedStatus,
    required this.onSelected,
  });

  int _count(OrderStatus status) {
    if (status == OrderStatus.outForDelivery) {
      return orders
          .where(
            (order) =>
                order.status == OrderStatus.outForDelivery ||
                order.status == OrderStatus.onTheWay,
          )
          .length;
    }
    return orders.where((order) => order.status == status).length;
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      (OrderStatus.pending, Icons.access_time_rounded, 'Pending'),
      (OrderStatus.confirmed, Icons.description_outlined, 'Confirmed'),
      (OrderStatus.outForDelivery, Icons.directions_bike_rounded, 'On the Way'),
      (OrderStatus.delivered, Icons.inventory_2_outlined, 'Delivered'),
      (OrderStatus.cancelled, Icons.assignment_late_outlined, 'Cancelled'),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.spaceMd,
        vertical: AppSpacing.spaceLg,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.08),
            offset: Offset(0, 4),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.orderIconLavender,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.work_outline_rounded,
                  color: AppColors.ordersHeader,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.spaceMd),
              Text(
                'My Orders',
                style: AppTypography.h4.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: items.map((item) {
              final selected = selectedStatus == item.$1;
              final color = _statusColor(item.$1);
              final count = _count(item.$1);
              final countStr = count > 99 ? '100+' : '$count';

              return Expanded(
                child: InkWell(
                  onTap: () => onSelected(selected ? null : item.$1),
                  borderRadius: AppRadius.borderSm,
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: _statusBackground(item.$1),
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(color: color, width: 2)
                              : null,
                        ),
                        child: Icon(item.$2, size: 17, color: color),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        child: Text(
                          item.$3,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.orderLabel,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        countStr,
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _OrderControls extends StatelessWidget {
  final TextEditingController controller;
  final OrderStatus? selectedStatus;
  final ValueChanged<String> onSearch;
  final ValueChanged<OrderStatus?> onStatusChanged;

  const _OrderControls({
    required this.controller,
    required this.selectedStatus,
    required this.onSearch,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        flex: 65,
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border, width: 1.2),
          ),
          child: TextField(
            controller: controller,
            onChanged: onSearch,
            textAlignVertical: TextAlignVertical.center,
            style: AppTypography.bodyMedium,
            decoration: InputDecoration(
              hintText: 'search by order number',
              hintStyle: AppTypography.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
              filled: true,
              fillColor: AppColors.surface,
              focusColor: Colors.transparent,
              hoverColor: Colors.transparent,
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ),
      const SizedBox(width: AppSpacing.spaceSm),
      Expanded(
        flex: 35,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.spaceMd),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border, width: 1.2),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<OrderStatus?>(
              value: selectedStatus,
              isExpanded: true,
              dropdownColor: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              focusColor: Colors.transparent,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All Orders')),
                ...webOrderStatusFilters.map(
                  (filter) => DropdownMenuItem(
                    value: filter.$1,
                    child: Text(filter.$2),
                  ),
                ),
              ],
              onChanged: onStatusChanged,
            ),
          ),
        ),
      ),
    ],
  );
}

Color _statusColor(OrderStatus status) => switch (status) {
  OrderStatus.pending => AppColors.statusPendingForeground,
  OrderStatus.confirmed => AppColors.statusConfirmedForeground,
  OrderStatus.outForDelivery ||
  OrderStatus.onTheWay => AppColors.statusOnTheWayForeground,
  OrderStatus.delivered => AppColors.statusDeliveredForeground,
  OrderStatus.cancelled => AppColors.statusCancelledForeground,
  _ => AppColors.textSecondary,
};

Color _statusBackground(OrderStatus status) => switch (status) {
  OrderStatus.pending => AppColors.statusPendingBg,
  OrderStatus.confirmed => AppColors.statusConfirmedBg,
  OrderStatus.outForDelivery ||
  OrderStatus.onTheWay => AppColors.statusOnTheWayBg,
  OrderStatus.delivered => AppColors.statusDeliveredBg,
  OrderStatus.cancelled => AppColors.statusCancelledBg,
  _ => AppColors.surfaceSecondary,
};

class _PaginationFooter extends StatelessWidget {
  final int totalCount;
  final int currentPage;
  final int totalPages;
  final int pageSize;
  final ValueChanged<int> onPageChanged;

  const _PaginationFooter({
    required this.totalCount,
    required this.currentPage,
    required this.totalPages,
    required this.pageSize,
    required this.onPageChanged,
  });

  Widget _buildArrowButton({
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    final enabled = onTap != null;
    return Material(
      color: enabled ? AppColors.border : AppColors.surfaceSecondary,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 28,
          height: 28,
          child: Icon(
            icon,
            size: 16,
            color: enabled ? AppColors.textSecondary : AppColors.textMuted,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final start = totalCount == 0 ? 0 : (currentPage - 1) * pageSize + 1;
    final end = (currentPage * pageSize).clamp(0, totalCount);

    return Container(
      color: AppColors.surfaceSecondary,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.spaceLg,
        vertical: 6,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Showing $start-$end of $totalCount orders',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          _buildArrowButton(
            icon: Icons.arrow_back_rounded,
            onTap: currentPage > 1
                ? () => onPageChanged(currentPage - 1)
                : null,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.spaceSm),
            child: Text(
              '$currentPage of $totalPages',
              style: AppTypography.caption.copyWith(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _buildArrowButton(
            icon: Icons.arrow_forward_rounded,
            onTap: currentPage < totalPages
                ? () => onPageChanged(currentPage + 1)
                : null,
          ),
        ],
      ),
    );
  }
}
