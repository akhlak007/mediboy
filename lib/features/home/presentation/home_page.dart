import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../../../app/router/route_names.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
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
            const SizedBox(height: 14),
            Text(
              'Nearest Pharmacies',
              style: AppTypography.h4.copyWith(
                color: AppColors.primary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            pharmacies.when(
              data: (items) => items.isEmpty
                  ? const _PharmacyUnavailable(
                      message: 'No nearby pharmacies found.',
                    )
                  : _PharmacyCards(pharmacies: items),
              loading: () => const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, __) => _PharmacyUnavailable(
                message: 'Unable to load nearby pharmacies.',
                onRetry: () => ref.invalidate(pharmaciesProvider),
              ),
            ),
            const SizedBox(height: 14),
            const _BenefitsStrip(),
            const SizedBox(height: 14),
            Text(
              'Popular Product',
              style: AppTypography.h4.copyWith(
                color: AppColors.primary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            products.when(
              data: (items) => _PopularProducts(products: items),
              loading: () => const SizedBox(
                height: 172,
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
        onTap: (index) =>
            _navigate(context, index, auth.status == AuthStatus.authenticated),
      ),
    );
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

const kHowToOrderVideoId = 'M7lc1UVf-VE';

class _HowToBanner extends StatelessWidget {
  const _HowToBanner();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => const _HowToOrderDialog(),
      ),
      child: Container(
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
                const AppImage(
                  imageUrl: 'assets/images/mascot.png',
                  width: 53,
                  height: 66,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 10),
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
      ),
    );
  }
}

class _HowToOrderDialog extends StatefulWidget {
  const _HowToOrderDialog();

  @override
  State<_HowToOrderDialog> createState() => _HowToOrderDialogState();
}

class _HowToOrderDialogState extends State<_HowToOrderDialog> {
  late final YoutubePlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController(
      initialVideoId: kHowToOrderVideoId,
      flags: const YoutubePlayerFlags(autoPlay: true, mute: false),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: AppColors.surface,
    insetPadding: const EdgeInsets.all(16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: YoutubePlayer(
        controller: _controller,
        showVideoProgressIndicator: true,
      ),
    ),
  );
}

class _PharmacyCards extends StatelessWidget {
  final List<PharmacyModel> pharmacies;

  const _PharmacyCards({required this.pharmacies});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: pharmacies.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, index) => SizedBox(
          width: 170,
          child: _PharmacyCardTile(pharmacy: pharmacies[index]),
        ),
      ),
    );
  }
}

class _PharmacyUnavailable extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _PharmacyUnavailable({required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.spaceMd),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.borderMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.local_pharmacy_outlined, color: AppColors.primary),
          const SizedBox(height: AppSpacing.spaceXs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.spaceSm),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ],
      ),
    );
  }
}

class _PharmacyCardTile extends StatelessWidget {
  final PharmacyModel pharmacy;

  const _PharmacyCardTile({required this.pharmacy});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AppImage(
                  imageUrl:
                      pharmacy.imageUrl ?? 'assets/images/nearby_pharmacy.png',
                  height: 100,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(9),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF001B50),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFFFA21A),
                          size: 11,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          pharmacy.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 5, 5, 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pharmacy.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF001B50),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 10,
                        color: Color(0xFF6C63E8),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          pharmacy.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time_rounded,
                        size: 10,
                        color: Color(0xFF6C63E8),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        pharmacy.hours,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const _ViewInMapRow(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewInMapRow extends StatelessWidget {
  const _ViewInMapRow();

  static const _dummyMapQuery = '23.8103,90.4125';

  Future<void> _openMap(BuildContext context) async {
    final mapUri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': _dummyMapQuery,
    });
    final opened = await launchUrl(
      mapUri,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Google Maps.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => _openMap(context),
    borderRadius: AppRadius.borderSm,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.spaceXs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.map_outlined, size: 16, color: AppColors.primary),
          const SizedBox(width: AppSpacing.spaceXs),
          Text(
            'View in Map',
            style: AppTypography.caption.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
}

class _BenefitsStrip extends StatelessWidget {
  const _BenefitsStrip();
  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.inventory_2_outlined, 'Biggest Supply of\nMedicine'),
      (Icons.storefront_outlined, '100% Licensed\nPharmacy'),
      (Icons.delivery_dining_outlined, '45-Minute\nDelivery'),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF001B50),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: items
            .map(
              (item) => Expanded(
                child: Column(
                  children: [
                    Icon(item.$1, color: Colors.white, size: 24),
                    const SizedBox(height: 4),
                    Text(
                      item.$2,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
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

class _PopularProducts extends StatelessWidget {
  final List<ProductModel> products;

  const _PopularProducts({required this.products});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, index) => SizedBox(
          width: 160,
          child: _PopularProductTile(product: products[index]),
        ),
      ),
    );
  }
}

class _PopularProductTile extends ConsumerWidget {
  final ProductModel product;

  const _PopularProductTile({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RepaintBoundary(
      child: GestureDetector(
        onTap: () => context.pushNamed(
          RouteNames.productDetail,
          pathParameters: {'id': product.id},
        ),
        child: Container(
          height: 210,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (product.isOtc)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'OTC Medicine',
                    style: TextStyle(
                      fontSize: 7,
                      fontWeight: FontWeight.bold,
                      color: AppColors.statusConfirmedForeground,
                    ),
                  ),
                )
              else
                const SizedBox(height: 12),
              const SizedBox(height: 4),
              Expanded(
                child: Center(
                  child: AppImage(
                    imageUrl: product.imageUrl,
                    height: 65,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${product.name} ${product.strength}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                product.form,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    CurrencyFormatter.format(product.price),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      ref.read(cartProvider.notifier).addToCart(product);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${product.name} added to cart!'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.shopping_cart_outlined,
                        size: 11,
                        color: AppColors.surface,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final pharmaciesProvider = FutureProvider(
  (ref) => ref.watch(pharmacyRepositoryProvider).getNearestPharmacies(),
);
final popularProductsProvider = FutureProvider(
  (ref) => ref.watch(productRepositoryProvider).getPopularProducts(),
);
