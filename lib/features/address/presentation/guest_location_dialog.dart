import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../home/presentation/home_page.dart';
import '../domain/models/address_model.dart';
import 'address_cascade_error_notice.dart';
import 'providers/address_provider.dart';

class GuestLocationDialog extends ConsumerStatefulWidget {
  const GuestLocationDialog({super.key});

  static Future<void> show(BuildContext context) => showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: AppColors.textPrimary.withValues(alpha: .28),
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (_, __, ___) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
      child: const SafeArea(child: GuestLocationDialog()),
    ),
    transitionBuilder: (_, animation, __, child) => SlideTransition(
      position: Tween(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
      child: child,
    ),
  );

  @override
  ConsumerState<GuestLocationDialog> createState() =>
      _GuestLocationDialogState();
}

class _GuestLocationDialogState extends ConsumerState<GuestLocationDialog> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _pickupController = TextEditingController();
  final _extraInfoController = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _pickupController.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _pickupController.removeListener(_refresh);
    _nameController.dispose();
    _phoneController.dispose();
    _pickupController.dispose();
    _extraInfoController.dispose();
    super.dispose();
  }

  bool _isComplete(AddressCascadeState state) =>
      state.selectedDivision != null &&
      state.selectedDistrict != null &&
      state.selectedThana != null &&
      state.selectedArea != null &&
      state.selectedZoneId != null &&
      !state.isCheckingZone &&
      _pickupController.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(addressCascadeProvider);
    final notifier = ref.read(addressCascadeProvider.notifier);

    return PopScope(
      canPop: false,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Material(
            color: AppColors.surface,
            borderRadius: AppRadius.borderModal,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 560,
                maxHeight: MediaQuery.sizeOf(context).height * .9,
              ),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(AppSpacing.spaceXl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Where should we deliver?', style: AppTypography.h2),
                    const SizedBox(height: AppSpacing.spaceXs),
                    Text(
                      'Choose your location to see nearby pharmacies and delivery times.',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.spaceXl),
                    _ResponsiveFieldPair(
                      first: AppTextField(
                        label: 'Full Name (Optional)',
                        hintText: 'Enter full name (optional)',
                        controller: _nameController,
                      ),
                      second: AppTextField(
                        label: 'Contact Number (Optional)',
                        hintText: 'Enter contact number (optional)',
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.spaceLg),
                    Text('Address Information', style: AppTypography.h3),
                    const SizedBox(height: AppSpacing.spaceMd),
                    _ResponsiveFieldPair(
                      first: AppDropdown(
                        label: 'Division *',
                        hintText: 'Select Division',
                        value: state.selectedDivision,
                        items: state.divisions,
                        onChanged: notifier.selectDivision,
                      ),
                      second: AppDropdown(
                        label: 'District *',
                        hintText: 'Select District',
                        disabledHint: 'Select Division first',
                        enabled: state.selectedDivision != null,
                        value: state.selectedDistrict,
                        items: state.districts,
                        onChanged: notifier.selectDistrict,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.spaceMd),
                    _ResponsiveFieldPair(
                      first: AppDropdown(
                        label: 'Thana *',
                        hintText: 'Select Thana',
                        disabledHint: 'Select District first',
                        enabled: state.selectedDistrict != null,
                        value: state.selectedThana,
                        items: state.thanas,
                        onChanged: notifier.selectThana,
                      ),
                      second: AppDropdown(
                        label: 'Area *',
                        hintText: 'Select Area',
                        disabledHint: 'Select Thana first',
                        enabled: state.selectedThana != null,
                        value: state.selectedArea,
                        items: state.areas,
                        onChanged: notifier.selectArea,
                      ),
                    ),
                    if (state.failure != null) ...[
                      const SizedBox(height: AppSpacing.spaceSm),
                      AddressCascadeErrorNotice(
                        failure: state.failure!,
                        onRetry: notifier.retry,
                      ),
                    ],
                    if (state.selectedArea != null &&
                        !state.isCheckingZone &&
                        state.selectedZoneId == null &&
                        state.failure != AddressCascadeFailure.zone) ...[
                      const SizedBox(height: AppSpacing.spaceSm),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Expanded(
                            child: Text(
                              'Delivery is not available yet, or the zone could not be checked.',
                              style: TextStyle(
                                color: AppColors.statusCancelledForeground,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                notifier.selectArea(state.selectedArea),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.spaceMd),
                    AppTextField(
                      label: 'Pickup Point / Describe Place *',
                      hintText: 'e.g. Wapdarpur Fakira Garments 1st gate',
                      controller: _pickupController,
                    ),
                    const SizedBox(height: AppSpacing.spaceMd),
                    AppTextField(
                      label: 'Extra Info for Delivery (Optional)',
                      hintText: 'e.g. 2nd floor, room 203',
                      controller: _extraInfoController,
                    ),
                    const SizedBox(height: AppSpacing.spaceXl),
                    AppButton(
                      label: 'Save & Continue',
                      isLoading: _saving,
                      onPressed: _isComplete(state) && !_saving
                          ? () => _save(context, state)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context, AddressCascadeState state) async {
    setState(() => _saving = true);
    String nameOf(List<LocationItem> items, String? id) =>
        items.firstWhere((item) => item.id == id).name;

    await ref
        .read(activeAddressProvider.notifier)
        .saveNewAddress(
          AddressModel(
            id: 'guest_${DateTime.now().millisecondsSinceEpoch}',
            fullName: _nameController.text.trim(),
            contactNumber: _phoneController.text.trim(),
            division: nameOf(state.divisions, state.selectedDivision),
            district: nameOf(state.districts, state.selectedDistrict),
            thana: nameOf(state.thanas, state.selectedThana),
            area: nameOf(state.areas, state.selectedArea),
            pickupPoint: _pickupController.text.trim(),
            extraInfo: _extraInfoController.text.trim().isEmpty
                ? null
                : _extraInfoController.text.trim(),
            isActive: true,
            divisionId: state.selectedDivision,
            districtId: state.selectedDistrict,
            thanaId: state.selectedThana,
            areaId: state.selectedArea,
            zoneId: state.selectedZoneId,
          ),
        );
    ref.invalidate(pharmaciesProvider);
    ref.invalidate(popularProductsProvider);
    ref.invalidate(homePharmaciesProvider);
    ref.invalidate(homeProductSectionsProvider);
    if (context.mounted) Navigator.of(context).pop();
  }
}

class _ResponsiveFieldPair extends StatelessWidget {
  final Widget first;
  final Widget second;

  const _ResponsiveFieldPair({required this.first, required this.second});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 480) {
        return Column(
          children: [
            first,
            const SizedBox(height: AppSpacing.spaceMd),
            second,
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: AppSpacing.spaceLg),
          Expanded(child: second),
        ],
      );
    },
  );
}
