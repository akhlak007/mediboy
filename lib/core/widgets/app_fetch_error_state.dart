import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

class AppFetchErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onLoadAgain;

  const AppFetchErrorState({
    super.key,
    required this.message,
    required this.onLoadAgain,
  });

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.spaceXl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 48,
            color: AppColors.statusCancelledForeground,
          ),
          const SizedBox(height: AppSpacing.spaceMd),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.spaceLg),
          OutlinedButton.icon(
            onPressed: onLoadAgain,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Load Again'),
          ),
        ],
      ),
    ),
  );
}
