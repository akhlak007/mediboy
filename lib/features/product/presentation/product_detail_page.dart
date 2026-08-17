import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/pharmacy_card.dart';
import '../../../core/widgets/product_card.dart';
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
  final int _quantity = 1;

  void _navigate(BuildContext context, int index) {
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
    final productAsync = ref.watch(productDetailProvider(widget.productId));
    final pharmaciesAsync = ref.watch(pharmaciesProvider);
    final relatedProductsAsync = ref.watch(
      relatedProductsProvider(widget.productId),
    );

    final auth = ref.watch(authStateProvider);
    final address = ref.watch(activeAddressProvider).valueOrNull;
    final cart = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: const Color(
        0xFFF2F4F7,
      ), // slight grey background matching the image
      appBar: MediboyHeader(
        activeLocationText: address == null
            ? 'Chasara, Fatullah'
            : '${address.area}, ${address.thana}',
        cartItemCount: cart.totalItemCount,
        cartTotalPrice: cart.grandTotal > 0 ? cart.grandTotal : 2170.0,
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
            return const Center(child: Text('Product not found'));
          }

          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              // Product Image Card
              Container(
                width: double.infinity,
                height: 230,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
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
                    Positioned(
                      top: 0,
                      left: 0,
                      child: Row(
                        children: [
                          _buildIconBadge(
                            Icons.medication_liquid,
                            const Color(0xFFF26849),
                          ),
                          const SizedBox(width: 6),
                          _buildIconBadge(
                            Icons.ac_unit,
                            const Color(0xFF49A5F2),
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
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title & Generic
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          product.name,
                          style: AppTypography.h3.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2.0),
                          child: Text(
                            product.strength,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE9F2FF),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFC4DBFB)),
                      ),
                      child: Text(
                        '${product.packSize} in a strip',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF2B7CE5),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Details List
                    _buildDetailRow(
                      Icons.business,
                      product.manufacturer,
                      const Color(0xFF16B768),
                    ),
                    _buildDetailRow(
                      Icons.science,
                      'Generic: ${product.genericName}',
                      const Color(0xFFF26849),
                    ),
                    _buildDetailRow(
                      Icons.medication,
                      'Type : ${product.form}',
                      const Color(0xFF854DFF),
                    ),

                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.sell,
                          size: 16,
                          color: Color(0xFF2B7CE5),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          CurrencyFormatter.format(product.price),
                          style: AppTypography.h4.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'MRP',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Dropdown
                    Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            product.packSize,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Add to Cart Button
                    AppButton(
                      label: 'Add to Cart',
                      icon: Icons.shopping_cart_outlined,
                      onPressed: () {
                        ref
                            .read(cartProvider.notifier)
                            .addToCart(product, quantity: _quantity);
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
              Text('Product Description', style: AppTypography.h3),
              const SizedBox(height: AppSpacing.spaceSm),
              Text(
                product.description,
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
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
              const SizedBox(height: AppSpacing.spaceXl),

              // Nearest Pharmacies
              Text('Nearest Pharmacies', style: AppTypography.h3),
              const SizedBox(height: AppSpacing.spaceSm),
              SizedBox(
                height: 145,
                child: pharmaciesAsync.when(
                  data: (pharmacies) => ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: pharmacies.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(width: AppSpacing.spaceMd),
                    itemBuilder: (context, index) =>
                        PharmacyCard(pharmacy: pharmacies[index]),
                  ),
                  loading: () => LoadingSkeleton.card(height: 145),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ),
              const SizedBox(height: AppSpacing.spaceXl),

              // Related Products
              Text('Popular Product', style: AppTypography.h3),
              const SizedBox(height: AppSpacing.spaceSm),
              relatedProductsAsync.when(
                data: (products) => GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.70,
                    crossAxisSpacing: AppSpacing.spaceMd,
                    mainAxisSpacing: AppSpacing.spaceMd,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final item = products[index];
                    return ProductCard(
                      product: item,
                      onTap: () {
                        context.pushNamed(
                          RouteNames.productDetail,
                          pathParameters: {'id': item.id},
                        );
                      },
                      onAddToCart: () {
                        ref.read(cartProvider.notifier).addToCart(item);
                      },
                    );
                  },
                ),
                loading: () => LoadingSkeleton.card(height: 200),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ],
          );
        },
        loading: () => LoadingSkeleton.card(height: 400),
        error: (_, __) =>
            const Center(child: Text('Error loading product details')),
      ),
      bottomNavigationBar: MediboyBottomNav(
        currentIndex: -1,
        cartBadge: cart.totalItemCount,
        orderBadge: 3,
        showAuthenticatedBadges: auth.status == AuthStatus.authenticated,
        onTap: (index) => _navigate(context, index),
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

final productDetailProvider = FutureProvider.family((ref, String id) async {
  return ref.watch(productRepositoryProvider).getProductById(id);
});

final relatedProductsProvider = FutureProvider.family((ref, String id) async {
  return ref.watch(productRepositoryProvider).getRelatedProducts(id);
});

final pharmaciesProvider = FutureProvider((ref) async {
  return ref.watch(pharmacyRepositoryProvider).getNearestPharmacies();
});
