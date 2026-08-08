import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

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
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceSecondary,
      highlightColor: Colors.white,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceSecondary,
          borderRadius: borderRadius ?? AppRadius.borderMd,
        ),
      ),
    );
  }
}
