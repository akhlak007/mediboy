import 'package:flutter/material.dart';

class AppImage extends StatelessWidget {
  final String? imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final IconData fallbackIcon;
  final Color? fallbackBgColor;
  final Color? fallbackIconColor;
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
      imageWidget = _buildAssetOrIconFallback(
        targetMemCacheWidth,
        targetMemCacheHeight,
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
      color: const Color(0xFFF1F5F9),
      child: const Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Color(0xFF333082),
          ),
        ),
      ),
    );
  }

  Widget _buildAssetOrIconFallback([int? cacheW, int? cacheH]) {
    return Image.asset(
      'assets/images/dummy_medicine.png',
      width: width,
      height: height,
      fit: fit,
      cacheWidth: cacheW,
      cacheHeight: cacheH,
      errorBuilder: (_, __, ___) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: fallbackBgColor ?? const Color(0xFFF8FAFC),
          borderRadius: borderRadius,
        ),
        child: Center(
          child: Icon(
            fallbackIcon,
            color: fallbackIconColor ?? const Color(0xFF333082),
            size: (height != null && height! < 50) ? 24 : 36,
          ),
        ),
      ),
    );
  }
}
