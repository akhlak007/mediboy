import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/status_stepper.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/pharmacy_card.dart';
import '../../../core/widgets/product_card.dart';
import '../../../core/widgets/address_card.dart';
import '../../../features/address/domain/models/address_model.dart';
import '../../../features/orders/domain/models/order_model.dart';
import '../../../features/pharmacy/domain/models/pharmacy_model.dart';
import '../../../features/product/domain/models/product_model.dart';

class DesignSystemPage extends StatelessWidget {
  const DesignSystemPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mediboy Design System Showcase'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('1. Semantic Status Pills'),
            Wrap(
              spacing: AppSpacing.spaceSm,
              runSpacing: AppSpacing.spaceSm,
              children: [
                StatusPill.fromOrderStatus(OrderStatus.pending),
                StatusPill.fromOrderStatus(OrderStatus.confirmed),
                StatusPill.fromOrderStatus(OrderStatus.onTheWay),
                StatusPill.fromOrderStatus(OrderStatus.delivered),
                StatusPill.fromOrderStatus(OrderStatus.cancelled),
                StatusPill.fromOrderStatus(OrderStatus.processing),
                StatusPill.fromPaymentStatus(PaymentStatus.paid),
                StatusPill.fromPaymentStatus(PaymentStatus.pending),
                StatusPill.fromPaymentMethod(PaymentMethod.prepaid),
                StatusPill.fromPaymentMethod(PaymentMethod.cashOnDelivery),
              ],
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            _buildSectionHeader('2. Order Status Stepper'),
            StatusStepper(currentStatus: OrderStatus.confirmed),
            const SizedBox(height: AppSpacing.spaceXl),

            _buildSectionHeader('3. App Buttons'),
            AppButton(label: 'Primary Action Button', onPressed: () {}),
            const SizedBox(height: AppSpacing.spaceSm),
            AppButton(
              label: 'Secondary Outline Button',
              variant: AppButtonVariant.secondary,
              onPressed: () {},
            ),
            const SizedBox(height: AppSpacing.spaceSm),
            AppButton(
              label: 'Danger Action Button',
              variant: AppButtonVariant.danger,
              onPressed: () {},
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            _buildSectionHeader('4. Form Fields & Dropdowns'),
            const AppTextField(
              label: 'Full Name',
              hintText: 'Enter your full name',
            ),
            const SizedBox(height: AppSpacing.spaceMd),
            const AppDropdown(
              label: 'Division',
              hintText: 'Select Division',
              value: 'div_dhaka',
              items: [LocationItem(id: 'div_dhaka', name: 'Dhaka')],
              onChanged: null,
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            _buildSectionHeader('5. Component Cards'),
            PharmacyCard(
              pharmacy: const PharmacyModel(
                id: '1',
                name: 'MediPlus Pharmacy',
                rating: 4.5,
                address: 'BB. Road Dhaka Narayanganj Link Road',
                hours: '10 Am-12 PM',
                eta: '45 min',
                distanceKm: 1.4,
              ),
            ),
            const SizedBox(height: AppSpacing.spaceMd),

            ProductCard(
              product: const ProductModel(
                id: '1',
                name: 'Sergel 20 mg',
                strength: '20 mg',
                form: 'Capsule',
                packSize: '10 capsule in a strip',
                genericName: 'Esomeprazole Magnesium Trihydrate',
                manufacturer: 'Healthcare Pharmaceutical company',
                price: 7.00,
                mrp: 10.00,
                isOtc: true,
                description: 'Sergel 20 mg Capsule',
              ),
              onTap: () {},
              onAddToCart: () {},
            ),
            const SizedBox(height: AppSpacing.spaceMd),

            AddressCard(
              address: const AddressModel(
                id: '1',
                fullName: 'Fazle Rabbi',
                contactNumber: '01616815056',
                division: 'Dhaka',
                district: 'Narayanganj',
                thana: 'Narayanganj Sadar',
                area: 'BB. Road',
                pickupPoint: 'BB. Road Dhaka Narayanganj Link Road',
                isActive: true,
              ),
              onSelectActive: () {},
              onEdit: () {},
              onDelete: () {},
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.spaceMd),
      child: Text(
        title,
        style: AppTypography.h3.copyWith(color: AppColors.primary),
      ),
    );
  }
}
