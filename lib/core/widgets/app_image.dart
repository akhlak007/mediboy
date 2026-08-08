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
  });

  @override
  Widget build(BuildContext context) {
    Widget imageWidget;
    final url = imageUrl?.trim() ?? '';

    if (url.startsWith('http://') || url.startsWith('https://')) {
      imageWidget = Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _buildPlaceholder();
        },
        errorBuilder: (context, error, stackTrace) {
          return _buildAssetOrIconFallback();
        },
      );
    } else if (url.startsWith('assets/')) {
      imageWidget = Image.asset(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return _buildAssetOrIconFallback();
        },
      );
    } else {
      imageWidget = _buildAssetOrIconFallback();
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: imageWidget,
      );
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
          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF333082)),
        ),
      ),
    );
  }

  Widget _buildAssetOrIconFallback() {
    return Image.asset(
      'assets/images/dummy_medicine.png',
      width: width,
      height: height,
      fit: fit,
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
