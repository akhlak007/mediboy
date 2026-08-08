import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/buttons/app_button.dart';

class PrescriptionsPage extends StatelessWidget {
  const PrescriptionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Prescription')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Upload Prescription', style: AppTypography.h2),
            Text(
              'Upload a clear photo of your prescription to order prescribed medicines directly.',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            // Dropzone Box
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: AppColors.primaryLight.withValues(alpha: 0.5),
                borderRadius: AppRadius.borderLg,
                border: Border.all(color: AppColors.primary, width: 1.5),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.cloud_upload_outlined,
                    size: 48,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: AppSpacing.spaceSm),
                  Text(
                    'Tap to select photo or take picture',
                    style: AppTypography.h4.copyWith(color: AppColors.primary),
                  ),
                  Text('Supports JPG, PNG, PDF', style: AppTypography.caption),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            AppButton(
              label: 'Submit Prescription',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Prescription uploaded successfully! Pharmacist will review in 15 mins.',
                    ),
                    backgroundColor: AppColors.statusDeliveredForeground,
                  ),
                );
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
