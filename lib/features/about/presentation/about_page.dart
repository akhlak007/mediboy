import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About Mediboy')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.spaceLg),
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.spaceXl),
            Container(
              padding: const EdgeInsets.all(AppSpacing.spaceLg),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_pharmacy_rounded,
                size: 64,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.spaceLg),
            Text('Mediboy v1.0.0', style: AppTypography.h2),
            Text(
              'Online Medicine & Pharmacy Delivery App',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.spaceXxl),

            Container(
              padding: const EdgeInsets.all(AppSpacing.spaceLg),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.borderLg,
                border: Border.fromBorderSide(
                  BorderSide(color: AppColors.border),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Our Mission', style: AppTypography.h4),
                  const SizedBox(height: AppSpacing.spaceXs),
                  Text(
                    'Mediboy connects licensed local pharmacies with customers, delivering genuine medicines, healthcare, and personal care products in 45 minutes.',
                    style: AppTypography.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
