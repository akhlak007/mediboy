import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_names.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_nav/mediboy_bottom_nav.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../../core/widgets/order_card.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../domain/models/order_model.dart';

final orderFilterStatusProvider = StateProvider<OrderStatus?>((ref) => null);
final orderSearchQueryProvider = StateProvider<String>((ref) => '');

final ordersListProvider = FutureProvider<List<OrderModel>>((ref) async {
  return ref
      .watch(orderRepositoryProvider)
      .getOrders(
        filterStatus: ref.watch(orderFilterStatusProvider),
        searchQuery: ref.watch(orderSearchQueryProvider),
      );
});

class MyOrdersPage extends ConsumerStatefulWidget {
  const MyOrdersPage({super.key});

  @override
  ConsumerState<MyOrdersPage> createState() => _MyOrdersPageState();
}

class _MyOrdersPageState extends ConsumerState<MyOrdersPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedStatus = ref.watch(orderFilterStatusProvider);
    final ordersAsync = ref.watch(ordersListProvider);
    final cartItems = ref.watch(cartProvider).totalItemCount;
    final isAuthenticated =
        ref.watch(authStateProvider).status == AuthStatus.authenticated;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _OrdersHeader(onBack: () => context.goNamed(RouteNames.home)),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => ref.invalidate(ordersListProvider),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Transform.translate(
                        offset: const Offset(0, -18),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.spaceMd,
                          ),
                          child: Column(
                            children: [
                              _StatusSummary(
                                selectedStatus: selectedStatus,
                                onSelected: (status) =>
                                    ref
                                            .read(
                                              orderFilterStatusProvider
                                                  .notifier,
                                            )
                                            .state =
                                        status,
                              ),
                              const SizedBox(height: AppSpacing.spaceMd),
                              _OrderControls(
                                controller: _searchController,
                                selectedStatus: selectedStatus,
                                onSearch: (value) =>
                                    ref
                                            .read(
                                              orderSearchQueryProvider.notifier,
                                            )
                                            .state =
                                        value,
                                onStatusChanged: (value) =>
                                    ref
                                            .read(
                                              orderFilterStatusProvider
                                                  .notifier,
                                            )
                                            .state =
                                        value,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    ordersAsync.when(
                      data: (orders) => orders.isEmpty
                          ? SliverFillRemaining(
                              hasScrollBody: false,
                              child: EmptyState(
                                icon: Icons.assignment_outlined,
                                title: 'No Orders Found',
                                description:
                                    'No orders match your filter criteria.',
                                buttonLabel: 'Explore Medicines',
                                onAction: () =>
                                    context.goNamed(RouteNames.home),
                              ),
                            )
                          : SliverPadding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.spaceMd,
                                0,
                                AppSpacing.spaceMd,
                                AppSpacing.spaceXl,
                              ),
                              sliver: SliverList(
                                delegate: SliverChildListDelegate([
                                  ...orders.map(
                                    (order) => Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: AppSpacing.spaceMd,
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
                                          await ref
                                              .read(orderRepositoryProvider)
                                              .cancelOrder(order.orderNumber);
                                          ref.invalidate(ordersListProvider);
                                        },
                                      ),
                                    ),
                                  ),
                                  const _OrderGuide(),
                                  const SizedBox(height: AppSpacing.spaceLg),
                                  _PaginationFooter(orderCount: orders.length),
                                ]),
                              ),
                            ),
                      loading: () => SliverPadding(
                        padding: const EdgeInsets.all(AppSpacing.spaceMd),
                        sliver: SliverList.builder(
                          itemCount: 3,
                          itemBuilder: (_, __) => Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.spaceMd,
                            ),
                            child: LoadingSkeleton.card(height: 190),
                          ),
                        ),
                      ),
                      error: (_, __) => const SliverFillRemaining(
                        child: Center(child: Text('Error loading orders')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: MediboyBottomNav(
        currentIndex: 2,
        cartBadge: cartItems,
        orderBadge: 3,
        showAuthenticatedBadges: isAuthenticated,
        onTap: (index) => _navigate(context, index, isAuthenticated),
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
  Widget build(BuildContext context) {
    return Container(
      height: 112,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.spaceSm,
        AppSpacing.spaceSm,
        AppSpacing.spaceLg,
        AppSpacing.spaceXl,
      ),
      color: AppColors.primary,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            color: AppColors.surface,
          ),
          const SizedBox(width: AppSpacing.spaceXs),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.spaceSm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Orders',
                  style: AppTypography.h3.copyWith(color: AppColors.surface),
                ),
                Text(
                  'Track all your orders',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.surface.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusSummary extends StatelessWidget {
  final OrderStatus? selectedStatus;
  final ValueChanged<OrderStatus?> onSelected;

  const _StatusSummary({
    required this.selectedStatus,
    required this.onSelected,
  });

  static const _items = [
    (OrderStatus.pending, Icons.schedule_rounded, '1'),
    (OrderStatus.confirmed, Icons.receipt_long_rounded, '2'),
    (OrderStatus.onTheWay, Icons.delivery_dining_rounded, '5'),
    (OrderStatus.delivered, Icons.inventory_2_outlined, '100+'),
    (OrderStatus.cancelled, Icons.cancel_presentation_rounded, '3'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.spaceSm,
        AppSpacing.spaceMd,
        AppSpacing.spaceSm,
        AppSpacing.spaceLg,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.borderLg,
        boxShadow: AppElevation.elevationMedium,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.spaceSm),
              Text('My Orders', style: AppTypography.h4),
            ],
          ),
          const SizedBox(height: AppSpacing.spaceMd),
          Row(
            children: _items.map((item) {
              final selected = selectedStatus == item.$1;
              final color = _statusColor(item.$1);
              return Expanded(
                child: InkWell(
                  onTap: () => onSelected(selected ? null : item.$1),
                  borderRadius: AppRadius.borderMd,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: selected
                                ? color.withValues(alpha: 0.16)
                                : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: Icon(item.$2, size: 18, color: color),
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          child: Text(
                            item.$1.label,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(item.$3, style: AppTypography.caption),
                      ],
                    ),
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
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: TextField(
            controller: controller,
            onChanged: onSearch,
            style: AppTypography.bodySmall,
            decoration: InputDecoration(
              hintText: 'Search by order number',
              hintStyle: AppTypography.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.textMuted,
              ),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: EdgeInsets.zero,
              border: OutlineInputBorder(
                borderRadius: AppRadius.borderMd,
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.borderMd,
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.spaceSm),
        Expanded(
          child: PopupMenuButton<OrderStatus?>(
            onSelected: onStatusChanged,
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('All Status')),
              ...OrderStatus.values.map(
                (status) =>
                    PopupMenuItem(value: status, child: Text(status.label)),
              ),
            ],
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.spaceMd,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.borderMd,
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        selectedStatus?.label ?? 'All Status',
                        style: AppTypography.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OrderGuide extends StatelessWidget {
  const _OrderGuide();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.spaceMd),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final sections = [
            _GuideSection(
              title: 'Status steps',
              lines: const [
                'Pending',
                'Confirmed',
                'Processing',
                'On the way',
                'Delivered',
                'Cancelled',
              ],
            ),
            const _GuideSection(
              title: 'Payment status',
              lines: ['Paid', 'Partial', 'Pending', 'Failed', 'Refunded'],
            ),
            const _GuideSection(title: 'Prepaid', lines: ['Yes', 'No']),
            const _GuideSection(
              title: 'Payment method',
              lines: ['Cash on Delivery', 'Cash', 'Online'],
            ),
          ];
          return Wrap(
            spacing: AppSpacing.spaceLg,
            runSpacing: AppSpacing.spaceLg,
            children: sections
                .map(
                  (section) => SizedBox(
                    width: constraints.maxWidth > 560
                        ? (constraints.maxWidth - 48) / 4
                        : (constraints.maxWidth - 16) / 2,
                    child: section,
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }
}

class _GuideSection extends StatelessWidget {
  final String title;
  final List<String> lines;

  const _GuideSection({required this.title, required this.lines});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.bodySmall),
        const SizedBox(height: AppSpacing.spaceXs),
        ...lines.map(
          (line) => Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(
              '• $line',
              style: AppTypography.caption.copyWith(color: _guideColor(line)),
            ),
          ),
        ),
      ],
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  final int orderCount;

  const _PaginationFooter({required this.orderCount});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Showing 1–$orderCount of $orderCount orders',
            style: AppTypography.caption,
          ),
        ),
        IconButton.filledTonal(
          onPressed: null,
          icon: const Icon(Icons.arrow_back_rounded),
          iconSize: 18,
        ),
        Text('1 of 1', style: AppTypography.caption),
        IconButton.filledTonal(
          onPressed: null,
          icon: const Icon(Icons.arrow_forward_rounded),
          iconSize: 18,
        ),
      ],
    );
  }
}

Color _statusColor(OrderStatus status) => switch (status) {
  OrderStatus.pending => AppColors.statusPendingForeground,
  OrderStatus.confirmed => AppColors.statusConfirmedForeground,
  OrderStatus.onTheWay => AppColors.statusOnTheWayForeground,
  OrderStatus.delivered => AppColors.statusDeliveredForeground,
  OrderStatus.cancelled => AppColors.statusCancelledForeground,
  OrderStatus.processing => AppColors.statusProcessingForeground,
};

Color _guideColor(String label) {
  final value = label.toLowerCase();
  if (value.contains('deliver') || value == 'paid') {
    return AppColors.statusDeliveredForeground;
  }
  if (value.contains('cancel') || value.contains('fail')) {
    return AppColors.statusCancelledForeground;
  }
  if (value.contains('confirm')) return AppColors.statusConfirmedForeground;
  if (value.contains('process')) return AppColors.statusProcessingForeground;
  if (value.contains('way')) return AppColors.statusOnTheWayForeground;
  if (value.contains('pending') || value.contains('partial')) {
    return AppColors.statusPendingForeground;
  }
  return AppColors.textSecondary;
}
