import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

class MediboyBottomNav extends StatelessWidget {
  static const _loaderDuration = Duration(milliseconds: 500);
  static OverlayEntry? _activeLoader;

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

  void _handleTap(BuildContext context, int index) {
    if (index == currentIndex) {
      onTap(index);
      return;
    }

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      onTap(index);
      return;
    }

    _activeLoader?.remove();
    late final OverlayEntry loader;
    loader = OverlayEntry(builder: (_) => const _NavigationLoader());
    _activeLoader = loader;
    overlay.insert(loader);
    onTap(index);

    Future<void>.delayed(_loaderDuration, () {
      if (_activeLoader != loader) return;
      if (loader.mounted) loader.remove();
      _activeLoader = null;
    });
  }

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

          return Expanded(
            child: GestureDetector(
              onTap: () => _handleTap(context, index),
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
                              color: AppColors.guestIndicator,
                              borderRadius: AppRadius.borderFull,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              badgeCount > 9 ? '9+' : '$badgeCount',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.surface,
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
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textMuted,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _NavigationLoader extends StatelessWidget {
  const _NavigationLoader();

  @override
  Widget build(BuildContext context) {
    final cacheSize = (72 * MediaQuery.devicePixelRatioOf(context)).round();

    return Positioned.fill(
      key: const Key('mediboy-navigation-loader'),
      child: ColoredBox(
        color: AppColors.surface.withValues(alpha: 0.92),
        child: AbsorbPointer(
          child: BlockSemantics(
            child: Center(
              child: Semantics(
                label: 'Loading page',
                liveRegion: true,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.82, end: 1),
                  duration: MediboyBottomNav._loaderDuration,
                  curve: Curves.easeInOut,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: ClipRRect(
                    borderRadius: AppRadius.borderLg,
                    child: Image.asset(
                      'assets/branding/app_icon.png',
                      width: 72,
                      height: 72,
                      cacheWidth: cacheSize,
                      cacheHeight: cacheSize,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
