import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/app_text_field.dart';

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Query Support', style: AppTypography.h2),
            Text(
              'Have a question about your order or delivery? Send us a message.',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            const AppTextField(
              label: 'Subject',
              hintText: 'e.g. Delivery status question',
            ),
            const SizedBox(height: AppSpacing.spaceMd),

            const AppTextField(
              label: 'Message',
              hintText: 'Describe your query here...',
              maxLines: 4,
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            AppButton(
              label: 'Submit Support Query',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Support ticket created. Our team will contact you shortly.',
                    ),
                    backgroundColor: AppColors.primary,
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
