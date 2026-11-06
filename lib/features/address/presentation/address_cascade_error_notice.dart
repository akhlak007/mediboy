import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import 'providers/address_provider.dart';

class AddressCascadeErrorNotice extends StatelessWidget {
  final AddressCascadeFailure failure;
  final VoidCallback onRetry;

  const AddressCascadeErrorNotice({
    super.key,
    required this.failure,
    required this.onRetry,
  });

  String get _message => switch (failure) {
    AddressCascadeFailure.divisions =>
      'Unable to load divisions. Check your connection and try again.',
    AddressCascadeFailure.districts =>
      'Unable to load districts. Please try again.',
    AddressCascadeFailure.thanas => 'Unable to load thanas. Please try again.',
    AddressCascadeFailure.areas => 'Unable to load areas. Please try again.',
    AddressCascadeFailure.zone =>
      'Unable to check delivery availability. Please try again.',
  };

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.spaceSm),
    decoration: const BoxDecoration(
      color: AppColors.statusCancelledBg,
      borderRadius: AppRadius.borderMd,
    ),
    child: Row(
      children: [
        const Icon(
          Icons.error_outline_rounded,
          color: AppColors.statusCancelledForeground,
        ),
        const SizedBox(width: AppSpacing.spaceSm),
        Expanded(
          child: Text(
            _message,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.statusCancelledForeground,
            ),
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    ),
  );
}
