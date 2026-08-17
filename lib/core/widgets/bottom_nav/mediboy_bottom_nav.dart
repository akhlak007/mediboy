import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

class MediboyBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int cartBadge;
  final int orderBadge;
  final bool showAuthenticatedBadges;

  const MediboyBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.cartBadge = 3,
    this.orderBadge = 3,
    this.showAuthenticatedBadges = true,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      {'label': 'Home', 'icon': Icons.home_rounded, 'badge': 0},
      {
        'label': 'Cart',
        'icon': Icons.shopping_cart_outlined,
        'badge': showAuthenticatedBadges ? cartBadge : 0,
      },
      {
        'label': 'Order',
        'icon': Icons.assignment_outlined,
        'badge': showAuthenticatedBadges ? orderBadge : 0,
      },
      {'label': 'Offers', 'icon': Icons.local_offer_outlined, 'badge': 0},
      {
        'label': showAuthenticatedBadges ? 'Profile' : 'Sign In',
        'icon': showAuthenticatedBadges
            ? Icons.person_rounded
            : Icons.person_outline_rounded,
        'badge': 0,
      },
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        boxShadow: AppElevation.elevationMedium,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      padding: EdgeInsets.only(
        top: AppSpacing.spaceSm,
        bottom: MediaQuery.of(context).padding.bottom + AppSpacing.spaceXs,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (index) {
          final isSelected = index == currentIndex;
          final item = items[index];
          final badgeCount = item['badge'] as int;

          return GestureDetector(
            onTap: () => onTap(index),
            behavior: HitTestBehavior.opaque,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      item['icon'] as IconData,
                      size: 24,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                    if (badgeCount > 0)
                      Positioned(
                        top: -6,
                        right: -10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          decoration: const BoxDecoration(
                            color: Color(0xFFE11D48),
                            borderRadius: AppRadius.borderFull,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          child: Text(
                            badgeCount > 9 ? '9+' : '$badgeCount',
                            style: AppTypography.caption.copyWith(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    if (!showAuthenticatedBadges && index == 4)
                      const Positioned(
                        top: -2,
                        right: -5,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.guestIndicator,
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox(width: 8, height: 8),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item['label'] as String,
                  style: AppTypography.caption.copyWith(
                    color: isSelected ? AppColors.primary : AppColors.textMuted,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
