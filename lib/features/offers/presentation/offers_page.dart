import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_nav/mediboy_bottom_nav.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../../orders/presentation/my_orders_page.dart';

class OffersPage extends ConsumerStatefulWidget {
  const OffersPage({super.key});

  @override
  ConsumerState<OffersPage> createState() => _OffersPageState();
}

class _OffersPageState extends ConsumerState<OffersPage> {
  bool _notified = false;

  void _onNotifyPressed() {
    setState(() => _notified = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                "You're on the list! We'll notify you as soon as offers go live.",
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final isAuthenticated = auth.status == AuthStatus.authenticated;
    final cartItems = ref.watch(cartProvider).uniqueItemCount;
    final allOrders = ref.watch(allOrdersProvider).valueOrNull ?? const [];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            _OffersHeader(onBack: () => context.goNamed(RouteNames.home)),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.spaceLg,
                  AppSpacing.spaceLg,
                  AppSpacing.spaceLg,
                  AppSpacing.spaceXl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hero Coming Soon Card
                    _ComingSoonHeroCard(
                      isNotified: _notified,
                      onNotify: _onNotifyPressed,
                    ),
                    const SizedBox(height: AppSpacing.spaceXl),

                    // Section Header
                    Text(
                      'Upcoming Exclusive Benefits',
                      style: AppTypography.h4.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Here is a sneak peek of the deals and rewards arriving in our upcoming release.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.spaceLg),

                    // Upcoming Feature Previews
                    const _UpcomingFeatureCard(
                      icon: Icons.percent_rounded,
                      iconBg: AppColors.statusPendingBg,
                      iconColor: AppColors.statusPendingForeground,
                      title: 'Seasonal Medicine Discounts',
                      description:
                          'Save up to 30% on prescription medicines, healthcare essentials, and OTC products.',
                    ),
                    const SizedBox(height: AppSpacing.spaceMd),
                    const _UpcomingFeatureCard(
                      icon: Icons.local_shipping_outlined,
                      iconBg: AppColors.statusDeliveredBg,
                      iconColor: AppColors.statusDeliveredForeground,
                      title: 'Free Express Delivery Perks',
                      description:
                          'Zero-delivery-fee promotional hours with guaranteed 45-minute doorstep delivery.',
                    ),
                    const SizedBox(height: AppSpacing.spaceMd),
                    const _UpcomingFeatureCard(
                      icon: Icons.account_balance_wallet_outlined,
                      iconBg: AppColors.statusOnTheWayBg,
                      iconColor: AppColors.statusOnTheWayForeground,
                      title: 'Prescription Upload Cashback',
                      description:
                          'Earn direct wallet credits and reward coins every time you order via prescription upload.',
                    ),
                    const SizedBox(height: AppSpacing.spaceXl),

                    // Return Home CTA Button
                    AppButton(
                      label: 'Browse Available Medicines',
                      variant: AppButtonVariant.secondary,
                      icon: Icons.storefront_rounded,
                      onPressed: () => context.goNamed(RouteNames.home),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: MediboyBottomNav(
          currentIndex: 3,
          cartBadge: cartItems,
          orderBadge: allOrders.length,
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

class _OffersHeader extends StatelessWidget {
  final VoidCallback onBack;

  const _OffersHeader({required this.onBack});

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.spaceLg,
        topPadding + AppSpacing.spaceSm,
        AppSpacing.spaceLg,
        AppSpacing.spaceMd,
      ),
      color: AppColors.ordersHeader,
      child: Row(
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Offers & Discounts',
                  style: AppTypography.h3.copyWith(
                    color: AppColors.surface,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Exciting perks & savings coming soon',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.surface.withValues(alpha: 0.72),
                    fontSize: 12,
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

class _ComingSoonHeroCard extends StatelessWidget {
  final bool isNotified;
  final VoidCallback onNotify;

  const _ComingSoonHeroCard({required this.isNotified, required this.onNotify});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.spaceXl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.06),
            offset: Offset(0, 4),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        children: [
          // Tag Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.accentLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 14,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 5),
                Text(
                  'FEATURE COMING SOON',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.spaceLg),

          // Illustration Icon Container
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.orderIconLavender,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.statusOnTheWayForeground.withValues(
                    alpha: 0.15,
                  ),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.card_giftcard_rounded,
              size: 36,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.spaceLg),

          // Headline
          Text(
            'Exciting Offers Are On The Way! 🎉',
            textAlign: TextAlign.center,
            style: AppTypography.h3.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.spaceSm),

          // Description
          Text(
            'We are actively preparing exclusive deals, coupon vouchers, and seasonal discounts for your medicine orders.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.spaceLg),

          // Notification CTA Button
          AppButton(
            label: isNotified
                ? 'Notification Enabled ✓'
                : 'Notify Me When Available',
            icon: isNotified
                ? Icons.notifications_active_rounded
                : Icons.notifications_none_rounded,
            variant: isNotified
                ? AppButtonVariant.secondary
                : AppButtonVariant.primary,
            onPressed: isNotified ? null : onNotify,
          ),
        ],
      ),
    );
  }
}

class _UpcomingFeatureCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String description;

  const _UpcomingFeatureCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.spaceLg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.03),
            offset: Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(width: AppSpacing.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSecondary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Soon',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.35,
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
