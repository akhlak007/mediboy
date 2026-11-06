import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../../core/widgets/app_bar/mediboy_header.dart';
import '../../../core/widgets/bottom_nav/mediboy_bottom_nav.dart';
import '../../address/presentation/delivery_addresses_sheet.dart';
import '../../address/presentation/providers/address_provider.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../../../app/router/route_names.dart';

import '../../../core/widgets/app_image.dart';

class ProductDetailPage extends ConsumerStatefulWidget {
  final String productId;

  const ProductDetailPage({super.key, required this.productId});

  @override
  ConsumerState<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends ConsumerState<ProductDetailPage> {
  int? _quantity;

  @override
  void didUpdateWidget(covariant ProductDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productId != widget.productId) _quantity = null;
  }

  void _navigate(BuildContext context, int index, bool isAuthenticated) {
    if (index == 4 && !isAuthenticated) {
      context.goNamed(RouteNames.login);
      return;
    }
    final routes = [
      RouteNames.home,
      RouteNames.cart,
      RouteNames.orders,
      RouteNames.offers,
      RouteNames.profile,
    ];
    context.goNamed(routes[index]);
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productDetailDataProvider(widget.productId));

    final auth = ref.watch(authStateProvider);
    final address = ref.watch(activeAddressProvider).valueOrNull;
    final cart = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: MediboyHeader(
        activeLocationText: address == null
            ? 'Chasara, Fatullah'
            : '${address.area}, ${address.thana}',
        cartItemCount: cart.uniqueItemCount,
        cartTotalPrice: cart.grandTotal,
        isAuthenticated: auth.status == AuthStatus.authenticated,
        onChangeLocationTap: () => DeliveryAddressesSheet.show(context),
        onSearchTap: () => context.pushNamed(RouteNames.search),
        onCartTap: () => context.pushNamed(RouteNames.cart),
        onLoginTap: () => context.pushNamed(RouteNames.login),
        onNotificationTap: () => context.pushNamed(RouteNames.notifications),
      ),
      body: productAsync.when(
        data: (product) {
          if (product == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.spaceLg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.search_off_rounded,
                      size: 48,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: AppSpacing.spaceMd),
                    Text(
                      'Product not found',
                      style: AppTypography.h3,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.spaceSm),
                    Text(
                      'Unable to find the requested product details.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.spaceLg),
                    AppButton(
                      label: 'Retry',
                      onPressed: () => ref.invalidate(
                        productDetailDataProvider(widget.productId),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          final quantityOptions = product.cartQuantityOptions;
          final selectedQuantity = quantityOptions.contains(_quantity)
              ? _quantity!
              : quantityOptions.first;

          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              // Product Image Card
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 280),
                padding: const EdgeInsets.all(AppSpacing.spaceLg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.borderLg,
                  border: Border.all(color: AppColors.border),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: AppImage(
                        imageUrl: product.imageUrl,
                        fit: BoxFit.contain,
                      ),
                    ),
                    if (product.requiresPrescription == true ||
                        product.isColdChain)
                      Positioned(
                        top: 0,
                        left: 0,
                        child: Row(
                          children: [
                            if (product.requiresPrescription == true)
                              _buildIconBadge(
                                Icons.medication_liquid,
                                AppColors.accent,
                              ),
                            if (product.requiresPrescription == true &&
                                product.isColdChain)
                              const SizedBox(width: AppSpacing.spaceSm),
                            if (product.isColdChain)
                              _buildIconBadge(
                                Icons.ac_unit,
                                AppColors.secondary,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Product Info Card
              Container(
                padding: const EdgeInsets.all(AppSpacing.spaceLg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.borderLg,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title & Generic
                    Text(
                      product.catalogTitle,
                      style: AppTypography.h3.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        product.packSize,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (product.requiresPrescription == true) ...[
                      const SizedBox(height: AppSpacing.spaceSm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.spaceSm,
                          vertical: AppSpacing.spaceXs,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.statusCancelledBg,
                          borderRadius: AppRadius.borderSm,
                        ),
                        child: Text(
                          'Prescription Required',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.statusCancelledForeground,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.spaceLg),

                    // Details List
                    _buildDetailRow(
                      Icons.business,
                      product.manufacturer,
                      AppColors.statusDeliveredForeground,
                    ),
                    _buildDetailRow(
                      Icons.science,
                      'Generic: ${product.genericName}',
                      AppColors.accent,
                    ),
                    _buildDetailRow(
                      Icons.medication,
                      'Type : ${product.form}',
                      AppColors.statusOnTheWayForeground,
                    ),

                    const SizedBox(height: AppSpacing.spaceMd),
                    Row(
                      children: [
                        const Icon(
                          Icons.sell,
                          size: 16,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: AppSpacing.spaceSm),
                        if (product.offerPrice != null) ...[
                          Text(
                            CurrencyFormatter.format(product.mrp),
                            style: AppTypography.priceMRP,
                          ),
                          const SizedBox(width: AppSpacing.spaceSm),
                        ],
                        const SizedBox(width: AppSpacing.spaceSm),
                        Flexible(
                          child: Text(
                            CurrencyFormatter.format(
                              product.offerPrice ?? product.price,
                            ),
                            style: AppTypography.h3.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.spaceLg),

                    DropdownButtonFormField<int>(
                      key: ValueKey(
                        '${product.id}-${product.effectiveCartIncrement}',
                      ),
                      initialValue: selectedQuantity,
                      isExpanded: true,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.borderMd,
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: AppRadius.borderMd,
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: AppRadius.borderMd,
                          borderSide: const BorderSide(color: AppColors.primary),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.spaceLg,
                          vertical: AppSpacing.spaceMd,
                        ),
                      ),
                      items: quantityOptions
                          .map(
                            (quantity) => DropdownMenuItem(
                              value: quantity,
                              child: Text(
                                product.cartQuantityLabel(quantity),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value != null) setState(() => _quantity = value);
                      },
                    ),
                    const SizedBox(height: AppSpacing.spaceMd),

                    // Add to Cart Button
                    AppButton(
                      label: 'Add to Cart',
                      icon: Icons.shopping_cart_outlined,
                      onPressed: () async {
                        if (auth.status != AuthStatus.authenticated) {
                          context.goNamed(RouteNames.login);
                          return;
                        }
                        await ref
                            .read(cartProvider.notifier)
                            .addToCart(product, quantity: selectedQuantity);
                        if (!context.mounted) return;
                        final cartError = ref.read(cartProvider).errorMessage;
                        if (cartError != null) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(cartError)));
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${product.name} added to cart!'),
                            backgroundColor: AppColors.primary,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.spaceXl),

              // Description
              ProductDescriptionSection(description: product.description),
              const SizedBox(height: AppSpacing.spaceXl),

              // Disclaimer Block
              Container(
                padding: const EdgeInsets.all(AppSpacing.spaceMd),
                decoration: BoxDecoration(
                  color: AppColors.statusPendingBg.withValues(alpha: 0.5),
                  borderRadius: AppRadius.borderLg,
                  border: Border.all(
                    color: AppColors.statusPendingForeground.withValues(
                      alpha: 0.3,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: AppColors.statusPendingForeground,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Disclaimer',
                          style: AppTypography.h4.copyWith(
                            color: AppColors.statusPendingForeground,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.spaceXs),
                    Text(
                      'The information presented here is intended to be accurate, current, and comprehensive based on our best practices. However, it should not be construed as a substitute for professional medical consultation or advice.',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const ProductDetailSkeleton(),
        error: (error, __) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.spaceLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: AppColors.statusCancelledForeground,
                ),
                const SizedBox(height: AppSpacing.spaceMd),
                Text(
                  'Failed to load product details',
                  style: AppTypography.h3,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.spaceSm),
                Text(
                  error.toString().contains('ApiException') || error.toString().contains('Exception')
                      ? error.toString().replaceFirst(RegExp(r'^[A-Za-z]+Exception:?\s*'), '')
                      : 'Please check your connection and try again.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.spaceLg),
                AppButton(
                  label: 'Retry',
                  onPressed: () => ref.invalidate(
                    productDetailDataProvider(widget.productId),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: MediboyBottomNav(
        currentIndex: -1,
        cartBadge: cart.uniqueItemCount,
        orderBadge: 3,
        showAuthenticatedBadges: auth.status == AuthStatus.authenticated,
        onTap: (index) =>
            _navigate(context, index, auth.status == AuthStatus.authenticated),
      ),
    );
  }

  Widget _buildIconBadge(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Icon(icon, size: 14, color: color),
    );
  }

  Widget _buildDetailRow(IconData icon, String text, Color iconColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodySmall.copyWith(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class ProductDescriptionSection extends StatelessWidget {
  final String description;

  const ProductDescriptionSection({super.key, required this.description});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.spaceLg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: AppColors.border),
        boxShadow: AppElevation.elevationLow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.description_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.spaceMd),
              Expanded(
                child: Text('Product Description', style: AppTypography.h3),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.spaceMd),
          Text(
            description,
            style: AppTypography.bodyLarge.copyWith(
              color: AppColors.textSecondary,
              fontFamily: 'Times New Roman',
            ),
          ),
        ],
      ),
    );
  }
}

final productDetailProvider = productDetailDataProvider;
