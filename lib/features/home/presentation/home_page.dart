import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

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
import '../../product/data/catalog_api_service.dart';
import '../../product/domain/models/product_model.dart';
import '../../product/domain/models/product_section_model.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/loading_skeleton.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final address = ref.watch(activeAddressProvider).valueOrNull;
    final cart = ref.watch(cartProvider);
    final pharmacies = ref.watch(homePharmaciesProvider);
    final productSections = ref.watch(homeProductSectionsProvider);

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
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(homePharmaciesProvider);
          ref.invalidate(homeProductSectionsProvider);
          ref.invalidate(homeBannersProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
          children: [
            if (auth.status == AuthStatus.authenticated &&
                auth.errorMessage != null)
              MaterialBanner(
                content: Text(
                  'Your saved delivery address could not be synchronized: ${auth.errorMessage}',
                ),
                actions: [
                  TextButton.icon(
                    onPressed: auth.isLoading
                        ? null
                        : () => ref
                              .read(authStateProvider.notifier)
                              .retryGuestAddressSync(),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            pharmacies.when(
              data: (items) => items.isEmpty
                  ? const _PharmacyUnavailable(
                      message: 'No nearby pharmacies found.',
                    )
                  : PharmacyAvailabilitySection(
                      pharmacies: items,
                      cartItemCount: cart.uniqueItemCount,
                    ),
              loading: () => const PharmacyCardsSkeleton(),
              error: (_, __) => _PharmacyUnavailable(
                message: 'Unable to load nearby pharmacies.',
                onRetry: () => ref.invalidate(homePharmaciesProvider),
              ),
            ),
            const SizedBox(height: AppSpacing.spaceLg),
            const _QuickActions(),
            const SizedBox(height: AppSpacing.spaceLg),
            const PromotionCarousel(),
            const SizedBox(height: AppSpacing.spaceLg),
            const _HowToBanner(),
            const SizedBox(height: AppSpacing.spaceXl),
            productSections.when(
              data: (sections) => _HomeProductSections(sections: sections),
              loading: () => const PopularProductsSkeleton(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: MediboyBottomNav(
        currentIndex: 0,
        cartBadge: cart.uniqueItemCount,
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
        'assets/icons/messenger.svg',
        'Query Support',
        'Chat order',
        () => _openExternalLink(
          context,
          Uri.parse(
            'https://www.facebook.com/people/Mediboy/61568896701991/?rdid=Zizpb0knpjW5eh1Q&share_url=https%3A%2F%2Fwww.facebook.com%2Fshare%2F1CemAFPuc5%2F',
          ),
        ),
      ),
      (
        'assets/icons/whatsapp.svg',
        'Order Support',
        'Instant order',
        () => _openExternalLink(
          context,
          Uri.parse(
            'https://api.whatsapp.com/send/?phone=8801616815056&text&type=phone_number&app_absent=0',
          ),
        ),
      ),
      (
        'assets/icons/prescription.svg',
        'Prescription',
        'Upload Rx',
        () => context.pushNamed(RouteNames.prescriptions),
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.spaceLg),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.borderLg,
        boxShadow: AppElevation.elevationLow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quick Order', style: AppTypography.h3),
          const SizedBox(height: AppSpacing.spaceLg),
          Row(
            children: actions
                .map(
                  (action) => Expanded(
                    child: InkWell(
                      onTap: action.$4,
                      borderRadius: AppRadius.borderMd,
                      child: Column(
                        children: [
                          SvgPicture.asset(action.$1, width: 30, height: 30),
                          const SizedBox(height: AppSpacing.spaceSm),
                          Text(
                            action.$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.spaceXs),
                          Text(
                            action.$3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Future<void> _openExternalLink(BuildContext context, Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (opened || !context.mounted) return;
    } catch (_) {
      if (!context.mounted) return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Unable to open this support link.')),
    );
  }
}

class PromotionCarousel extends ConsumerStatefulWidget {
  const PromotionCarousel({super.key});

  @override
  ConsumerState<PromotionCarousel> createState() => _PromotionCarouselState();
}

class _PromotionCarouselState extends ConsumerState<PromotionCarousel> {
  static const _aspectRatio = 2214 / 710;
  static const _autoPlayInterval = Duration(seconds: 4);
  static const _animationDuration = Duration(milliseconds: 250);

  final PageController _controller = PageController();
  Timer? _timer;
  int _currentPage = 0;
  int _bannerCount = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _scheduleAutoPlay(int count) {
    _timer?.cancel();
    _bannerCount = count;
    if (count < 2) return;
    _timer = Timer(_autoPlayInterval, () async {
      if (!mounted || !_controller.hasClients) return;
      final next = (_currentPage + 1) % count;
      await _controller.animateToPage(
        next,
        duration: _animationDuration,
        curve: Curves.easeOutCubic,
      );
      if (mounted) _scheduleAutoPlay(count);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bannersAsync = ref.watch(homeBannersProvider);
    return bannersAsync.when(
      loading: () => const AspectRatio(
        aspectRatio: _aspectRatio,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceSecondary,
            borderRadius: AppRadius.borderMd,
          ),
        ),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (banners) {
        if (banners.isEmpty) return const SizedBox.shrink();
        if (_bannerCount != banners.length) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _scheduleAutoPlay(banners.length);
          });
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: width,
                  height: width / _aspectRatio,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification is ScrollStartNotification &&
                          notification.dragDetails != null) {
                        _timer?.cancel();
                      } else if (notification is ScrollEndNotification) {
                        _scheduleAutoPlay(banners.length);
                      }
                      return false;
                    },
                    child: PageView.builder(
                      key: const Key('promotion-page-view'),
                      controller: _controller,
                      itemCount: banners.length,
                      onPageChanged: (page) {
                        if (mounted) setState(() => _currentPage = page);
                      },
                      itemBuilder: (context, index) => ClipRRect(
                        borderRadius: AppRadius.borderMd,
                        child: _ApiBannerImage(banner: banners[index]),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.spaceXs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    banners.length,
                    (index) => AnimatedContainer(
                      key: Key(
                        'promotion-dot-$index-${index == _currentPage ? 'active' : 'inactive'}',
                      ),
                      duration: _animationDuration,
                      width: index == _currentPage ? 16 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: index == _currentPage
                            ? AppColors.primary
                            : AppColors.borderStrong,
                        borderRadius: AppRadius.borderFull,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ApiBannerImage extends StatelessWidget {
  final BannerData banner;

  const _ApiBannerImage({required this.banner});

  @override
  Widget build(BuildContext context) {
    final url = banner.imageUrl.trim();
    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        key: const Key('promotion-api-banner-image'),
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    }
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      return const SizedBox.shrink();
    }
    return Image.network(
      url,
      key: const Key('promotion-api-banner-image'),
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const ColoredBox(color: AppColors.surfaceSecondary),
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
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
        builder: (dialogContext) => Dialog(
          insetPadding: const EdgeInsets.all(AppSpacing.spaceLg),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.spaceLg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'How to use Mediboy',
                          style: AppTypography.h3,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.spaceMd),
                  const _HowToOrderDialog(),
                ],
              ),
            ),
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.spaceLg),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.borderLg,
          boxShadow: AppElevation.elevationLow,
        ),
        child: Row(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.videoAccent,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: AppColors.surface,
                size: 40,
              ),
            ),
            const SizedBox(width: AppSpacing.spaceLg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('How to use Mediboy', style: AppTypography.h3),
                  const SizedBox(height: AppSpacing.spaceXs),
                  Text(
                    'Watch the short guide and order medicines with confidence.',
                    style: AppTypography.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.spaceSm),
                  Text(
                    'Watch on YouTube',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.videoAccent,
                      fontWeight: FontWeight.w700,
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
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: AppRadius.borderLg,
    child: YoutubePlayer(
      controller: _controller,
      showVideoProgressIndicator: true,
    ),
  );
}

@visibleForTesting
class PharmacyAvailabilitySection extends StatelessWidget {
  final List<PharmacyModel> pharmacies;
  final int cartItemCount;

  const PharmacyAvailabilitySection({
    super.key,
    required this.pharmacies,
    required this.cartItemCount,
  });

  @override
  Widget build(BuildContext context) {
    final visiblePharmacies = pharmacies.take(10).toList(growable: false);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.spaceLg),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.borderLg,
        boxShadow: AppElevation.elevationLow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Pharmacy Availability',
                            style: AppTypography.h3,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.spaceSm),
                        const Icon(
                          Icons.add_shopping_cart_outlined,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.spaceXs),
                    Text(
                      'Nearby Shops for the items in your cart',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.spaceLg),
          Column(
            key: const Key('pharmacy-vertical-list'),
            children: [
              for (
                var index = 0;
                index < visiblePharmacies.length;
                index++
              ) ...[
                _PharmacyListTile(pharmacy: visiblePharmacies[index]),
                if (index != visiblePharmacies.length - 1)
                  const Divider(height: AppSpacing.spaceLg),
              ],
            ],
          ),
        ],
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

class _PharmacyListTile extends StatelessWidget {
  final PharmacyModel pharmacy;

  const _PharmacyListTile({required this.pharmacy});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppImage(
          imageUrl: pharmacy.imageUrl ?? 'assets/images/nearby_pharmacy.png',
          width: 60,
          height: 60,
          fit: BoxFit.cover,
          fallbackAsset: 'assets/images/nearby_pharmacy.png',
          fallbackIcon: Icons.local_pharmacy_rounded,
          borderRadius: AppRadius.borderFull,
        ),
        const SizedBox(width: AppSpacing.spaceMd),
        Expanded(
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
              _PharmacyMeta(
                icon: Icons.location_on_outlined,
                text: pharmacy.address,
              ),
              const SizedBox(height: AppSpacing.spaceXs),
              _PharmacyMeta(
                icon: Icons.access_time_rounded,
                text: pharmacy.hours,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PharmacyMeta extends StatelessWidget {
  final IconData icon;
  final String text;

  const _PharmacyMeta({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 18, color: AppColors.textMuted),
      const SizedBox(width: AppSpacing.spaceXs),
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodySmall,
        ),
      ),
    ],
  );
}

class _HomeProductSections extends StatelessWidget {
  final List<ProductSectionModel> sections;

  const _HomeProductSections({required this.sections});

  @override
  Widget build(BuildContext context) {
    final visibleSections = sections
        .where((section) => section.products.isNotEmpty)
        .toList(growable: false);
    return Column(
      children: [
        for (var index = 0; index < visibleSections.length; index++) ...[
          _ProductSection(section: visibleSections[index]),
          if (index != visibleSections.length - 1)
            const SizedBox(height: AppSpacing.spaceXl),
        ],
      ],
    );
  }
}

class _ProductSection extends StatelessWidget {
  final ProductSectionModel section;

  const _ProductSection({required this.section});

  String get _keyName =>
      section.title.trim().toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-');

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final height = 270 + ((textScale - 1) * 90).clamp(0, 140);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(section.title, style: AppTypography.h3),
        const SizedBox(height: AppSpacing.spaceSm),
        SizedBox(
          height: height.toDouble(),
          child: ListView.separated(
            key: Key('product-row-$_keyName'),
            scrollDirection: Axis.horizontal,
            itemCount: section.products.length,
            separatorBuilder: (_, __) =>
                const SizedBox(width: AppSpacing.spaceMd),
            itemBuilder: (_, index) => SizedBox(
              width: 168,
              child: _PopularProductTile(product: section.products[index]),
            ),
          ),
        ),
      ],
    );
  }
}

@visibleForTesting
class ProductRows extends StatelessWidget {
  final List<ProductModel> products;

  const ProductRows({super.key, required this.products});

  @override
  Widget build(BuildContext context) => _ProductSection(
    section: ProductSectionModel(
      id: 'popular-products',
      title: 'Popular Products',
      products: products,
    ),
  );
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
          padding: const EdgeInsets.all(AppSpacing.spaceMd),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.borderLg,
            boxShadow: AppElevation.elevationLow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Center(
                  child: AppImage(
                    imageUrl: product.imageUrl,
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    borderRadius: AppRadius.borderMd,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.spaceMd),
              Text(
                product.brandAndStrength,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.spaceXs),
              Text(
                product.form,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall,
              ),
              const SizedBox(height: AppSpacing.spaceSm),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      CurrencyFormatter.format(product.price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.priceMain.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.spaceXs),
                  InkWell(
                    onTap: () async {
                      final auth = ref.read(authStateProvider);
                      if (auth.status != AuthStatus.authenticated) {
                        context.goNamed(RouteNames.login);
                        return;
                      }
                      await ref.read(cartProvider.notifier).addToCart(product);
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
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    borderRadius: AppRadius.borderFull,
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.spaceSm),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        size: 24,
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
