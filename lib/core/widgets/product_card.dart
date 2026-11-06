import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/currency_formatter.dart';
import 'buttons/app_button.dart';
import '../../features/product/domain/models/product_model.dart';

import '../widgets/app_image.dart';

class ProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final VoidCallback onAddToCart;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.borderLg,
          boxShadow: AppElevation.elevationLow,
          border: Border.fromBorderSide(
            BorderSide(color: AppColors.border, width: 1),
          ),
        ),
        padding: const EdgeInsets.all(AppSpacing.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // OTC Badge
            if (product.isOtc)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.spaceSm,
                  vertical: AppSpacing.spaceXs / 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: AppRadius.borderFull,
                ),
                child: Text(
                  'OTC Medicine',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.spaceSm),
            Center(
              child: AppImage(
                imageUrl: product.imageUrl,
                width: 82,
                height: 72,
                fit: BoxFit.cover,
                borderRadius: AppRadius.borderMd,
              ),
            ),
            const SizedBox(height: AppSpacing.spaceSm),
            // Title & Strength
            Text(
              product.catalogTitle,
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            // Form (Tablet / Capsule)
            Text(
              product.form,
              style: AppTypography.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.spaceSm),
            // Price & MRP
            Row(
              children: [
                Text(
                  CurrencyFormatter.format(product.price),
                  style: AppTypography.priceMain.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                if (product.mrp > product.price) ...[
                  const SizedBox(width: 4),
                  Text(
                    CurrencyFormatter.format(product.mrp),
                    style: AppTypography.priceMRP,
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.spaceMd),
            // Add to Cart Button
            AppButton(
              label: 'Add to Cart',
              variant: AppButtonVariant.secondary,
              onPressed: onAddToCart,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.spaceSm),
            ),
          ],
        ),
      ),
    );
  }
}
