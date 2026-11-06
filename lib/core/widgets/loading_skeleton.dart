import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Unified high-performance Shimmer wrapper with premium e-commerce palette.
class AppShimmer extends StatelessWidget {
  final Widget child;
  final Color? baseColor;
  final Color? highlightColor;
  final Duration period;

  const AppShimmer({
    super.key,
    required this.child,
    this.baseColor,
    this.highlightColor,
    this.period = const Duration(milliseconds: 1400),
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: baseColor ?? AppColors.border,
      highlightColor: highlightColor ?? AppColors.background,
      period: period,
      direction: ShimmerDirection.ltr,
      child: child,
    );
  }
}

/// A basic rounded placeholder bone for skeleton layouts.
class ShimmerBone extends StatelessWidget {
  final double? width;
  final double height;
  final BorderRadius? borderRadius;
  final BoxShape shape;
  final Color color;

  const ShimmerBone({
    super.key,
    this.width,
    required this.height,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
    this.color = AppColors.border,
  });

  factory ShimmerBone.circle({required double size, Color? color}) {
    return ShimmerBone(
      width: size,
      height: size,
      shape: BoxShape.circle,
      color: color ?? AppColors.border,
    );
  }

  factory ShimmerBone.pill({
    required double width,
    required double height,
    Color? color,
  }) {
    return ShimmerBone(
      width: width,
      height: height,
      borderRadius: BorderRadius.circular(height / 2),
      color: color ?? AppColors.border,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        shape: shape,
        borderRadius: shape == BoxShape.rectangle
            ? (borderRadius ?? BorderRadius.circular(AppRadius.radiusSm))
            : null,
      ),
    );
  }
}

/// Generic LoadingSkeleton backward-compatible factory.
class LoadingSkeleton extends StatelessWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const LoadingSkeleton({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius,
  });

  factory LoadingSkeleton.card({double height = 140}) {
    return LoadingSkeleton(
      width: double.infinity,
      height: height,
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.radiusLg)),
    );
  }

  factory LoadingSkeleton.text({double width = 120, double height = 16}) {
    return LoadingSkeleton(
      width: width,
      height: height,
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.radiusSm)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ShimmerBone(
        width: width,
        height: height,
        borderRadius: borderRadius,
      ),
    );
  }
}

/// =========================================================================
/// 1. My Orders Screen Skeletons
/// =========================================================================

