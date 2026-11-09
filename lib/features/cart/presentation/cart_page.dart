import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/bottom_nav/mediboy_bottom_nav.dart';
import '../../address/presentation/delivery_addresses_sheet.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../prescriptions/presentation/providers/prescription_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/checkout_provider.dart';
import '../../../app/router/route_names.dart';
import '../../../features/product/domain/models/product_model.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/auth_required_state.dart';
import '../../pharmacy/domain/models/pharmacy_model.dart';

final cartPharmaciesProvider = FutureProvider.family<List<PharmacyModel>, bool>((
  ref,
  selfPickup,
) async {
  ref.watch(homeDataRevisionProvider);
  final cartItems = ref.watch(cartProvider.select((state) => state.items));
  if (cartItems.isEmpty) return const <PharmacyModel>[];

  final activeAddress = await ref
      .watch(addressRepositoryProvider)
      .getActiveAddress();
  final zoneId = (activeAddress?.zoneId?.isNotEmpty ?? false)
      ? activeAddress!.zoneId!
      : '1';
  debugPrint(
    '[Pharmacy Flow] Active Zone ID: $zoneId (Address: ${activeAddress?.fullAddressText})',
  );

  var servicePharmacies = await ref
      .watch(homeApiPharmacyRepositoryProvider)
      .getNearestPharmacies();

  if (servicePharmacies.isEmpty) {
    try {
      final catalog = ref.read(catalogApiServiceProvider);
      final rows = await catalog.servicePharmacies(zoneId);
      servicePharmacies = rows
          .map((json) => servicePharmacyFromApi(json, zoneId))
          .where((p) => p.id.isNotEmpty)
          .toList();
    } catch (e) {
      debugPrint('[Pharmacy Flow] Fallback servicePharmacies failed: $e');
    }
  }

  debugPrint(
    '[Pharmacy Flow] Service Pharmacies found: ${servicePharmacies.length}, IDs: ${servicePharmacies.map((p) => p.id).toList()}',
  );

  if (servicePharmacies.isEmpty) return const <PharmacyModel>[];

  final validPharmacyIds = servicePharmacies
      .map((p) => p.id.trim())
      .where((id) => id.isNotEmpty)
      .toList();

  if (validPharmacyIds.isEmpty) {
    debugPrint('[Pharmacy Flow] No valid pharmacy IDs found.');
    return const <PharmacyModel>[];
  }

  final byId = {
    for (final pharmacy in servicePharmacies) pharmacy.id: pharmacy,
  };

  final rows = await ref
      .watch(commerceApiServiceProvider)
      .availablePharmacies(
        pharmacyIds: validPharmacyIds.map((id) => id.toString()).toList(),
        pickupType: selfPickup ? 'pickup' : 'home_delivery',
        products: checkoutProductInputs(cartItems),
      );

  return rows
      .map((row) {
        final nested = row['pharmacy'];
        final id =
            (row['pharmacy_id'] ??
                    (nested is Map ? nested['id'] : null) ??
                    row['id'])
                ?.toString();
        return availablePharmacyFromApi(
          row,
          id == null ? null : byId[id],
          defaultZoneId: zoneId,
        );
      })
      .whereType<PharmacyModel>()
      .toList(growable: false);
});

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  String _selectedDeliveryType = 'Home Delivery'; // 'Home Delivery' or 'Pickup'
  String? _selectedPharmacyId;
  PharmacyModel? _selectedPharmacy;
  double? _selectedDeliveryFee;
  String _selectedPriority = 'standard';
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<CartState>(cartProvider, (previous, next) {
      if (previous == null || identical(previous.items, next.items)) return;
      if (_selectedPharmacyId == null && _selectedPharmacy == null) return;
      setState(() {
        _selectedPharmacyId = null;
        _selectedPharmacy = null;
        _selectedPriority = 'standard';
        _selectedDeliveryFee = null;
      });
    });
    final cartState = ref.watch(cartProvider);
    final authState = ref.watch(authStateProvider);
    final cartItemsList = List.from(cartState.items);
    final totalItemCount = cartState.uniqueItemCount;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.goNamed(RouteNames.home);
            }
          },
        ),
        title: const Text('Cart'),
      ),
      body: SafeArea(
        child: authState.status != AuthStatus.authenticated
            ? AuthRequiredState(
                title: 'Sign in to view your cart',
                description:
                    'To view your cart and continue checkout, please log in or create an account.',
                onSignIn: () => context.goNamed(RouteNames.login),
              )
            : ColoredBox(
                key: const Key('cart-full-page-body'),
                color: AppColors.surface,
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

                    const _MedicineDeliveryNotice(),

                    if (cartState.errorMessage != null)
                      MaterialBanner(
                        content: Text(cartState.errorMessage!),
                        actions: [
                          TextButton.icon(
                            onPressed: () =>
                                ref.read(cartProvider.notifier).refresh(),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),

                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.surfaceSecondary,
                    ),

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
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final item = cartItemsList[index];

                                  final cartItem = item as dynamic;
                                  final p = cartItem.product as ProductModel;
                                  final quantity = cartItem.quantity as int;
                                  final strength = p.strength.trim();
                                  var brand = p.brandName.trim();
                                  if (brand.isEmpty) brand = p.name.trim();
                                  if (brand.endsWith('-')) {
                                    brand = brand
                                        .substring(0, brand.length - 1)
                                        .trim();
                                  }
                                  final displayName = p.name.contains(' - ')
                                      ? p.name
                                      : (strength.isNotEmpty
                                          ? '$brand - $strength'
                                          : brand);
                                  return _buildItemCard(
                                    id: p.id,
                                    name: displayName,
                                    strength: p.strength,
                                    type: p.form,
                                    unitMrp: p.mrp,
                                    quantity: quantity,
                                    totalPrice: p.mrp * quantity,
                                    imageUrl: p.imageUrl,
                                    onAddMore: () {
                                      context.pushNamed(
                                        RouteNames.productDetail,
                                        pathParameters: {'id': p.id},
                                      );
                                    },
                                    onRemove: () => _confirmRemove(p.id),
                                  );
                                },
                              ),
                            ),
                    ),

                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.surfaceSecondary,
                    ),

                    // ==========================================
                    // ZONE 3: BOTTOM SECTION — FIXED (does not scroll)
                    // ==========================================
                    _CartBottomFooter(
                      mrpTotal: cartState.mrpTotal,
                      selectedDeliveryType: _selectedDeliveryType,
                      hasSelectedPharmacy: _selectedPharmacyId != null,
                      selectedPharmacy: _selectedPharmacy,
                      deliveryFee: _selectedDeliveryFee,
                      onDeliveryTypeChanged: (type) {
                        setState(() {
                          _selectedDeliveryType = type;
                          if (type == 'Pickup') {
                            _selectedDeliveryFee = 0.0;
                          }
                        });
                      },
                      onFindPharmacy: _showPharmacyPicker,
                      onCheckout: _continueToCheckout,
                    ),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: MediboyBottomNav(
        currentIndex: 1,
        cartBadge: totalItemCount,
        showAuthenticatedBadges: authState.status == AuthStatus.authenticated,
        onTap: (index) => _handleNavigation(
          context,
          index,
          authState.status == AuthStatus.authenticated,
        ),
      ),
    );
  }

  Future<void> _showPharmacyPicker() async {
    final selection = await AppModalSheet.show<_PharmacySelection>(
      context: context,
      title: 'Suggest Pharmacy',
      subtitle: 'Pharmacies that can fulfill the items in your cart.',
      child: _PharmacyPickerSheet(
        initialPharmacyId: _selectedPharmacyId,
        initialPriority: _selectedPriority,
        selfPickup: _selectedDeliveryType == 'Pickup',
        pharmacyTotal: ref.read(cartProvider).subtotal,
      ),
    );
    if (selection == null || !mounted) return;
    setState(() {
      _selectedPharmacyId = selection.pharmacyId;
      _selectedPharmacy = selection.pharmacy;
      _selectedPriority = selection.priority;
      _selectedDeliveryFee = selection.deliveryFee;
    });
    _continueToCheckout();
  }

  void _continueToCheckout() {
    final pharmacyId = _selectedPharmacyId;
    final pharmacy = _selectedPharmacy;
    if (pharmacyId == null || pharmacy == null) return;
    ref.read(prescriptionProvider.notifier).clearSelection();
    ref.read(cartCheckoutDraftProvider.notifier).state = CartCheckoutDraft(
      pharmacyId: pharmacyId,
      pharmacy: pharmacy,
      selfPickup: _selectedDeliveryType == 'Pickup',
      priority: _selectedPriority,
      deliveryFee: _selectedDeliveryFee,
    );
    context.pushNamed(RouteNames.checkout);
  }

  Future<void> _confirmRemove(String productId) async {
    final confirmed = await AppModalSheet.show<bool>(
      context: context,
      title: 'Remove cart item?',
      subtitle: 'Are you sure you want to delete this item from your cart?',
      isDismissible: false,
      child: Builder(
        builder: (sheetContext) => Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(sheetContext).pop(false),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: AppSpacing.spaceMd),
            Expanded(
              child: ElevatedButton(
                onPressed: () => Navigator.of(sheetContext).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.statusCancelledForeground,
                  foregroundColor: AppColors.surface,
                ),
                child: const Text('Delete'),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(cartProvider.notifier).removeFromCart(productId);
  }

  Widget _buildEmptyCart(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.spaceXl),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - AppSpacing.spaceXxl).clamp(
              0,
              double.infinity,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceSecondary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  size: 48,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Your Cart is Empty',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Explore available medicines and add items to your cart.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall,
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
      ),
    );
  }

  Widget _buildItemCard({
    required String id,
    required String name,
    required String strength,
    required String type,
    required double unitMrp,
    required int quantity,
    required double totalPrice,
    String? imageUrl,
    required VoidCallback onAddMore,
    required VoidCallback onRemove,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowSubtle,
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
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyMedium.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: onRemove,
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.statusCancelledForeground,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                      if (type.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          type.trim().toLowerCase(),
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        'Unit Mrp : ৳ ${unitMrp == unitMrp.roundToDouble() ? unitMrp.toStringAsFixed(0) : unitMrp.toStringAsFixed(2)}   QTY : $quantity',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),

                      Row(
                        children: [
                          OutlinedButton(
                            onPressed: onAddMore,
                            style: OutlinedButton.styleFrom(
                              minimumSize: Size.zero,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.spaceMd,
                                vertical: AppSpacing.spaceXs,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              foregroundColor: AppColors.textPrimary,
                              side: const BorderSide(
                                color: AppColors.borderStrong,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadius.borderSm,
                              ),
                              textStyle: AppTypography.caption.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            child: const Text('Add More'),
                          ),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Total: ${CurrencyFormatter.format(totalPrice)}',
                                  style: AppTypography.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _handleNavigation(
    BuildContext context,
    int index,
    bool isAuthenticated,
  ) {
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

  const _CartTopHeader({required this.totalItemCount, required this.onClose});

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
                  color: AppColors.surfaceSecondary,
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
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Review your items and proceed to checkout',
            style: AppTypography.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _MedicineDeliveryNotice extends StatelessWidget {
  const _MedicineDeliveryNotice();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.spaceLg,
        0,
        AppSpacing.spaceLg,
        AppSpacing.spaceMd,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.spaceMd),
        decoration: const BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: AppRadius.borderMd,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.local_shipping_outlined,
              color: AppColors.primary,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Medicine delivery',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.spaceXs),
                  Text(
                    'Choose a pharmacy that can fulfill your cart to continue.',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// =========================================================================
/// 3. Bottom Section — FIXED Widget
/// =========================================================================
class _CartBottomFooter extends StatelessWidget {
  final double mrpTotal;
  final String selectedDeliveryType;
  final bool hasSelectedPharmacy;
  final PharmacyModel? selectedPharmacy;
  final double? deliveryFee;
  final ValueChanged<String> onDeliveryTypeChanged;
  final VoidCallback onFindPharmacy;
  final VoidCallback onCheckout;

  const _CartBottomFooter({
    required this.mrpTotal,
    required this.selectedDeliveryType,
    required this.hasSelectedPharmacy,
    this.selectedPharmacy,
    this.deliveryFee,
    required this.onDeliveryTypeChanged,
    required this.onFindPharmacy,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CartSummaryRow(label: 'MRP Total', value: mrpTotal),
          if (selectedPharmacy != null) ...[
            _CartSummaryRow(
              label: 'Pharmacy Offer (${selectedPharmacy!.name})',
              value: selectedPharmacy!.offerTotal ?? mrpTotal,
            ),
            _CartSummaryRow(label: 'Delivery Fee', value: deliveryFee ?? 0),
            const Divider(height: 12),
            _CartSummaryRow(
              label: 'Gross Total',
              value:
                  (selectedPharmacy!.offerTotal ?? mrpTotal) +
                  (deliveryFee ?? 0),
              isBold: true,
            ),
          ] else ...[
            Text(
              'Find and select a pharmacy to see its offer.',
              style: AppTypography.caption,
            ),
          ],
          const SizedBox(height: AppSpacing.spaceMd),
          Text(
            'Delivery Type:',
            style: AppTypography.bodySmall.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.spaceSm),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => onDeliveryTypeChanged('Home Delivery'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 6,
                    ),
                    decoration: BoxDecoration(
                      color: selectedDeliveryType == 'Home Delivery'
                          ? AppColors.primary
                          : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.primary, width: 1.5),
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
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 6,
                    ),
                    decoration: BoxDecoration(
                      color: selectedDeliveryType == 'Pickup'
                          ? AppColors.primary
                          : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.borderStrong,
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
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Pickup',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: selectedDeliveryType == 'Pickup'
                                  ? Colors.white
                                  : AppColors.textSecondary,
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
          const SizedBox(height: AppSpacing.spaceMd),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: hasSelectedPharmacy ? onCheckout : null,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 44),
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.surfaceSecondary,
                    elevation: 0,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.borderMd,
                    ),
                  ),
                  child: const Text('Checkout'),
                ),
              ),
              const SizedBox(width: AppSpacing.spaceSm),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onFindPharmacy,
                  icon: const Icon(Icons.storefront_outlined, size: 18),
                  label: const Text('Find Pharmacy'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 44),
                    backgroundColor: AppColors.statusDeliveredForeground,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.borderMd,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PharmacySelection {
  final String pharmacyId;
  final PharmacyModel pharmacy;
  final String priority;
  final double? deliveryFee;

  const _PharmacySelection({
    required this.pharmacyId,
    required this.pharmacy,
    required this.priority,
    this.deliveryFee,
  });
}

class _PharmacyPickerSheet extends ConsumerStatefulWidget {
  final String? initialPharmacyId;
  final String initialPriority;
  final bool selfPickup;
  final double pharmacyTotal;

  const _PharmacyPickerSheet({
    required this.initialPharmacyId,
    required this.initialPriority,
    required this.selfPickup,
    required this.pharmacyTotal,
  });

  @override
  ConsumerState<_PharmacyPickerSheet> createState() =>
      _PharmacyPickerSheetState();
}

class _PharmacyPickerSheetState extends ConsumerState<_PharmacyPickerSheet> {
  late String? _selectedPharmacyId = widget.initialPharmacyId;
  late String _priority = widget.initialPriority;
  final PageController _pageController = PageController();
  int _currentPage = 0;
  List<DeliveryServiceFee> _serviceTypeFees = [];
  double? _calculatedDeliveryFee;
  bool _isCalculatingDeliveryFee = false;
  String? _deliveryFeeError;

  @override
  void initState() {
    super.initState();
    if (_selectedPharmacyId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _calculateDeliveryFee(_selectedPharmacyId!);
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _calculateDeliveryFee(String pharmacyId) async {
    if (widget.selfPickup) {
      if (mounted) {
        setState(() {
          _calculatedDeliveryFee = 0.0;
          _isCalculatingDeliveryFee = false;
          _deliveryFeeError = null;
        });
      }
      return;
    }

    final pharmacies =
        ref.read(cartPharmaciesProvider(widget.selfPickup)).valueOrNull ??
        const [];
    PharmacyModel? pharmacy;
    for (final p in pharmacies) {
      if (p.id == pharmacyId) {
        pharmacy = p;
        break;
      }
    }
    if (pharmacy == null) return;

    final activeAddress = await ref
        .read(addressRepositoryProvider)
        .getActiveAddress();
    final dropZoneId = (activeAddress?.zoneId?.isNotEmpty ?? false)
        ? activeAddress!.zoneId!
        : '1';
    final pickZoneId = (pharmacy.zoneId?.isNotEmpty ?? false)
        ? pharmacy.zoneId!
        : dropZoneId;

    if (mounted) {
      setState(() {
        _isCalculatingDeliveryFee = true;
        _deliveryFeeError = null;
      });
    }

    try {
      final cartItems = ref.read(cartProvider).items;
      final response = await ref
          .read(commerceApiServiceProvider)
          .deliveryFee(
            pharmacyId: pharmacy.id,
            pickZoneId: pickZoneId,
            dropZoneId: dropZoneId,
            products: checkoutProductInputs(cartItems),
          );

      final fees = parseDeliveryServiceFees(response);
      DeliveryServiceFee? selectedFee;
      for (final f in fees) {
        if (f.serviceType == _priority.toLowerCase()) {
          selectedFee = f;
          break;
        }
      }
      selectedFee ??= fees.isNotEmpty ? fees.first : null;

      if (mounted) {
        setState(() {
          _serviceTypeFees = fees;
          _calculatedDeliveryFee = selectedFee?.deliveryCharge ?? 0.0;
          _isCalculatingDeliveryFee = false;
          _deliveryFeeError = null;
        });
      }
    } catch (e) {
      debugPrint('[API #37 Error] Delivery fee calculation error: $e');
      if (mounted) {
        setState(() {
          _isCalculatingDeliveryFee = false;
          _deliveryFeeError = e is ApiException
              ? e.message
              : 'Unable to calculate delivery fee.';
        });
      }
    }
  }

  void _onPharmacySelected(PharmacyModel pharmacy) {
    setState(() => _selectedPharmacyId = pharmacy.id);
    _calculateDeliveryFee(pharmacy.id);
  }

  Future<void> _handleChangeAddress() async {
    await DeliveryAddressesSheet.show(context);
    if (mounted) {
      ref.invalidate(cartPharmaciesProvider(widget.selfPickup));
      if (_selectedPharmacyId != null) {
        _calculateDeliveryFee(_selectedPharmacyId!);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pharmaciesAsync = ref.watch(
      cartPharmaciesProvider(widget.selfPickup),
    );
    final pharmaciesList =
        pharmaciesAsync.valueOrNull ?? const <PharmacyModel>[];

    PharmacyModel? selectedPharmacy;
    for (final pharmacy in pharmaciesList) {
      if (pharmacy.id == _selectedPharmacyId) {
        selectedPharmacy = pharmacy;
        break;
      }
    }

    DeliveryServiceFee? standardFee;
    DeliveryServiceFee? expressFee;
    for (final f in _serviceTypeFees) {
      if (f.serviceType == 'standard') standardFee = f;
      if (f.serviceType == 'express') expressFee = f;
    }
    standardFee ??= _serviceTypeFees.isNotEmpty ? _serviceTypeFees.first : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pharmaciesAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.spaceLg),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (err, _) => Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.spaceMd),
            child: Column(
              children: [
                Text(
                  err is ApiException
                      ? err.message
                      : 'Unable to find pharmacy for your current location.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.statusCancelledForeground,
                  ),
                ),
                const SizedBox(height: AppSpacing.spaceMd),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _handleChangeAddress,
                      icon: const Icon(Icons.location_on_outlined, size: 16),
                      label: const Text('Change Address'),
                    ),
                    const SizedBox(width: AppSpacing.spaceSm),
                    OutlinedButton.icon(
                      onPressed: () => ref.invalidate(
                        cartPharmaciesProvider(widget.selfPickup),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          data: (pharmacies) => pharmacies.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.spaceMd,
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Items in your cart are currently out of stock in nearby pharmacies.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.spaceMd),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _handleChangeAddress,
                            icon: const Icon(
                              Icons.location_on_outlined,
                              size: 16,
                            ),
                            label: const Text('Change Address'),
                          ),
                          const SizedBox(width: AppSpacing.spaceSm),
                          OutlinedButton.icon(
                            onPressed: () => ref.invalidate(
                              cartPharmaciesProvider(widget.selfPickup),
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              : SuggestedPharmacyCarousel(
                  pharmacies: pharmacies,
                  controller: _pageController,
                  currentPage: _currentPage,
                  pharmacyTotal: widget.pharmacyTotal,
                  selectedPharmacyId: _selectedPharmacyId,
                  onPageChanged: (index) =>
                      setState(() => _currentPage = index),
                  onSelect: _onPharmacySelected,
                ),
        ),
        const SizedBox(height: AppSpacing.spaceLg),
        Row(
          children: [
            const Icon(
              Icons.local_shipping_outlined,
              color: AppColors.primary,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.spaceSm),
            Text('Delivery Fee', style: AppTypography.h4),
          ],
        ),
        const SizedBox(height: AppSpacing.spaceSm),
        if (widget.selfPickup)
          _DeliveryServiceTypeCard(
            width: double.infinity,
            icon: Icons.storefront_outlined,
            title: 'Self Pickup',
            time: 'Pick up at store',
            fee: 0,
            isSelected: true,
            isLoading: false,
            onTap: null,
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _DeliveryServiceTypeCard(
                  width: 220,
                  icon: Icons.local_shipping_outlined,
                  title: 'Standard',
                  time: standardFee?.estDeliveryTime ?? '2-3hr',
                  fee: selectedPharmacy == null
                      ? null
                      : (standardFee?.deliveryCharge ?? _calculatedDeliveryFee),
                  isSelected: _priority == 'standard',
                  isLoading: _isCalculatingDeliveryFee,
                  onTap: () {
                    setState(() {
                      _priority = 'standard';
                      if (standardFee != null) {
                        _calculatedDeliveryFee = standardFee.deliveryCharge;
                      }
                    });
                    if (_selectedPharmacyId != null &&
                        standardFee == null &&
                        !_isCalculatingDeliveryFee) {
                      _calculateDeliveryFee(_selectedPharmacyId!);
                    }
                  },
                ),
                const SizedBox(width: AppSpacing.spaceSm),
                _DeliveryServiceTypeCard(
                  width: 220,
                  icon: Icons.bolt_outlined,
                  title: 'Express',
                  time: expressFee?.estDeliveryTime ?? '1-2hr',
                  fee: selectedPharmacy == null
                      ? null
                      : expressFee?.deliveryCharge,
                  isSelected: _priority == 'express',
                  isLoading: _isCalculatingDeliveryFee,
                  onTap: () {
                    setState(() {
                      _priority = 'express';
                      if (expressFee != null) {
                        _calculatedDeliveryFee = expressFee.deliveryCharge;
                      }
                    });
                    if (_selectedPharmacyId != null &&
                        expressFee == null &&
                        !_isCalculatingDeliveryFee) {
                      _calculateDeliveryFee(_selectedPharmacyId!);
                    }
                  },
                ),
                const SizedBox(width: AppSpacing.spaceSm),
                const _DeliveryServiceTypeCard(
                  width: 220,
                  icon: Icons.access_time_rounded,
                  title: 'Instant',
                  time: 'Not available',
                  fee: null,
                  isSelected: false,
                  isUnavailable: true,
                  isLoading: false,
                  onTap: null,
                ),
              ],
            ),
          ),
        if (_deliveryFeeError != null) ...[
          const SizedBox(height: AppSpacing.spaceXs),
          Text(
            _deliveryFeeError!,
            style: AppTypography.caption.copyWith(
              color: AppColors.statusCancelledForeground,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.spaceLg),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ),
            const SizedBox(width: AppSpacing.spaceSm),
            Expanded(
              child: ElevatedButton(
                onPressed: selectedPharmacy == null
                    ? null
                    : () => Navigator.of(context).pop(
                        _PharmacySelection(
                          pharmacyId: selectedPharmacy!.id,
                          pharmacy: selectedPharmacy,
                          priority: _priority,
                          deliveryFee: widget.selfPickup
                              ? 0.0
                              : _calculatedDeliveryFee,
                        ),
                      ),
                child: const Text('Checkout'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SuggestedPharmacyCard extends StatelessWidget {
  final PharmacyModel pharmacy;
  final double pharmacyTotal;
  final bool isSelected;
  final VoidCallback onSelect;

  const _SuggestedPharmacyCard({
    required this.pharmacy,
    required this.pharmacyTotal,
    required this.isSelected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    const selectedGreen = Color(0xFF006A4E);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.spaceSm),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFF0FDF4) : AppColors.surface,
        borderRadius: AppRadius.borderMd,
        border: Border.all(
          color: isSelected ? selectedGreen : AppColors.border,
          width: isSelected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSelect,
        borderRadius: AppRadius.borderMd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ColoredBox(
              color: AppColors.surfaceSecondary,
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: AppDimensions.pharmacyCardImageAspectRatio,
                    child: AppImage(
                      key: const Key('suggested-pharmacy-api-image'),
                      imageUrl: pharmacy.imageUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      fallbackAsset: 'assets/images/nearby_pharmacy.png',
                      fallbackIcon: Icons.local_pharmacy_outlined,
                      fallbackBgColor: AppColors.primaryLight,
                      useDefaultFallbackAsset: false,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        boxShadow: AppElevation.elevationLow,
                      ),
                      child: Icon(
                        isSelected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        size: 20,
                        color: isSelected ? selectedGreen : AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.spaceSm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pharmacy.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.spaceXs),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_outlined,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: AppSpacing.spaceXs),
                        Expanded(
                          child: Text(
                            pharmacy.hours.isNotEmpty
                                ? pharmacy.hours
                                : 'Available now',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.statusCancelledForeground,
                        ),
                        const SizedBox(width: AppSpacing.spaceXs),
                        Expanded(
                          child: Text(
                            pharmacy.address.isNotEmpty
                                ? pharmacy.address
                                : 'Service zone pharmacy',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      pharmacy.offerTotal == null
                          ? 'Offer unavailable'
                          : 'Total: ${pharmacy.offerTotal!.toStringAsFixed(2)} Tk',
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.spaceXs),
                    SizedBox(
                      width: double.infinity,
                      child: isSelected
                          ? ElevatedButton.icon(
                              onPressed: onSelect,
                              icon: const Icon(
                                Icons.check_circle_outline,
                                size: 16,
                                color: Colors.white,
                              ),
                              label: const Text(
                                'Selected',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: selectedGreen,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            )
                          : OutlinedButton(
                              onPressed: onSelect,
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text('Select pharmacy'),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

@visibleForTesting
class SuggestedPharmacyCarousel extends StatelessWidget {
  final List<PharmacyModel> pharmacies;
  final PageController controller;
  final int currentPage;
  final double pharmacyTotal;
  final String? selectedPharmacyId;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<PharmacyModel> onSelect;

  const SuggestedPharmacyCarousel({
    super.key,
    required this.pharmacies,
    required this.controller,
    required this.currentPage,
    required this.pharmacyTotal,
    required this.selectedPharmacyId,
    required this.onPageChanged,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final carouselHeight = 285.0 + ((textScale - 1).clamp(0, 2) * 120);
    return Column(
      children: [
        SizedBox(
          height: carouselHeight,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PageView.builder(
                key: const Key('suggested-pharmacy-carousel'),
                controller: controller,
                itemCount: pharmacies.length,
                onPageChanged: onPageChanged,
                itemBuilder: (context, index) {
                  final pharmacy = pharmacies[index];
                  return _SuggestedPharmacyCard(
                    pharmacy: pharmacy,
                    pharmacyTotal: pharmacyTotal,
                    isSelected: selectedPharmacyId == pharmacy.id,
                    onSelect: () => onSelect(pharmacy),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.spaceSm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            pharmacies.length,
            (index) => AnimatedContainer(
              key: Key('suggested-pharmacy-dot-$index'),
              duration: const Duration(milliseconds: 200),
              width: index == currentPage ? 16 : 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: index == currentPage
                    ? AppColors.primary
                    : AppColors.borderStrong,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeliveryServiceTypeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String time;
  final double? fee;
  final bool isSelected;
  final bool isLoading;
  final bool isUnavailable;
  final double? width;
  final VoidCallback? onTap;

  const _DeliveryServiceTypeCard({
    required this.icon,
    required this.title,
    required this.time,
    required this.fee,
    required this.isSelected,
    this.isLoading = false,
    this.isUnavailable = false,
    this.width,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const selectedGreen = Color(0xFF006A4E);
    final isClickable = !isUnavailable && onTap != null;

    final Color bgColor;
    final Color borderColor;
    final Color iconColor;
    final Color titleColor;
    final Color timeColor;
    final Color feeColor;

    if (isUnavailable) {
      bgColor = const Color(0xFFF8FAFC);
      borderColor = const Color(0xFFE2E8F0);
      iconColor = const Color(0xFF94A3B8);
      titleColor = const Color(0xFF1E293B);
      timeColor = const Color(0xFF94A3B8);
      feeColor = const Color(0xFF94A3B8);
    } else if (isSelected) {
      bgColor = selectedGreen;
      borderColor = selectedGreen;
      iconColor = Colors.white;
      titleColor = Colors.white;
      timeColor = Colors.white.withValues(alpha: 0.9);
      feeColor = Colors.white;
    } else {
      bgColor = AppColors.surface;
      borderColor = AppColors.border;
      iconColor = const Color(0xFF475569);
      titleColor = AppColors.textPrimary;
      timeColor = AppColors.textMuted;
      feeColor = AppColors.primary;
    }

    final cardContent = Container(
      width: width,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.spaceMd,
        vertical: AppSpacing.spaceMd,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppRadius.borderMd,
        border: Border.all(color: borderColor, width: isSelected ? 1.5 : 1),
      ),
      child: Row(
        mainAxisSize: width != null ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: AppSpacing.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
                Text(
                  time,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(color: timeColor),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.spaceXs),
          if (isLoading)
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: isSelected ? Colors.white : AppColors.primary,
              ),
            )
          else ...[
            Text(
              isUnavailable || fee == null
                  ? '--'
                  : fee == 0
                  ? 'Free'
                  : '${fee!.toStringAsFixed(2)} Tk',
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: feeColor,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: AppSpacing.spaceXs),
              const Icon(Icons.check, size: 18, color: Colors.white),
            ],
          ],
        ],
      ),
    );

    if (!isClickable) {
      return cardContent;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.borderMd,
      child: cardContent,
    );
  }
}

class _CartSummaryRow extends StatelessWidget {
  final String label;
  final double value;
  final bool isBold;

  const _CartSummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = isBold
        ? AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w700)
        : AppTypography.bodySmall;
    final formatted = '৳${value.abs().toStringAsFixed(2)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.spaceXs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: AppSpacing.spaceSm),
          Text(
            value < 0 ? '- $formatted' : formatted,
            style: style.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
