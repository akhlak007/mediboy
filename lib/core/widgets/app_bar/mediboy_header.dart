import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/text_utils.dart';
import '../search/search_suggestion_bar.dart';

class MediboyHeader extends StatelessWidget implements PreferredSizeWidget {
  final String activeLocationText;
  final int cartItemCount;
  final double cartTotalPrice;
  final bool isAuthenticated;
  final String userName;
  final VoidCallback onChangeLocationTap;
  final VoidCallback onSearchTap;
  final VoidCallback onCartTap;
  final VoidCallback onLoginTap;
  final VoidCallback onNotificationTap;

  const MediboyHeader({
    super.key,
    required this.activeLocationText,
    required this.cartItemCount,
    this.cartTotalPrice = 2170.0,
    required this.isAuthenticated,
    this.userName = 'Fazle',
    required this.onChangeLocationTap,
    required this.onSearchTap,
    required this.onCartTap,
    required this.onLoginTap,
    required this.onNotificationTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(130);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 768;

    // Truncate at natural word boundary (approx 22-25 chars)
    final formattedLocation = truncateAtWordBoundary(
      activeLocationText,
      maxLength: 24,
    );

    if (isDesktop) {
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
        child: SafeArea(
          bottom: false,
          child: Row(
            children: [
              // Logo
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0x1AF43F5E),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.cruelty_free_rounded,
                      color: Color(0xFFF43F5E),
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'MEDIBOY',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF333082),
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 24),

              // Deliver To Location dropdown
              GestureDetector(
                onTap: onChangeLocationTap,
                child: Tooltip(
                  message: activeLocationText,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: Color(0xFF64748B),
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Deliver To $userName',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 16,
                                color: Color(0xFF64748B),
                              ),
                            ],
                          ),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 180),
                            child: Text(
                              formattedLocation,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 28),

              // Center Search Bar with Suggestion Overlay
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 580),
                  child: SearchSuggestionBar(
                    onSearchSubmitted: (query) => onSearchTap(),
                  ),
                ),
              ),
              const SizedBox(width: 28),

              // User Profile & Notification
              if (isAuthenticated) ...[
                Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: const Color(0xFFF1F5F9),
                      child: Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF333082),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      userName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: Color(0xFF64748B),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                IconButton(
                  onPressed: onNotificationTap,
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: Color(0xFF64748B),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 16),
              ] else
                OutlinedButton.icon(
                  onPressed: onLoginTap,
                  icon: const Icon(Icons.login_rounded, size: 17),
                  label: const Text('Log-In'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF333082),
                    side: const BorderSide(color: Color(0xFF333082)),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.borderSm,
                    ),
                  ),
                ),

              // Sticky Cart Pill Button matching design
              GestureDetector(
                onTap: onCartTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF333082),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(
                            Icons.local_mall_outlined,
                            color: Colors.white,
                            size: 22,
                          ),
                          if (cartItemCount > 0)
                            Positioned(
                              top: -6,
                              right: -6,
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF59E0B),
                                  shape: BoxShape.circle,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                child: Text(
                                  '$cartItemCount',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$cartItemCount ITEMS',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white70,
                            ),
                          ),
                          Text(
                            '৳${cartTotalPrice.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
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

    // Mobile Header Layout
    return Container(
      color: AppColors.primary,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.spaceMd,
        MediaQuery.of(context).padding.top + AppSpacing.spaceSm,
        AppSpacing.spaceMd,
        AppSpacing.spaceMd,
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Fixed Icon
              _HeaderIcon(
                icon: Icons.location_on_outlined,
                onTap: onChangeLocationTap,
              ),
              const SizedBox(width: 8),

              // Flexible truncating location text (max 60% of header row)
              Expanded(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: screenWidth * 0.60,
                  ),
                  child: GestureDetector(
                    onTap: onChangeLocationTap,
                    child: Tooltip(
                      message: activeLocationText,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            formattedLocation,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.h4.copyWith(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Change Location',
                            style: AppTypography.caption.copyWith(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Fixed Action/Icons section on Right
              if (isAuthenticated) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _HeaderIcon(
                      icon: Icons.notifications_none_rounded,
                      onTap: onNotificationTap,
                      badge: 3,
                    ),
                    const SizedBox(width: 8),
                    _HeaderIcon(
                      icon: Icons.shopping_cart_outlined,
                      onTap: onCartTap,
                      badge: cartItemCount,
                    ),
                  ],
                ),
              ] else
                OutlinedButton.icon(
                  onPressed: onLoginTap,
                  icon: const Icon(Icons.login_rounded, size: 17),
                  label: const Text('Log-In'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFE11D48)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    visualDensity: VisualDensity.compact,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.borderSm,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SearchSuggestionBar(onSearchSubmitted: (query) => onSearchTap()),
        ],
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final int badge;
  const _HeaderIcon({required this.icon, required this.onTap, this.badge = 0});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(5),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white38),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
        if (badge > 0)
          Positioned(
            right: -5,
            top: -7,
            child: Container(
              constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: const BoxDecoration(
                color: Color(0xFFE11D48),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                badge > 9 ? '9+' : '$badge',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