/// Skeleton matching `_StatusSummary` card with briefcase icon and 5 badges.
class StatusSummarySkeleton extends StatelessWidget {
  const StatusSummarySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.spaceMd,
        vertical: AppSpacing.spaceLg,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.08),
            offset: Offset(0, 4),
            blurRadius: 16,
          ),
        ],
      ),
      child: AppShimmer(
        child: Column(
          children: [
            // Top Row: Briefcase Circle + Title
            Row(
              children: [
                ShimmerBone.circle(size: 38),
                const SizedBox(width: AppSpacing.spaceMd),
                const ShimmerBone(width: 100, height: 18),
              ],
            ),
            const SizedBox(height: 14),

            // 5 Status Badges Row
            Row(
              children: List.generate(5, (index) {
                return Expanded(
                  child: Column(
                    children: [
                      ShimmerBone.circle(size: 34),
                      const SizedBox(height: 6),
                      const ShimmerBone(width: 42, height: 9),
                      const SizedBox(height: 4),
                      const ShimmerBone(width: 18, height: 13),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton matching `_OrderControls` (Search bar + All Status filter).
class OrderControlsSkeleton extends StatelessWidget {
  const OrderControlsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Row(
        children: [
          // Search Box Skeleton
          Expanded(
            flex: 65,
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border, width: 1.2),
              ),
              child: Row(
                children: const [
                  ShimmerBone(width: 18, height: 18),
                  SizedBox(width: 8),
                  ShimmerBone(width: 120, height: 12),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.spaceSm),

          // Filter Dropdown Skeleton
          Expanded(
            flex: 35,
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border, width: 1.2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  ShimmerBone(width: 48, height: 12),
                  ShimmerBone(width: 14, height: 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Exact 1:1 Skeleton replica of `OrderCard`.
class OrderCardSkeleton extends StatelessWidget {
  const OrderCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.spaceLg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.04),
            offset: Offset(0, 2),
            blurRadius: 10,
          ),
        ],
      ),
      child: AppShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Order Number & Status Pill
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    ShimmerBone(width: 75, height: 10),
                    SizedBox(height: 4),
                    ShimmerBone(width: 110, height: 18),
                  ],
                ),
                ShimmerBone.pill(width: 80, height: 24),
              ],
            ),
            const SizedBox(height: 8),

            // Row 2: Date & Items count
            Row(
              children: [
                const ShimmerBone(width: 14, height: 14),
                const SizedBox(width: 6),
                const Expanded(child: ShimmerBone(width: 120, height: 11)),
                ShimmerBone.circle(size: 22),
                const SizedBox(width: 6),
                const ShimmerBone(width: 48, height: 12),
              ],
            ),
            const SizedBox(height: AppSpacing.spaceSm),
            const Divider(
              color: AppColors.surfaceSecondary,
              height: 1,
              thickness: 1,
            ),
            const SizedBox(height: AppSpacing.spaceSm),

            // Row 3: 4 Columns (Payment Method, Payment Status, Prepaid, Grand Total)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Col 1: Payment Method
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ShimmerBone(width: 60, height: 10),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          ShimmerBone.circle(size: 18),
                          const SizedBox(width: 4),
                          const Expanded(child: ShimmerBone(height: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),

                // Col 2: Payment Status
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      ShimmerBone(width: 55, height: 10),
                      SizedBox(height: 6),
                      ShimmerBone(width: 46, height: 12),
                    ],
                  ),
                ),
                const SizedBox(width: 4),

                // Col 3: Prepaid
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ShimmerBone(width: 40, height: 10),
                      const SizedBox(height: 6),
                      ShimmerBone.pill(width: 36, height: 18),
                    ],
                  ),
                ),
                const SizedBox(width: 4),

                // Col 4: Grand Total
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ShimmerBone(width: 50, height: 10),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          ShimmerBone.circle(size: 16),
                          const SizedBox(width: 4),
                          const Expanded(child: ShimmerBone(height: 14)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.spaceLg),

            // Row 4: Action Buttons Skeleton
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    alignment: Alignment.center,
                    child: const ShimmerBone(width: 75, height: 12),
                  ),
                ),
                const SizedBox(width: AppSpacing.spaceSm),
                Expanded(
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    alignment: Alignment.center,
                    child: const ShimmerBone(width: 75, height: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// =========================================================================
/// 2. Home Screen Horizontal Skeletons
/// =========================================================================

/// Skeleton for horizontal Nearest Pharmacies list.
class PharmacyCardsSkeleton extends StatelessWidget {
  const PharmacyCardsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 195,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, __) => Container(
          width: 165,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: AppShimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Image Area
                Container(
                  height: 100,
                  decoration: const BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      ShimmerBone(width: 120, height: 12),
                      SizedBox(height: 4),
                      ShimmerBone(width: 90, height: 10),
                      SizedBox(height: 4),
                      ShimmerBone(width: 60, height: 10),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton for horizontal Popular Products list.
class PopularProductsSkeleton extends StatelessWidget {
  const PopularProductsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 205,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, __) => Container(
          width: 145,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: AppShimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Image Area
                Container(
                  height: 95,
                  decoration: const BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      ShimmerBone(width: 100, height: 12),
                      SizedBox(height: 4),
                      ShimmerBone(width: 65, height: 10),
                      SizedBox(height: 8),
                      ShimmerBone(width: 50, height: 14),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// =========================================================================
/// 3. Address & Detail Screen Skeletons
/// =========================================================================

/// Skeleton replica of `AddressCard`.
class AddressCardSkeleton extends StatelessWidget {
  const AddressCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(AppSpacing.spaceLg),
      child: AppShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ShimmerBone.pill(width: 60, height: 22),
                Row(
                  children: [
                    ShimmerBone.circle(size: 18),
                    const SizedBox(width: 8),
                    ShimmerBone.circle(size: 18),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            const ShimmerBone(width: 140, height: 13),
            const SizedBox(height: 6),
            const ShimmerBone(width: 110, height: 13),
            const SizedBox(height: 6),
            const ShimmerBone(width: double.infinity, height: 13),
          ],
        ),
      ),
    );
  }
}

/// Skeleton for OrderDetailPage.
class OrderDetailSkeleton extends StatelessWidget {
  const OrderDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.spaceLg),
      child: AppShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Info Box
            Container(
              padding: const EdgeInsets.all(AppSpacing.spaceLg),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.borderLg,
                border: Border.fromBorderSide(
                  BorderSide(color: AppColors.border),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      ShimmerBone(width: 80, height: 11),
                      SizedBox(height: 4),
                      ShimmerBone(width: 130, height: 20),
                      SizedBox(height: 4),
                      ShimmerBone(width: 140, height: 12),
                    ],
                  ),
                  ShimmerBone.pill(width: 85, height: 26),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            // Stepper Header
            const ShimmerBone(width: 100, height: 16),
            const SizedBox(height: AppSpacing.spaceMd),
            Container(
              height: 70,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.borderLg,
                border: Border.fromBorderSide(
                  BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            // Items List
            const ShimmerBone(width: 80, height: 16),
            const SizedBox(height: AppSpacing.spaceMd),
            Container(
              height: 120,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.borderLg,
                border: Border.fromBorderSide(
                  BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            // Total Box
            Container(
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: AppRadius.borderLg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton for ProductDetailPage.
class ProductDetailSkeleton extends StatelessWidget {
  const ProductDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: AppShimmer(
        child: Column(
          children: [
            // Product Image Card
            Container(
              width: double.infinity,
              height: 230,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
            ),
            const SizedBox(height: 12),

            // Product Info Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  ShimmerBone(width: 160, height: 18),
                  SizedBox(height: 6),
                  ShimmerBone(width: 120, height: 12),
                  SizedBox(height: 6),
                  ShimmerBone(width: 90, height: 12),
                  SizedBox(height: 14),
                  ShimmerBone(width: 80, height: 22),
                  SizedBox(height: 14),
                  ShimmerBone(width: double.infinity, height: 44),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton for ProductCard in GridView.
class ProductGridCardSkeleton extends StatelessWidget {
  const ProductGridCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: AppShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image area
            Container(
              height: 110,
              decoration: const BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  ShimmerBone(width: 110, height: 12),
                  SizedBox(height: 4),
                  ShimmerBone(width: 80, height: 10),
                  SizedBox(height: 6),
                  ShimmerBone(width: 55, height: 14),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
