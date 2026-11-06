import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/address_card.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import 'providers/address_provider.dart';
import 'add_address_sheet.dart';
import '../../home/presentation/home_page.dart';

class DeliveryAddressesSheet extends ConsumerStatefulWidget {
  const DeliveryAddressesSheet({super.key});

  @override
  ConsumerState<DeliveryAddressesSheet> createState() =>
      _DeliveryAddressesSheetState();

  static Future<void> show(BuildContext context) {
    return AppModalSheet.show(
      context: context,
      title: 'Delivery Addresses',
      subtitle: 'Manage your delivery addresses',
      headerIcon: Icons.location_on_outlined,
      headerBackgroundColor: AppColors.primary,
      child: const DeliveryAddressesSheet(),
    );
  }
}

class _DeliveryAddressesSheetState
    extends ConsumerState<DeliveryAddressesSheet> {
  String? _mutatingAddressId;

  @override
  Widget build(BuildContext context) {
    final addressesAsync = ref.watch(savedAddressesProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        addressesAsync.when(
          data: (addresses) {
            if (addresses.isEmpty) {
              return EmptyState(
                icon: Icons.location_off_outlined,
                title: 'No Addresses Found',
                description: 'Add a delivery address to complete your orders.',
                buttonLabel: '+ Add New Address',
                onAction: () => AddAddressSheet.show(context),
              );
            }

            final visibleAddresses = addresses.take(3).toList();
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visibleAddresses.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.spaceMd),
              itemBuilder: (context, index) {
                final addr = visibleAddresses[index];
                final isBusy = _mutatingAddressId == addr.id;
                return AddressCard(
                  address: addr,
                  isBusy: isBusy,
                  onSelectActive: _mutatingAddressId == null
                      ? () => _setActive(context, ref, addr.id)
                      : null,
                  onEdit: _mutatingAddressId == null
                      ? () {
                          AddAddressSheet.show(context, initialAddress: addr);
                        }
                      : null,
                  onDelete: _mutatingAddressId == null
                      ? () => _confirmDelete(context, ref, addr.id)
                      : null,
                );
              },
            );
          },
          loading: () => Column(
            children: const [
              AddressCardSkeleton(),
              SizedBox(height: AppSpacing.spaceMd),
              AddressCardSkeleton(),
            ],
          ),
          error: (err, stack) => Column(
            children: [
              Text(
                'Unable to load saved addresses.',
                style: TextStyle(color: AppColors.statusCancelledForeground),
              ),
              const SizedBox(height: AppSpacing.spaceSm),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(savedAddressesProvider),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.spaceLg),
        InkWell(
          onTap: () {
            AddAddressSheet.show(context);
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderStrong, width: 1.2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  'Add New Address',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    String addressId,
  ) async {
    final confirmed = await AppModalSheet.show<bool>(
      context: context,
      title: 'Delete address?',
      subtitle: 'Are you sure you want to delete this address?',
      isDismissible: false,
      child: Builder(
        builder: (sheetContext) => Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(sheetContext).pop(false),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: AppSpacing.spaceMd),
            Expanded(
              child: ElevatedButton(
                onPressed: () => Navigator.of(sheetContext).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.statusCancelledForeground,
                  foregroundColor: AppColors.surface,
                ),
                child: const Text('Delete'),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    if (_mutatingAddressId != null) return;
    setState(() => _mutatingAddressId = addressId);
    try {
      await ref.read(activeAddressProvider.notifier).deleteAddress(addressId);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete address: $error'),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () => _confirmDelete(context, ref, addressId),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _mutatingAddressId = null);
    }
  }

  Future<void> _setActive(
    BuildContext context,
    WidgetRef ref,
    String addressId,
  ) async {
    if (_mutatingAddressId != null) return;
    setState(() => _mutatingAddressId = addressId);
    try {
      await ref.read(activeAddressProvider.notifier).setActive(addressId);
      ref.invalidate(pharmaciesProvider);
      ref.invalidate(popularProductsProvider);
      ref.invalidate(homePharmaciesProvider);
      ref.invalidate(homeProductSectionsProvider);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to change address: $error'),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () => _setActive(context, ref, addressId),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _mutatingAddressId = null);
    }
  }
}
