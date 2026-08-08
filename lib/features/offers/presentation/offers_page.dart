import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_nav/mediboy_bottom_nav.dart';
import '../../../app/router/route_names.dart';

class OffersPage extends StatelessWidget {
  const OffersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Offers & Discounts')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.spaceLg),
        child: Column(
          children: [
            _buildOfferBanner(
              title: '20% OFF on OTC Medicines',
              subtitle: 'Use Code: MEDIBOY20',
              color: AppColors.primary,
            ),
            const SizedBox(height: AppSpacing.spaceLg),
            _buildOfferBanner(
              title: 'Free Delivery on Orders Over ৳ 500',
              subtitle: 'Applied automatically at checkout',
              color: const Color(0xFF059669),
            ),
            const SizedBox(height: AppSpacing.spaceLg),
            _buildOfferBanner(
              title: 'First Prescription Upload Cashback',
              subtitle: 'Get ৳ 50 added to your wallet',
              color: const Color(0xFFD97706),
            ),
          ],
        ),
      ),
      bottomNavigationBar: MediboyBottomNav(
        currentIndex: 3,
        onTap: (index) => _handleNavigation(context, index),
      ),
    );
  }

  Widget _buildOfferBanner({
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.spaceLg),
      decoration: BoxDecoration(
        color: color,
        borderRadius: AppRadius.borderLg,
        boxShadow: AppElevation.elevationLow,
      ),
      child: Row(
        children: [
          const Icon(Icons.local_offer_rounded, size: 40, color: Colors.white),
          const SizedBox(width: AppSpacing.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.h3.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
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
