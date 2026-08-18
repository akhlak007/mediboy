import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../home/presentation/home_page.dart';
import '../domain/models/address_model.dart';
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
  final _pickupController = TextEditingController();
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
    _pickupController.dispose();
    super.dispose();
  }

  bool _isComplete(AddressCascadeState state) =>
      state.selectedDivision != null &&
      state.selectedDistrict != null &&
      state.selectedThana != null &&
      state.selectedArea != null &&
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
                    AppDropdown(
                      label: 'Division',
                      hintText: 'Select Division',
                      value: state.selectedDivision,
                      items: state.divisions,
                      onChanged: notifier.selectDivision,
                    ),
                    const SizedBox(height: AppSpacing.spaceMd),
                    AppDropdown(
                      label: 'District',
                      hintText: 'Select District',
                      disabledHint: 'Select Division first',
                      enabled: state.selectedDivision != null,
                      value: state.selectedDistrict,
                      items: state.districts,
                      onChanged: notifier.selectDistrict,
                    ),
                    const SizedBox(height: AppSpacing.spaceMd),
                    AppDropdown(
                      label: 'Thana',
                      hintText: 'Select Thana',
                      disabledHint: 'Select District first',
                      enabled: state.selectedDistrict != null,
                      value: state.selectedThana,
                      items: state.thanas,
                      onChanged: notifier.selectThana,
                    ),
                    const SizedBox(height: AppSpacing.spaceMd),
                    AppDropdown(
                      label: 'Area',
                      hintText: 'Select Area',
                      disabledHint: 'Select Thana first',
                      enabled: state.selectedThana != null,
                      value: state.selectedArea,
                      items: state.areas,
                      onChanged: notifier.selectArea,
                    ),
                    const SizedBox(height: AppSpacing.spaceMd),
                    AppTextField(
                      label: 'Pickup Point / Drop Point',
                      hintText: 'e.g. House 12, Link Road',
                      controller: _pickupController,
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
            fullName: '',
            contactNumber: '',
            division: nameOf(state.divisions, state.selectedDivision),
            district: nameOf(state.districts, state.selectedDistrict),
            thana: nameOf(state.thanas, state.selectedThana),
            area: nameOf(state.areas, state.selectedArea),
            pickupPoint: _pickupController.text.trim(),
            isActive: true,
          ),
        );
    ref.invalidate(pharmaciesProvider);
    ref.invalidate(popularProductsProvider);
    if (context.mounted) Navigator.of(context).pop();
  }
}
