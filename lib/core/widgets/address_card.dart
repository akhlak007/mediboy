import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../../features/address/domain/models/address_model.dart';

class AddressCard extends StatelessWidget {
  final AddressModel address;
  final VoidCallback onSelectActive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const AddressCard({
    super.key,
    required this.address,
    required this.onSelectActive,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(
          color: address.isActive ? AppColors.primary : AppColors.border,
          width: address.isActive ? 2.0 : 1.0,
        ),
        boxShadow: address.isActive
            ? AppElevation.elevationMedium
            : AppElevation.elevationLow,
      ),
      padding: const EdgeInsets.all(AppSpacing.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Active Badge & Radio Check
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Radio<bool>(
                    value: true,
                    groupValue: address.isActive,
                    onChanged: (_) => onSelectActive(),
                    activeColor: AppColors.primary,
                  ),
                  Text(address.fullName, style: AppTypography.h4),
                ],
              ),
              if (address.isActive)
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
                    'Active',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.spaceXs),
          // Contact Number
          Padding(
            padding: const EdgeInsets.only(left: 48.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  address.contactNumber,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.spaceXs),
                Text(address.fullAddressText, style: AppTypography.bodySmall),
                if (address.extraInfo != null &&
                    address.extraInfo!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.spaceXs),
                  Text(
                    'Note: ${address.extraInfo}',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.spaceMd),
          const Divider(),
          const SizedBox(height: AppSpacing.spaceSm),
          // Actions Row (Edit & Delete)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
                label: Text(
                  'Edit',
                  style: AppTypography.button.copyWith(
                    color: AppColors.primary,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.spaceSm),
              TextButton.icon(
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 16,
                  color: AppColors.statusCancelledForeground,
                ),
                label: Text(
                  'Delete',
                  style: AppTypography.button.copyWith(
                    color: AppColors.statusCancelledForeground,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
