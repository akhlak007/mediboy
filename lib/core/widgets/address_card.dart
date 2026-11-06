import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../../features/address/domain/models/address_model.dart';

final _invisibleDisplayCharacters = RegExp(r'[\u200B-\u200D\u2060\uFEFF]');

String _cleanDisplayValue(String? value) =>
    (value ?? '').replaceAll(_invisibleDisplayCharacters, '').trim();

class AddressCard extends StatelessWidget {
  final AddressModel address;
  final VoidCallback? onSelectActive;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isBusy;

  const AddressCard({
    super.key,
    required this.address,
    required this.onSelectActive,
    required this.onEdit,
    required this.onDelete,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = address.isActive;
    final addressText = [
      address.pickupPoint,
      address.area,
      address.thana,
      address.district,
      address.division,
    ].map(_cleanDisplayValue).where((value) => value.isNotEmpty).join(', ');
    final detailRows = <(String, String)>[
      ('Name', _cleanDisplayValue(address.fullName)),
      ('Contact', _cleanDisplayValue(address.contactNumber)),
      ('Address', addressText),
    ].where((row) => row.$2.isNotEmpty).toList(growable: false);
    final note = _cleanDisplayValue(address.extraInfo);

    return GestureDetector(
      onTap: isActive || isBusy ? null : onSelectActive,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive ? AppColors.primary : AppColors.border,
            width: isActive ? 1.5 : 1.0,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [
                  const BoxShadow(
                    color: AppColors.shadowSoft,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
        ),
        padding: const EdgeInsets.all(AppSpacing.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Active Pill on Left & Action Icons on Right
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (isActive)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.statusDeliveredBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: AppColors.statusDeliveredForeground,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Active',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.statusDeliveredForeground,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Text(
                    'Tap to set active',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade500,
                    ),
                  ),
                Row(
                  children: [
                    if (isActive)
                      const Padding(
                        padding: EdgeInsets.only(right: 12),
                        child: Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: AppColors.statusDeliveredForeground,
                        ),
                      ),
                    if (isBusy)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    else ...[
                      InkWell(
                        onTap: onEdit,
                        borderRadius: BorderRadius.circular(4),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: onDelete,
                        borderRadius: BorderRadius.circular(4),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            if (detailRows.isNotEmpty || note.isNotEmpty)
              const SizedBox(height: AppSpacing.spaceMd),

            for (var index = 0; index < detailRows.length; index++) ...[
              if (index > 0) const SizedBox(height: AppSpacing.spaceXs),
              _AddressDetailRow(
                label: detailRows[index].$1,
                value: detailRows[index].$2,
              ),
            ],
            if (note.isNotEmpty) ...[
              if (detailRows.isNotEmpty)
                const SizedBox(height: AppSpacing.spaceXs),
              _AddressDetailRow(label: 'Note', value: note, secondary: true),
            ],
          ],
        ),
      ),
    );
  }
}

class _AddressDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool secondary;

  const _AddressDetailRow({
    required this.label,
    required this.value,
    this.secondary = false,
  });

  @override
  Widget build(BuildContext context) => RichText(
    text: TextSpan(
      style: AppTypography.bodySmall.copyWith(
        color: secondary ? AppColors.textSecondary : AppColors.textPrimary,
      ),
      children: [
        TextSpan(
          text: '$label: ',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        TextSpan(text: value),
      ],
    ),
  );
}
