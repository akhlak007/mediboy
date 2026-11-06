import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../domain/models/address_model.dart';
import 'address_cascade_error_notice.dart';
import 'providers/address_provider.dart';

class AddAddressSheet extends ConsumerStatefulWidget {
  final AddressModel? initialAddress;
  final VoidCallback? onSaved;

  const AddAddressSheet({super.key, this.initialAddress, this.onSaved});

  static Future<void> show(
    BuildContext context, {
    AddressModel? initialAddress,
  }) {
    return AppModalSheet.show(
      context: context,
      title: initialAddress == null ? 'Add New Address' : 'Edit Address',
      child: AddAddressSheet(initialAddress: initialAddress),
    );
  }

  @override
  ConsumerState<AddAddressSheet> createState() => _AddAddressSheetState();
}

class _AddAddressSheetState extends ConsumerState<AddAddressSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _pickupController;
  late final TextEditingController _extraInfoController;
  String? _validationMessage;

  @override
  void initState() {
    super.initState();
    final init = widget.initialAddress;
    final profile = ref.read(authStateProvider).user;
    _nameController = TextEditingController(
      text: init?.fullName ?? profile?.fullName ?? '',
    );
    _phoneController = TextEditingController(
      text: init?.contactNumber ?? profile?.phone ?? '',
    );
    _pickupController = TextEditingController(text: init?.pickupPoint ?? '');
    _extraInfoController = TextEditingController(text: init?.extraInfo ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _pickupController.dispose();
    _extraInfoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cascadeState = ref.watch(addressCascadeProvider);
    final cascadeNotifier = ref.read(addressCascadeProvider.notifier);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: 'Full Name *',
          hintText: 'Full Name',
          controller: _nameController,
        ),
        const SizedBox(height: AppSpacing.spaceMd),
        AppTextField(
          label: 'Contact Number *',
          hintText: '01616815056',
          controller: _phoneController,
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: AppSpacing.spaceMd),

        // Division
        AppDropdown(
          label: 'Division *',
          hintText: 'Select Division',
          value: cascadeState.selectedDivision,
          items: cascadeState.divisions,
          onChanged: (val) => cascadeNotifier.selectDivision(val),
        ),
        const SizedBox(height: AppSpacing.spaceMd),

        // District (Disabled if Division not selected)
        AppDropdown(
          label: 'District *',
          hintText: 'Select District',
          disabledHint: 'Select Division first',
          enabled: cascadeState.selectedDivision != null,
          value: cascadeState.selectedDistrict,
          items: cascadeState.districts,
          onChanged: (val) => cascadeNotifier.selectDistrict(val),
        ),
        const SizedBox(height: AppSpacing.spaceMd),

        // Thana (Disabled if District not selected)
        AppDropdown(
          label: 'Thana *',
          hintText: 'Select Thana',
          disabledHint: 'Select District first',
          enabled: cascadeState.selectedDistrict != null,
          value: cascadeState.selectedThana,
          items: cascadeState.thanas,
          onChanged: (val) => cascadeNotifier.selectThana(val),
        ),
        const SizedBox(height: AppSpacing.spaceMd),

        // Area (Disabled if Thana not selected)
        AppDropdown(
          label: 'Area *',
          hintText: 'Select Area',
          disabledHint: 'Select Thana first',
          enabled: cascadeState.selectedThana != null,
          value: cascadeState.selectedArea,
          items: cascadeState.areas,
          onChanged: (val) => cascadeNotifier.selectArea(val),
        ),
        if (cascadeState.failure != null) ...[
          const SizedBox(height: AppSpacing.spaceSm),
          AddressCascadeErrorNotice(
            failure: cascadeState.failure!,
            onRetry: cascadeNotifier.retry,
          ),
        ],
        const SizedBox(height: AppSpacing.spaceMd),

        AppTextField(
          label: 'Pickup Point / Describe Place *',
          hintText: 'e.g. House 12, Link Road',
          controller: _pickupController,
        ),
        const SizedBox(height: AppSpacing.spaceMd),

        AppTextField(
          label: 'Extra Info for Delivery (Optional)',
          hintText: 'e.g. Near MediPlus Pharmacy',
          controller: _extraInfoController,
        ),
        const SizedBox(height: AppSpacing.spaceXl),

        if (_validationMessage != null) ...[
          Text(
            _validationMessage!,
            style: const TextStyle(color: Colors.red, fontSize: 12),
          ),
          const SizedBox(height: AppSpacing.spaceMd),
        ],

        AppButton(
          label: widget.initialAddress == null
              ? 'Save Address'
              : 'Update Address',
          onPressed: () async {
            if (_nameController.text.trim().isEmpty ||
                _phoneController.text.trim().isEmpty ||
                _pickupController.text.trim().isEmpty ||
                cascadeState.selectedDivision == null ||
                cascadeState.selectedDistrict == null ||
                cascadeState.selectedThana == null ||
                cascadeState.selectedArea == null ||
                cascadeState.selectedZoneId == null) {
              setState(() {
                _validationMessage =
                    'Please complete your name, phone number and full delivery address.';
              });
              return;
            }
            setState(() => _validationMessage = null);

            final divItem = cascadeState.divisions.firstWhere(
              (d) => d.id == cascadeState.selectedDivision,
              orElse: () => const LocationItem(id: 'div_dhaka', name: 'Dhaka'),
            );
            final distItem = cascadeState.districts.firstWhere(
              (d) => d.id == cascadeState.selectedDistrict,
              orElse: () =>
                  const LocationItem(id: 'dist_nanganj', name: 'Narayanganj'),
            );
            final thanaItem = cascadeState.thanas.firstWhere(
              (t) => t.id == cascadeState.selectedThana,
              orElse: () => const LocationItem(
                id: 'thana_ngj_sadar',
                name: 'Narayanganj Sadar',
              ),
            );
            final areaItem = cascadeState.areas.firstWhere(
              (a) => a.id == cascadeState.selectedArea,
              orElse: () =>
                  const LocationItem(id: 'area_bb_road', name: 'BB. Road'),
            );

            final newAddr = AddressModel(
              id:
                  widget.initialAddress?.id ??
                  'addr_${DateTime.now().millisecondsSinceEpoch}',
              fullName: _nameController.text.trim(),
              contactNumber: _phoneController.text.trim(),
              division: divItem.name,
              district: distItem.name,
              thana: thanaItem.name,
              area: areaItem.name,
              pickupPoint: _pickupController.text.trim(),
              extraInfo: _extraInfoController.text.trim(),
              isActive: widget.initialAddress?.isActive ?? true,
              divisionId: cascadeState.selectedDivision,
              districtId: cascadeState.selectedDistrict,
              thanaId: cascadeState.selectedThana,
              areaId: cascadeState.selectedArea,
              zoneId: cascadeState.selectedZoneId,
            );

            await ref
                .read(activeAddressProvider.notifier)
                .saveNewAddress(newAddr);
            if (context.mounted && widget.onSaved != null) {
              widget.onSaved!();
            } else if (context.mounted) {
              Navigator.of(context).pop();
            }
          },
        ),
      ],
    );
  }
}
