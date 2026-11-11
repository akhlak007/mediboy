import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';

import '../../../app/router/route_names.dart';
import '../../../core/network/json_utils.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../address/domain/models/address_model.dart';
import '../../address/presentation/providers/address_provider.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../orders/domain/models/order_model.dart';
import '../../orders/presentation/my_orders_page.dart';
import '../../prescriptions/presentation/providers/prescription_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/checkout_provider.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  String _priority = 'standard';
  bool _useWallet = false;
  final _walletController = TextEditingController();
  String? _initializedCheckoutKey;
  String? _initializedAddressId;

  @override
  void initState() {
    super.initState();
    // Do NOT auto-select any prescription by default when the user enters the checkout screen.
    // The prescription selection state must initialize as empty/unselected (prescriptions: []).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(prescriptionProvider.notifier).clearSelection();
    });
  }

  @override
  void dispose() {
    _walletController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final cart = ref.watch(cartProvider);
    final addressAsync = ref.watch(activeAddressProvider);
    final checkout = ref.watch(checkoutProvider);
    final prescriptions = ref.watch(prescriptionProvider);
    final cartDraft = ref.watch(cartCheckoutDraftProvider);
    final address = addressAsync.valueOrNull;
    final hasRx = cart.items.any(
      (item) => item.product.requiresPrescription == true,
    );

    final cartSignature = cart.items
        .map(
          (item) =>
              '${item.product.id}:${item.quantity}:${item.product.requiresPrescription}',
        )
        .join('|');
    final checkoutKey =
        '${address?.id ?? ''}|$cartSignature|${cartDraft?.pharmacyId ?? ''}|${cartDraft?.selfPickup ?? false}|${cartDraft?.priority ?? 'standard'}';
    if (auth.status == AuthStatus.authenticated &&
        address != null &&
        cartDraft != null &&
        _initializedCheckoutKey != checkoutKey) {
      _initializedCheckoutKey = checkoutKey;
      final mustRevalidatePharmacy =
          _initializedAddressId != null && _initializedAddressId != address.id;
      _initializedAddressId = address.id;
      _priority = cartDraft.priority;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final selfPickup = cartDraft.selfPickup;
        ref
            .read(checkoutProvider.notifier)
            .initialize(
              address,
              cart.items,
              preferredPharmacyId: cartDraft.pharmacyId,
              preferredPharmacy: mustRevalidatePharmacy
                  ? null
                  : cartDraft.pharmacy,
              selfPickup: selfPickup,
              priority: _priority,
              fallbackDeliveryFee: cartDraft.deliveryFee,
            );
        if (hasRx) {
          ref.read(prescriptionProvider.notifier).load();
        }
      });
    }

    final deliveryFee = checkout.quote?.fee ?? 0;
    final pharmacyTotal = checkout.selectedPharmacy?.offerTotal ?? 0;
    final grossTotal = pharmacyTotal + deliveryFee;
    final walletRules = checkout.walletRules;
    final minWalletAllowed = walletRules?.minimumUsage ?? 0.0;
    final maxWalletAllowed = walletRules != null
        ? [
            walletRules.maximumUsage,
            checkout.walletBalance,
            grossTotal,
          ].reduce((a, b) => a < b ? a : b)
        : checkout.walletBalance;

    final parsedWalletAmount = _useWallet
        ? double.tryParse(_walletController.text.trim())
        : null;
    final walletAmount = parsedWalletAmount ?? 0.0;
    final walletError = _useWallet
        ? (_walletController.text.trim().isEmpty
              ? 'Enter an amount between ${CurrencyFormatter.format(minWalletAllowed)} and ${CurrencyFormatter.format(maxWalletAllowed)}.'
              : ref
                    .read(checkoutProvider.notifier)
                    .validateWalletAmount(walletAmount))
        : null;

    final effectiveWalletDiscount =
        (_useWallet && walletError == null && walletAmount > 0)
        ? walletAmount
        : 0.0;

    final dueAmount = (grossTotal - effectiveWalletDiscount)
        .clamp(0, double.infinity)
        .toDouble();
    final savings = (cart.mrpTotal - pharmacyTotal)
        .clamp(0, double.infinity)
        .toDouble();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Confirm Order')),
      body: RefreshIndicator(
        onRefresh: () async {
          if (address != null && cartDraft != null) {
            await ref
                .read(checkoutProvider.notifier)
                .initialize(
                  address,
                  cart.items,
                  preferredPharmacyId: cartDraft.pharmacyId,
                  preferredPharmacy: cartDraft.pharmacy,
                  selfPickup: cartDraft.selfPickup,
                  priority: _priority,
                  fallbackDeliveryFee: cartDraft.deliveryFee,
                );
          }
        },
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.spaceMd),
          children: [
            if (auth.status != AuthStatus.authenticated)
              _MessageCard(
                icon: Icons.lock_outline,
                message: 'Please log in to complete your order.',
                actionLabel: 'Log In',
                onAction: () => context.pushNamed(RouteNames.login),
              )
            else if (cart.items.isEmpty)
              _MessageCard(
                icon: Icons.shopping_cart_outlined,
                message: 'Your cart is empty.',
                actionLabel: 'Browse Products',
                onAction: () => context.goNamed(RouteNames.home),
              )
            else if (address == null)
              const _MessageCard(
                icon: Icons.location_off_outlined,
                message: 'Select a delivery address before checkout.',
              )
            else if (cartDraft == null)
              _MessageCard(
                icon: Icons.local_pharmacy_outlined,
                message: 'Select a pharmacy from your cart before checkout.',
                actionLabel: 'Back to Cart',
                onAction: () => context.goNamed(RouteNames.cart),
              )
            else ...[
              _SectionCard(
                title: 'Cart Items',
                icon: Icons.assignment_outlined,
                child: Column(
                  children: [
                    ...cart.items.map(
                      (item) {
                        final name = item.product.name.trim();
                        final strength = item.product.strength.trim();
                        final title = strength.isNotEmpty &&
                                !name.toLowerCase().contains(strength.toLowerCase())
                            ? '$name $strength'
                            : name;
                        final unitMrp = item.product.mrp;
                        final mrpFormatted = unitMrp == unitMrp.roundToDouble()
                            ? unitMrp.toStringAsFixed(0)
                            : unitMrp.toStringAsFixed(2);
                        final form = item.product.form.trim();
                        final isRx = item.product.requiresPrescription == true;
                        final totalFormatted = CurrencyFormatter.format(
                          item.product.mrp * item.quantity,
                        );

                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.spaceMd,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppImage(
                                imageUrl: item.product.imageUrl,
                                width: 48,
                                height: 48,
                                borderRadius: AppRadius.borderSm,
                              ),
                              const SizedBox(width: AppSpacing.spaceMd),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            title,
                                            style: AppTypography.bodyMedium.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.spaceSm),
                                        Flexible(
                                          flex: 2,
                                          child: Text(
                                            'MRP ৳ $mrpFormatted',
                                            textAlign: TextAlign.end,
                                            style: AppTypography.bodySmall.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: Text.rich(
                                            TextSpan(
                                              children: [
                                                if (form.isNotEmpty)
                                                  TextSpan(
                                                    text: form,
                                                    style: AppTypography.caption.copyWith(
                                                      color: AppColors.textSecondary,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                if (isRx) ...[
                                                  if (form.isNotEmpty)
                                                    const TextSpan(text: '  '),
                                                  TextSpan(
                                                    text: 'Rx',
                                                    style: AppTypography.caption.copyWith(
                                                      color: AppColors.statusCancelledForeground,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.spaceSm),
                                        Flexible(
                                          flex: 2,
                                          child: Text(
                                            'Total : $totalFormatted',
                                            textAlign: TextAlign.end,
                                            style: AppTypography.bodySmall.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Qty : ${item.quantity}',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const Divider(),
                    _SummaryRow(
                      label: 'Items Total (MRP)',
                      value: CurrencyFormatter.format(cart.mrpTotal),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.spaceMd),
              _SectionCard(
                title: 'Delivery Address',
                icon: Icons.location_on_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      address.fullName,
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.spaceXs),
                    Text(
                      address.fullAddressText,
                      style: AppTypography.bodySmall,
                    ),
                    Text(address.contactNumber, style: AppTypography.caption),
                    if (address.zoneId == null || address.zoneId!.isEmpty)
                      Text(
                        'This address has no delivery zone.',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.statusCancelledForeground,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.spaceMd),
              if (hasRx)
                _SectionCard(
                  title: 'Prescription Required',
                  icon: Icons.description_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        prescriptions.selectedValues.isEmpty
                            ? 'Select or upload a prescription before placing this RX order.'
                            : '${prescriptions.selectionCount} prescription(s) selected.',
                        style: AppTypography.bodySmall.copyWith(
                          color: prescriptions.selectedValues.isEmpty
                              ? AppColors.statusCancelledForeground
                              : AppColors.statusDeliveredForeground,
                        ),
                      ),
                      if (prescriptions.error != null) ...[
                        const SizedBox(height: AppSpacing.spaceSm),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                prescriptions.error!,
                                key: const Key('prescription-upload-error'),
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.statusCancelledForeground,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.spaceSm),
                            OutlinedButton.icon(
                              key: const Key('prescription-retry-button'),
                              onPressed: prescriptions.isBusy
                                  ? null
                                  : _pickAndUploadPrescription,
                              icon: const Icon(Icons.refresh_rounded, size: 14),
                              label: const Text('Retry'),
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.spaceSm,
                                  vertical: 4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (prescriptions.selectedValues.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.spaceMd),
                        _SelectedPrescriptionFiles(
                          values: prescriptions.selectedValues,
                          onRemove: (value) => ref
                              .read(prescriptionProvider.notifier)
                              .deselect(value),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.spaceMd),
                      AppButton(
                        label: 'Upload & Select',
                        variant: AppButtonVariant.secondary,
                        icon: Icons.upload_outlined,
                        isLoading: prescriptions.isBusy,
                        onPressed: prescriptions.isBusy
                            ? null
                            : _pickAndUploadPrescription,
                      ),
                      const SizedBox(height: AppSpacing.spaceSm),
                      AppButton(
                        label: 'Select Existing',
                        icon: Icons.checklist_rounded,
                        onPressed: prescriptions.isLoading
                            ? null
                            : _showExistingPrescriptionSelector,
                      ),
                    ],
                  ),
                ),
              if (hasRx) const SizedBox(height: AppSpacing.spaceMd),
              _SectionCard(
                title: 'Selected Pharmacy',
                icon: Icons.storefront_outlined,
                child: checkout.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : checkout.selectedPharmacy == null ||
                          checkout.selectedPharmacy!.id != cartDraft.pharmacyId
                    ? Text(
                        'The selected pharmacy is unavailable. Return to the cart and choose another pharmacy.',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.statusCancelledForeground,
                        ),
                      )
                    : _SelectedPharmacyDetails(
                        name: checkout.selectedPharmacy!.name,
                        address: checkout.selectedPharmacy!.address,
                        pharmacyTotal: checkout.selectedPharmacy!.offerTotal,
                      ),
              ),
              const SizedBox(height: AppSpacing.spaceMd),
              _SectionCard(
                title: 'Wallet',
                icon: Icons.account_balance_wallet_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Use wallet balance',
                        style: AppTypography.bodyMedium,
                      ),
                      subtitle: Text(
                        'Available: ${CurrencyFormatter.format(checkout.walletBalance)}${walletRules != null ? ' (Min: ${CurrencyFormatter.format(minWalletAllowed)} · Max: ${CurrencyFormatter.format(maxWalletAllowed)})' : ''}',
                        style: AppTypography.caption,
                      ),
                      value: _useWallet,
                      onChanged:
                          checkout.walletRules == null ||
                              checkout.walletBalance <= 0 ||
                              checkout.walletBalance < minWalletAllowed ||
                              grossTotal <
                                  (walletRules?.minimumOrderAmount ?? 0)
                          ? null
                          : (value) => setState(() {
                              _useWallet = value;
                              if (value) {
                                final initialAmount =
                                    maxWalletAllowed >= minWalletAllowed
                                    ? maxWalletAllowed
                                    : minWalletAllowed;
                                _walletController.text = initialAmount
                                    .toStringAsFixed(2);
                              } else {
                                _walletController.clear();
                              }
                            }),
                    ),
                    if (walletRules != null) ...[
                      const SizedBox(height: AppSpacing.spaceXs),
                      Text(
                        'Wallet available for orders of at least ${CurrencyFormatter.format(walletRules.minimumOrderAmount)}.',
                        style: AppTypography.caption,
                      ),
                    ],
                    if (_useWallet) ...[
                      const SizedBox(height: AppSpacing.spaceSm),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _walletController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: 'Wallet amount',
                                prefixText: '৳ ',
                                helperText:
                                    'Range: ${CurrencyFormatter.format(minWalletAllowed)} – ${CurrencyFormatter.format(maxWalletAllowed)}',
                                helperMaxLines: 1,
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.spaceSm),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _walletController.text = maxWalletAllowed
                                      .toStringAsFixed(2);
                                });
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.spaceSm,
                                  vertical: AppSpacing.spaceSm,
                                ),
                              ),
                              child: const Text('Max'),
                            ),
                          ),
                        ],
                      ),
                      if (walletError != null) ...[
                        const SizedBox(height: AppSpacing.spaceXs),
                        Text(
                          walletError,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.statusCancelledForeground,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.spaceMd),
              _SectionCard(
                title: 'Payment Method',
                icon: Icons.payments_outlined,
                child: SegmentedButton<PaymentMethod>(
                  segments: [
                    if (checkout.deliveryMethod == DeliveryMethod.homeDelivery)
                      const ButtonSegment(
                        value: PaymentMethod.cashOnDelivery,
                        label: Text('COD'),
                        icon: Icon(Icons.payments_outlined),
                      ),
                    const ButtonSegment(
                      value: PaymentMethod.online,
                      label: Text('Online'),
                      icon: Icon(Icons.credit_card_outlined),
                    ),
                  ],
                  selected: {
                    checkout.deliveryMethod == DeliveryMethod.selfPickup ||
                            (checkout.paymentMethod !=
                                    PaymentMethod.cashOnDelivery &&
                                checkout.paymentMethod != PaymentMethod.cash)
                        ? PaymentMethod.online
                        : PaymentMethod.cashOnDelivery,
                  },
                  onSelectionChanged: (values) => ref
                      .read(checkoutProvider.notifier)
                      .setPaymentMethod(values.first),
                ),
              ),
              const SizedBox(height: AppSpacing.spaceMd),
              _SectionCard(
                title: 'Order Summary',
                icon: Icons.receipt_long_outlined,
                child: Column(
                  children: [
                    _SummaryRow(
                      label: 'Items Total (MRP)',
                      value: CurrencyFormatter.format(cart.mrpTotal),
                    ),
                    const SizedBox(height: AppSpacing.spaceSm),
                    _SummaryRow(
                      label: 'Pharmacy Offer Total',
                      value: CurrencyFormatter.format(pharmacyTotal),
                    ),
                    if (savings > 0) ...[
                      const SizedBox(height: AppSpacing.spaceSm),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.spaceSm,
                            vertical: AppSpacing.spaceXs,
                          ),
                          decoration: const BoxDecoration(
                            color: AppColors.statusDeliveredBg,
                            borderRadius: AppRadius.borderSm,
                          ),
                          child: Text(
                            'Save ${CurrencyFormatter.format(savings)}',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.statusDeliveredForeground,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.spaceSm),
                    _SummaryRow(
                      label: checkout.isQuoting
                          ? 'Calculating delivery…'
                          : 'Delivery Fee',
                      value: CurrencyFormatter.format(deliveryFee),
                    ),
                    if (effectiveWalletDiscount > 0) ...[
                      const SizedBox(height: AppSpacing.spaceSm),
                      _SummaryRow(
                        label: 'Wallet Discount',
                        value:
                            '- ${CurrencyFormatter.format(effectiveWalletDiscount)}',
                      ),
                    ],
                    const Divider(height: AppSpacing.spaceXl),
                    _SummaryRow(
                      label: 'Gross Total',
                      value: CurrencyFormatter.format(grossTotal),
                      emphasized: true,
                    ),
                    const SizedBox(height: AppSpacing.spaceSm),
                    _SummaryRow(
                      label: 'Due Amount',
                      value: CurrencyFormatter.format(dueAmount),
                      emphasized: true,
                    ),
                    if (checkout.error != null) ...[
                      const SizedBox(height: AppSpacing.spaceMd),
                      Text(
                        checkout.error!,
                        textAlign: TextAlign.center,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.statusCancelledForeground,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.spaceSm),
                      OutlinedButton.icon(
                        onPressed: () => _retryCheckout(address),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.spaceLg),
                    AppButton(
                      label: 'Place Order',
                      isLoading: checkout.isPlacing,
                      onPressed:
                          checkout.isLoading ||
                              checkout.isQuoting ||
                              checkout.error != null ||
                              walletError != null ||
                              checkout.selectedPharmacy?.id !=
                                  cartDraft.pharmacyId
                          ? null
                          : () => _placeOrder(address, hasRx),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _retryCheckout(AddressModel address) async {
    final cart = ref.read(cartProvider);
    final draft = ref.read(cartCheckoutDraftProvider);
    if (draft == null) return;
    await ref
        .read(checkoutProvider.notifier)
        .initialize(
          address,
          cart.items,
          preferredPharmacyId: draft.pharmacyId,
          preferredPharmacy: draft.pharmacy,
          selfPickup: draft.selfPickup,
          priority: _priority,
          fallbackDeliveryFee: draft.deliveryFee,
        );
  }

  Future<void> _placeOrder(AddressModel address, bool hasRx) async {
    final cart = ref.read(cartProvider);
    final draft = ref.read(cartCheckoutDraftProvider);
    final selectedPharmacy = ref.read(checkoutProvider).selectedPharmacy;
    final prescriptions = ref.read(prescriptionProvider);
    if (draft == null || selectedPharmacy?.id != draft.pharmacyId) {
      _showError('Return to your cart and select an available pharmacy.');
      return;
    }
    if (cart.items.any((item) => item.product.requiresPrescription == null)) {
      _showError(
        'Product prescription requirements could not be verified. Refresh the cart.',
      );
      return;
    }
    if (hasRx && prescriptions.selectedValues.isEmpty) {
      _showError('Select a prescription for the RX medicine in your cart.');
      return;
    }
    final walletAmount = _useWallet
        ? double.tryParse(_walletController.text) ?? -1
        : 0.0;
    final response = await ref
        .read(checkoutProvider.notifier)
        .placeOrder(
          address: address,
          items: cart.items,
          priority: _priority,
          walletAmount: walletAmount,
          prescriptions: prescriptions.selectedValues,
        );
    if (response == null || !mounted) return;
    await ref.read(cartProvider.notifier).refresh();
    final cartWarning = ref.read(cartProvider).errorMessage == null
        ? null
        : 'Order succeeded, but the cart could not be refreshed. Retry from Cart.';
    ref.read(cartCheckoutDraftProvider.notifier).state = null;
    if (!mounted) return;
    ref.invalidate(allOrdersProvider);
    ref.invalidate(ordersListProvider);
    final raw = response['data'] is Map
        ? asJsonMap(response['data'])
        : response;
    final orderNumber = stringValue(
      raw['order_number'] ?? raw['orderNumber'] ?? raw['order_no'] ?? raw['id'],
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(cartWarning ?? 'Order placed successfully.'),
        backgroundColor: AppColors.statusDeliveredForeground,
      ),
    );
    if (orderNumber.isEmpty) {
      context.goNamed(RouteNames.orders);
    } else {
      context.goNamed(
        RouteNames.orderDetail,
        pathParameters: {'orderNumber': orderNumber},
      );
    }
  }

  Future<bool> _pickAndUploadPrescription() async {
    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.image,
        withData: true,
      );
    } catch (e) {
      debugPrint('[Checkout] Image file picker exception: $e, trying custom');
      try {
        result = await FilePicker.platform.pickFiles(
          allowMultiple: true,
          type: FileType.custom,
          allowedExtensions: const ['jpg', 'jpeg', 'png'],
          withData: true,
        );
      } catch (e2) {
        debugPrint('[Checkout] Custom file picker exception: $e2, trying any');
        try {
          result = await FilePicker.platform.pickFiles(
            allowMultiple: true,
            type: FileType.any,
            withData: true,
          );
        } catch (e3) {
          debugPrint('[Checkout] Any file picker exception: $e3');
          result = null;
        }
      }
    }
    if (result == null || result.files.isEmpty || !mounted) return false;

    const allowedExtensions = {'jpg', 'jpeg', 'png'};
    const maxBytes = 10 * 1024 * 1024;
    final tempDir = await getTemporaryDirectory();
    final paths = <String>[];

    for (final file in result.files) {
      var ext = (file.extension ?? '').toLowerCase();
      if (ext.isEmpty && file.name.contains('.')) {
        ext = file.name.split('.').last.toLowerCase();
      }
      if (ext.isEmpty && file.path != null && file.path!.contains('.')) {
        ext = file.path!.split('.').last.toLowerCase();
      }
      if (!allowedExtensions.contains(ext)) {
        final bytes = file.bytes ??
            (file.path != null && File(file.path!).existsSync()
                ? File(file.path!).readAsBytesSync()
                : null);
        if (bytes != null && bytes.length >= 4) {
          if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
            ext = 'jpg';
          } else if (bytes[0] == 0x89 &&
              bytes[1] == 0x50 &&
              bytes[2] == 0x4E &&
              bytes[3] == 0x47) {
            ext = 'png';
          }
        }
      }

      if (!allowedExtensions.contains(ext)) {
        _showError('Prescription files must be JPG, JPEG, or PNG.');
        return false;
      }
      if (file.size > maxBytes) {
        _showError('${file.name} is larger than 10 MB.');
        return false;
      }
      if (file.path != null &&
          file.path!.isNotEmpty &&
          await File(file.path!).exists()) {
        final pathLower = file.path!.toLowerCase();
        if (pathLower.endsWith('.jpg') ||
            pathLower.endsWith('.jpeg') ||
            pathLower.endsWith('.png')) {
          paths.add(file.path!);
        } else {
          final sanitized = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
          final tempFile = File(
            '${tempDir.path}/rx_${DateTime.now().microsecondsSinceEpoch}_$sanitized.$ext',
          );
          await File(file.path!).copy(tempFile.path);
          paths.add(tempFile.path);
        }
      } else if (file.bytes != null) {
        final sanitized = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
        final dotExt = sanitized.toLowerCase().endsWith('.$ext') ? '' : '.$ext';
        final tempFile = File(
          '${tempDir.path}/rx_${DateTime.now().microsecondsSinceEpoch}_$sanitized$dotExt',
        );
        await tempFile.writeAsBytes(file.bytes!);
        paths.add(tempFile.path);
      }
    }

    if (paths.isEmpty) {
      _showError('One or more selected files could not be read.');
      return false;
    }

    final uploaded = await ref
        .read(prescriptionProvider.notifier)
        .upload(paths, select: true, isCheckout: true);
    if (!mounted) return false;
    if (uploaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Prescription uploaded and selected.')),
      );
      return true;
    } else {
      _showError(
        ref.read(prescriptionProvider).error ??
            'Unable to upload the prescription.',
      );
      return false;
    }
  }

  Future<void> _showExistingPrescriptionSelector() async {
    // Refresh latest saved prescriptions from server
    ref.read(prescriptionProvider.notifier).load();
    await AppModalSheet.show<void>(
      context: context,
      title: 'Select Prescription',
      child: _ExistingPrescriptionSelector(
        onUpload: () async {
          final success = await _pickAndUploadPrescription();
          if (success && mounted && Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        },
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ExistingPrescriptionSelector extends ConsumerWidget {
  final Future<void> Function() onUpload;

  const _ExistingPrescriptionSelector({required this.onUpload});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(prescriptionProvider);
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.items.isEmpty) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.isBusy ? null : onUpload,
                  icon: const Icon(Icons.upload_file_rounded),
                  label: Text(
                    state.isBusy ? 'Uploading...' : 'Upload New Prescription',
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.spaceSm),
              IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: state.isLoading
                    ? null
                    : () => ref.read(prescriptionProvider.notifier).load(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.spaceLg),
          const Icon(
            Icons.description_outlined,
            size: 48,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: AppSpacing.spaceSm),
          if (state.error != null) ...[
            Text(
              state.error!,
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                color: AppColors.statusCancelledForeground,
              ),
            ),
            const SizedBox(height: AppSpacing.spaceSm),
            OutlinedButton.icon(
              onPressed: () => ref.read(prescriptionProvider.notifier).load(),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry'),
            ),
          ] else ...[
            Text(
              'No uploaded prescriptions are available.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall,
            ),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: state.isBusy ? null : onUpload,
                icon: state.isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file_rounded),
                label: Text(
                  state.isBusy ? 'Uploading...' : 'Upload New Prescription',
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.spaceSm),
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: state.isLoading
                  ? null
                  : () => ref.read(prescriptionProvider.notifier).load(),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.spaceMd),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: state.items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: AppSpacing.spaceMd,
            mainAxisSpacing: AppSpacing.spaceMd,
            childAspectRatio: 0.68,
          ),
          itemBuilder: (context, index) {
            final item = state.items[index];
            final selected =
                state.selectedIds.contains(item.id) ||
                state.selectedUploadValues.contains(item.selectionValue);
            final source =
                item.displayImageUrl ?? item.fileUrl ?? item.fileName;
            final isPdf = source
                .toLowerCase()
                .split('?')
                .first
                .endsWith('.pdf');
            return Material(
              color: AppColors.surface,
              borderRadius: AppRadius.borderMd,
              child: InkWell(
                borderRadius: AppRadius.borderMd,
                onTap: state.isBusy
                    ? null
                    : () => ref
                          .read(prescriptionProvider.notifier)
                          .toggle(item.id),
                child: Container(
                  key: Key('existing-prescription-card-${item.id}'),
                  padding: const EdgeInsets.all(AppSpacing.spaceSm),
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.borderMd,
                    border: Border.all(
                      color: selected ? AppColors.primary : AppColors.border,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: isPdf
                            ? const Center(
                                child: Icon(
                                  Icons.picture_as_pdf_rounded,
                                  size: 56,
                                  color: AppColors.statusCancelledForeground,
                                ),
                              )
                            : AppImage(
                                key: Key(
                                  'existing-prescription-image-${item.id}',
                                ),
                                imageUrl: item.displayImageUrl,
                                width: double.infinity,
                                height: double.infinity,
                                fit: BoxFit.contain,
                                fallbackIcon: Icons.description_outlined,
                                useDefaultFallbackAsset: false,
                                borderRadius: AppRadius.borderSm,
                              ),
                      ),
                      const SizedBox(height: AppSpacing.spaceXs),
                      Text(
                        item.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption,
                      ),
                      const SizedBox(height: AppSpacing.spaceSm),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: state.isBusy
                              ? null
                              : () => ref
                                    .read(prescriptionProvider.notifier)
                                    .toggle(item.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selected
                                ? AppColors.primary
                                : AppColors.surface,
                            foregroundColor: selected
                                ? AppColors.surface
                                : AppColors.primary,
                            elevation: selected ? 1 : 0,
                            side: BorderSide(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.spaceSm,
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  selected
                                      ? Icons.check_circle_rounded
                                      : Icons.add_circle_outline_rounded,
                                  size: 18,
                                ),
                                const SizedBox(width: AppSpacing.spaceXs),
                                Text(selected ? 'Selected' : 'Select'),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.spaceMd),
        AppButton(
          label: state.selectedValues.isEmpty
              ? 'Close'
              : 'Done (${state.selectionCount} Selected)',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _SelectedPharmacyDetails extends StatelessWidget {
  final String name;
  final String address;
  final double pharmacyTotal;

  const _SelectedPharmacyDetails({
    required this.name,
    required this.address,
    required this.pharmacyTotal,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.spaceMd),
      decoration: const BoxDecoration(
        color: AppColors.statusDeliveredBg,
        borderRadius: AppRadius.borderMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.spaceXs),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: AppColors.statusDeliveredForeground,
              ),
              const SizedBox(width: AppSpacing.spaceXs),
              Expanded(
                child: Text(
                  address,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.spaceSm),
          Text(
            'Pharmacy total: ${CurrencyFormatter.format(pharmacyTotal)}',
            style: AppTypography.bodySmall.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedPrescriptionFiles extends StatelessWidget {
  final List<String> values;
  final ValueChanged<String>? onRemove;

  const _SelectedPrescriptionFiles({required this.values, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: values
          .map(
            (value) => Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.spaceSm),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.spaceSm,
                vertical: AppSpacing.spaceXs,
              ),
              decoration: const BoxDecoration(
                color: AppColors.statusDeliveredBg,
                borderRadius: AppRadius.borderSm,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    color: AppColors.statusDeliveredForeground,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.spaceSm),
                  Expanded(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.spaceSm),
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.statusDeliveredForeground,
                    size: 20,
                  ),
                  if (onRemove != null) ...[
                    const SizedBox(width: AppSpacing.spaceXs),
                    IconButton(
                      key: Key('remove-prescription-$value'),
                      tooltip: 'Remove',
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.statusCancelledForeground,
                        size: 20,
                      ),
                      onPressed: () => onRemove!(value),
                    ),
                  ],
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.spaceLg),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.borderLg,
        boxShadow: AppElevation.elevationLow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: AppSpacing.spaceSm),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.h4,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.spaceMd),
          child,
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasized;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = emphasized ? AppTypography.h4 : AppTypography.bodyMedium;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Text(label, style: style)),
        Text(
          value,
          style: style.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

class _MessageCard extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _MessageCard({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.spaceXxl),
      child: Column(
        children: [
          Icon(icon, size: 56, color: AppColors.primary),
          const SizedBox(height: AppSpacing.spaceMd),
          Text(message, style: AppTypography.h4, textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.spaceLg),
            AppButton(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    );
  }
}
