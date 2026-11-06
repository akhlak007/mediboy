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

class DeliveryAddressesSheet extends ConsumerWidget {
  const DeliveryAddressesSheet({super.key});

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                return AddressCard(
                  address: addr,
                  onSelectActive: () async {
                    await ref
                        .read(activeAddressProvider.notifier)
                        .setActive(addr.id);
                    ref.invalidate(pharmaciesProvider);
                    ref.invalidate(popularProductsProvider);
                    ref.invalidate(homePharmaciesProvider);
                    ref.invalidate(homeProductSectionsProvider);
                  },
                  onEdit: () {
                    AddAddressSheet.show(context, initialAddress: addr);
                  },
                  onDelete: () {
                    ref
                        .read(activeAddressProvider.notifier)
                        .deleteAddress(addr.id);
                  },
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
          error: (err, stack) => const Text('Error loading addresses'),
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
}
