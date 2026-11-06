import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'local_image_provider.dart';

class AppImage extends StatelessWidget {
  final String? imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final IconData fallbackIcon;
  final Color? fallbackBgColor;
  final Color? fallbackIconColor;
  final String? fallbackAsset;
  final bool useDefaultFallbackAsset;
  final BorderRadius? borderRadius;
  final int? memCacheWidth;
  final int? memCacheHeight;

  const AppImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackIcon = Icons.medication_rounded,
    this.fallbackBgColor,
    this.fallbackIconColor,
    this.fallbackAsset,
    this.useDefaultFallbackAsset = true,
    this.borderRadius,
    this.memCacheWidth,
    this.memCacheHeight,
  });

  @override
  Widget build(BuildContext context) {
    Widget imageWidget;
    final url = imageUrl?.trim() ?? '';
    final dpr = MediaQuery.of(context).devicePixelRatio;

    final targetMemCacheWidth =
        memCacheWidth ??
        ((width != null && width! > 0 && !width!.isInfinite)
            ? (width! * dpr).round()
            : null);
    final targetMemCacheHeight =
        memCacheHeight ??
        ((height != null && height! > 0 && !height!.isInfinite)
            ? (height! * dpr).round()
            : null);

    if (url.startsWith('http://') || url.startsWith('https://')) {
      imageWidget = Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: targetMemCacheWidth,
        cacheHeight: targetMemCacheHeight,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _buildPlaceholder();
        },
        errorBuilder: (context, error, stackTrace) {
          return _buildAssetOrIconFallback(
            targetMemCacheWidth,
            targetMemCacheHeight,
          );
        },
      );
    } else if (url.startsWith('assets/')) {
      imageWidget = Image.asset(
        url,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: targetMemCacheWidth,
        cacheHeight: targetMemCacheHeight,
        errorBuilder: (context, error, stackTrace) {
          return _buildAssetOrIconFallback(
            targetMemCacheWidth,
            targetMemCacheHeight,
          );
        },
      );
    } else {
      final provider = localImageProvider(url);
      imageWidget = provider == null
          ? _buildAssetOrIconFallback(targetMemCacheWidth, targetMemCacheHeight)
          : Image(
              image: ResizeImage.resizeIfNeeded(
                targetMemCacheWidth,
                targetMemCacheHeight,
                provider,
              ),
              width: width,
              height: height,
              fit: fit,
              errorBuilder: (_, __, ___) => _buildAssetOrIconFallback(
                targetMemCacheWidth,
                targetMemCacheHeight,
              ),
            );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: imageWidget);
    }

    return imageWidget;
  }

  Widget _buildPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: AppColors.surfaceSecondary,
      child: const Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildAssetOrIconFallback([int? cacheW, int? cacheH]) {
    final asset =
        fallbackAsset ??
        (useDefaultFallbackAsset ? 'assets/images/dummy_medicine.png' : null);
    if (asset == null || asset.isEmpty) return _buildIconFallback();
    return Image.asset(
      asset,
      width: width,
      height: height,
      fit: fit,
      cacheWidth: cacheW,
      cacheHeight: cacheH,
      errorBuilder: (_, __, ___) => _buildIconFallback(),
    );
  }

  Widget _buildIconFallback() => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: fallbackBgColor ?? AppColors.background,
      borderRadius: borderRadius,
    ),
    child: Center(
      child: Icon(
        fallbackIcon,
        color: fallbackIconColor ?? AppColors.primary,
        size: (height != null && height! < 50) ? 24 : 36,
      ),
    ),
  );
}
