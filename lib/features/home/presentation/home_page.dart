import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/router/route_names.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_bar/mediboy_header.dart';
import '../../../core/widgets/bottom_nav/mediboy_bottom_nav.dart';
import '../../address/presentation/delivery_addresses_sheet.dart';
import '../../address/presentation/providers/address_provider.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../../pharmacy/domain/models/pharmacy_model.dart';
import '../../product/domain/models/product_model.dart';
import '../../../core/widgets/app_image.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final address = ref.watch(activeAddressProvider).valueOrNull;
    final cart = ref.watch(cartProvider);
    final pharmacies = ref.watch(pharmaciesProvider);
    final products = ref.watch(popularProductsProvider);

    return Scaffold(
      backgroundColor: Colors.white,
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
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(pharmaciesProvider);
          ref.invalidate(popularProductsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
          children: [
            const _QuickActions(),
            const SizedBox(height: 10),
            const _HowToBanner(),
            const SizedBox(height: 12),
            Text(
              'Nearest Pharmacies',
              style: AppTypography.h4.copyWith(color: AppColors.primary),
            ),
            const SizedBox(height: 7),
            pharmacies.when(
              data: (items) =>
                  _PharmacyCards(pharmacies: items.take(3).toList()),
              loading: () => const SizedBox(
                height: 144,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 10),
            const _BenefitsStrip(),
            const SizedBox(height: 13),
            Text(
              'Popular Product',
              style: AppTypography.h4.copyWith(color: AppColors.primary),
            ),
            const SizedBox(height: 7),
            products.when(
              data: (items) => Row(
                children: items
                    .take(3)
                    .map(
                      (p) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: _CompactProductCard(
                            product: p,
                            onAdd: () =>
                                ref.read(cartProvider.notifier).addToCart(p),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              loading: () => const SizedBox(
                height: 170,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: MediboyBottomNav(
        currentIndex: 0,
        cartBadge: cart.totalItemCount,
        orderBadge: 3,
        showAuthenticatedBadges: auth.status == AuthStatus.authenticated,
        onTap: (index) => _navigate(context, index),
      ),
    );
  }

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
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();
  @override
  Widget build(BuildContext context) {
    final actions = [
      (
        'assets/icons/prescription.svg',
        'Upload\nPrescription',
        const Color(0xFF20A4FF),
      ),
      ('assets/icons/whatsapp.svg', 'Order\nSupport', const Color(0xFF16B768)),
      ('assets/icons/messenger.svg', 'Query\nSupport', const Color(0xFF854DFF)),
      ('assets/icons/track.svg', 'Track\nMy Order', const Color(0xFFFF4B3E)),
    ];
    return Row(
      children: actions
          .map(
            (a) => Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: a.$3.withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Column(
                  children: [
                    SvgPicture.asset(a.$1, width: 25, height: 25),
                    const SizedBox(height: 4),
                    Text(
                      a.$2,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9,
                        height: 1.05,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _HowToBanner extends StatelessWidget {
  const _HowToBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 87,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFDFE5EE),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: const Color(0xFFC2C1C1), width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 3D Illustration Thumbnail
              const AppImage(
                imageUrl: 'assets/images/image.png',
                width: 53,
                height: 66,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 10),

              // Text Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Text(
                      'How to Order in Mediboy ?',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF000B58),
                        letterSpacing: -0.2,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Learn to order medicines on Mediboy quickly—watch this short video.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF1E293B),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Right Action: Dark Navy Play Button
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Color(0xFF000B58),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),

          // Time Badge Pill at absolute bottom right
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                '0:45',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PharmacyCards extends StatelessWidget {
  final List<PharmacyModel> pharmacies;

  const _PharmacyCards({required this.pharmacies});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = constraints.maxWidth >= 760 ? 24.0 : 6.0;
        final cardWidth = (constraints.maxWidth - gap * 2) / 3;
        final rowHeight = cardWidth * (310 / 292);

        return SizedBox(
          height: rowHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < pharmacies.length; index++) ...[
                Expanded(
                  child: SizedBox(
                    height: rowHeight,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: 292,
                        height: 310,
                        child: _CompactPharmacyCard(
                          pharmacy: pharmacies[index],
                        ),
                      ),
                    ),
                  ),
                ),
                if (index != pharmacies.length - 1) SizedBox(width: gap),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CompactPharmacyCard extends StatelessWidget {
  final PharmacyModel pharmacy;
  const _CompactPharmacyCard({required this.pharmacy});

  static const _purple = Color(0xFF6C63E8);

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AppImage(
                  imageUrl:
                      pharmacy.imageUrl ?? 'assets/images/nearby_pharmacy.png',
                  height: 155,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  borderRadius: BorderRadius.circular(14),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFFFA21A),
                          size: 15,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          pharmacy.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            height: 1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 8, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pharmacy.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    text: pharmacy.address,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 4),
                  _InfoRow(icon: Icons.access_time, text: pharmacy.hours),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _ActionPill(
                          icon: Icons.access_time,
                          label: pharmacy.eta,
                          iconColor: const Color(0xFF169BFF),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: _ActionPill(
                          icon: Icons.location_on,
                          label: 'Location',
                          iconColor: Color(0xFF22B35C),
                          showMapAccent: true,
                        ),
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

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final int maxLines;

  const _InfoRow({required this.icon, required this.text, this.maxLines = 1});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 17, color: _CompactPharmacyCard._purple),
      const SizedBox(width: 5),
      Expanded(
        child: Text(
          text,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12,
            height: 1.18,
            color: Color(0xFF7A7A80),
          ),
        ),
      ),
    ],
  );
}

class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final bool showMapAccent;

  const _ActionPill({
    required this.icon,
    required this.label,
    required this.iconColor,
    this.showMapAccent = false,
  });

  @override
  Widget build(BuildContext context) => Container(
    height: 34,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFBCC8EA), width: 1.5),
      boxShadow: const [
        BoxShadow(
          color: Color(0x26001B50),
          blurRadius: 5,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: iconColor),
        if (showMapAccent)
          const Padding(
            padding: EdgeInsets.only(left: 1),
            child: Icon(Icons.circle, size: 5, color: Color(0xFFFFC107)),
          ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

class _BenefitsStrip extends StatelessWidget {
  const _BenefitsStrip();
  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.inventory_2_outlined, 'Biggest Supply of\nMedicines'),
      (Icons.storefront, 'Licensed\nPharmacies'),
      (Icons.sell_outlined, 'Best Price'),
      (Icons.delivery_dining, 'Delivered in\n45 min.'),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: items
            .map(
              (item) => Expanded(
                child: Column(
                  children: [
                    Icon(item.$1, color: Colors.white, size: 19),
                    const SizedBox(height: 4),
                    Text(
                      item.$2,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 7.5,
                        height: 1.1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _CompactProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onAdd;
  const _CompactProductCard({required this.product, required this.onAdd});
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => context.pushNamed(
      RouteNames.productDetail,
      pathParameters: {'id': product.id},
    ),
    child: Container(
      height: 174,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              color: const Color(0xFFF5F8FC),
              child: AppImage(
                imageUrl: product.imageUrl,
                width: double.infinity,
                fit: BoxFit.contain,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            product.isOtc ? 'OTC Medicine' : 'Medicine',
            style: const TextStyle(fontSize: 6.5, color: AppColors.primary),
          ),
          Text(
            '${product.name} ${product.strength}',
            maxLines: 2,
            style: const TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          Text(
            product.form,
            style: const TextStyle(
              fontSize: 6.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  CurrencyFormatter.format(product.price),
                  style: const TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              InkWell(
                onTap: onAdd,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(
                    Icons.add_shopping_cart,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

final pharmaciesProvider = FutureProvider(
  (ref) => ref.watch(pharmacyRepositoryProvider).getNearestPharmacies(),
);
final popularProductsProvider = FutureProvider(
  (ref) => ref.watch(productRepositoryProvider).getPopularProducts(),
);
