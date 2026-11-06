import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../../address/domain/models/address_model.dart';
import '../../../orders/domain/models/order_model.dart';
import '../../../pharmacy/domain/models/pharmacy_model.dart';

enum DeliveryMethod { homeDelivery, selfPickup }

class CheckoutPharmacy {
  final String id;
  final String name;
  final String pickZoneId;
  final String address;

  const CheckoutPharmacy({
    required this.id,
    required this.name,
    required this.pickZoneId,
    this.address = '',
  });
}

class DeliveryQuote {
  final String estimateId;
  final double fee;
  final String pickZoneId;
  final String pharmacyId;
  final String priority;
  final String cartFingerprint;
  final String dropZoneId;

  const DeliveryQuote({
    required this.estimateId,
    required this.fee,
    required this.pickZoneId,
    required this.pharmacyId,
    required this.priority,
    required this.cartFingerprint,
    required this.dropZoneId,
  });
}

class CheckoutState {
  final List<CheckoutPharmacy> pharmacies;
  final CheckoutPharmacy? selectedPharmacy;
  final DeliveryQuote? quote;
  final DeliveryMethod deliveryMethod;
  final PaymentMethod paymentMethod;
  final double walletBalance;
  final Map<String, dynamic> walletRule;
  final bool walletAvailable;
  final bool isLoading;
  final bool isQuoting;
  final bool isPlacing;
  final String? error;

  const CheckoutState({
    this.pharmacies = const [],
    this.selectedPharmacy,
    this.quote,
    this.deliveryMethod = DeliveryMethod.homeDelivery,
    this.paymentMethod = PaymentMethod.cashOnDelivery,
    this.walletBalance = 0,
    this.walletRule = const {},
    this.walletAvailable = false,
    this.isLoading = false,
    this.isQuoting = false,
    this.isPlacing = false,
    this.error,
  });

  CheckoutState copyWith({
    List<CheckoutPharmacy>? pharmacies,
    CheckoutPharmacy? selectedPharmacy,
    bool clearSelectedPharmacy = false,
    DeliveryQuote? quote,
    bool clearQuote = false,
    DeliveryMethod? deliveryMethod,
    PaymentMethod? paymentMethod,
    double? walletBalance,
    Map<String, dynamic>? walletRule,
    bool? walletAvailable,
    bool? isLoading,
    bool? isQuoting,
    bool? isPlacing,
    String? error,
    bool clearError = false,
  }) => CheckoutState(
    pharmacies: pharmacies ?? this.pharmacies,
    selectedPharmacy: clearSelectedPharmacy
        ? null
        : (selectedPharmacy ?? this.selectedPharmacy),
    quote: clearQuote ? null : (quote ?? this.quote),
    deliveryMethod: deliveryMethod ?? this.deliveryMethod,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    walletBalance: walletBalance ?? this.walletBalance,
    walletRule: walletRule ?? this.walletRule,
    walletAvailable: walletAvailable ?? this.walletAvailable,
    isLoading: isLoading ?? this.isLoading,
    isQuoting: isQuoting ?? this.isQuoting,
    isPlacing: isPlacing ?? this.isPlacing,
    error: clearError ? null : (error ?? this.error),
  );
}

final checkoutProvider =
    StateNotifierProvider.autoDispose<CheckoutNotifier, CheckoutState>(
      (ref) => CheckoutNotifier(ref),
    );

class CheckoutNotifier extends StateNotifier<CheckoutState> {
  final Ref _ref;
  int _generation = 0;

  CheckoutNotifier(this._ref) : super(const CheckoutState());

  Future<void> initialize(
    AddressModel address,
    List<OrderItemModel> items, {
    String? preferredPharmacyId,
    PharmacyModel? preferredPharmacy,
    bool selfPickup = false,
    String priority = 'standard',
  }) async {
    final generation = ++_generation;
    if (address.zoneId == null || address.zoneId!.isEmpty) {
      state = const CheckoutState(
        error: 'Select an address with a valid delivery zone.',
      );
      return;
    }
    if (items.isEmpty) {
      state = const CheckoutState(error: 'Your cart is empty.');
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true, clearQuote: true);
    final localPharmacies = preferredPharmacy == null
        ? await _ref.read(pharmacyRepositoryProvider).getNearestPharmacies()
        : [preferredPharmacy];
    if (generation != _generation) return;
    if (localPharmacies.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        error: 'No pharmacy can fulfill this cart right now.',
      );
      return;
    }

    final pharmacies = localPharmacies
        .map(
          (pharmacy) => CheckoutPharmacy(
            id: pharmacy.id,
            name: pharmacy.name,
            pickZoneId: pharmacy.zoneId ?? 'mock-pick-zone-${pharmacy.id}',
            address: pharmacy.address,
          ),
        )
        .toList();
    final selectedPharmacy = pharmacies.firstWhere(
      (pharmacy) => pharmacy.id == preferredPharmacyId,
      orElse: () => pharmacies.first,
    );
    final deliveryMethod = selfPickup
        ? DeliveryMethod.selfPickup
        : DeliveryMethod.homeDelivery;
    state = state.copyWith(
      pharmacies: pharmacies,
      selectedPharmacy: selectedPharmacy,
      deliveryMethod: deliveryMethod,
      paymentMethod: selfPickup
          ? PaymentMethod.online
          : PaymentMethod.cashOnDelivery,
      isLoading: false,
      clearError: true,
    );
    await calculateQuote(address, items, priority);
  }

  Future<void> selectPharmacy(
    CheckoutPharmacy pharmacy,
    AddressModel address,
    List<OrderItemModel> items,
    String priority,
  ) async {
    state = state.copyWith(
      selectedPharmacy: pharmacy,
      clearQuote: true,
      clearError: true,
    );
    await calculateQuote(address, items, priority);
  }

  Future<void> setDeliveryMethod(
    DeliveryMethod method,
    AddressModel address,
    List<OrderItemModel> items,
    String priority,
  ) async {
    final correctedPayment =
        method == DeliveryMethod.selfPickup &&
            state.paymentMethod == PaymentMethod.cashOnDelivery
        ? PaymentMethod.online
        : state.paymentMethod;
    state = state.copyWith(
      deliveryMethod: method,
      paymentMethod: correctedPayment,
      clearQuote: true,
      clearError: true,
    );
    await calculateQuote(address, items, priority);
  }

  void setPaymentMethod(PaymentMethod method) {
    if (state.deliveryMethod == DeliveryMethod.selfPickup &&
        method == PaymentMethod.cashOnDelivery) {
      state = state.copyWith(error: 'Self Pickup requires Online Payment.');
      return;
    }
    state = state.copyWith(paymentMethod: method, clearError: true);
  }

  Future<void> calculateQuote(
    AddressModel address,
    List<OrderItemModel> items,
    String priority,
  ) async {
    final pharmacy = state.selectedPharmacy;
    if (pharmacy == null || address.zoneId == null) return;
    final generation = ++_generation;
    state = state.copyWith(isQuoting: true, clearError: true);
    await Future<void>.delayed(Duration.zero);
    if (generation != _generation) return;
    final fee = state.deliveryMethod == DeliveryMethod.selfPickup
        ? 0.0
        : priority == 'express'
        ? 60.0
        : 30.0;
    state = state.copyWith(
      quote: DeliveryQuote(
        estimateId: 'local-${pharmacy.id}-${address.zoneId}',
        fee: fee,
        pickZoneId: pharmacy.pickZoneId,
        pharmacyId: pharmacy.id,
        priority: priority,
        cartFingerprint: _fingerprint(items),
        dropZoneId: address.zoneId!,
      ),
      isQuoting: false,
      clearError: true,
    );
  }

  Future<Map<String, dynamic>?> placeOrder({
    required AddressModel address,
    required List<OrderItemModel> items,
    required String priority,
    required double walletAmount,
    required List<String> prescriptions,
  }) async {
    final pharmacy = state.selectedPharmacy;
    final quote = state.quote;
    if (pharmacy == null || quote == null || state.isQuoting) {
      state = state.copyWith(
        error: 'Select a pharmacy and calculate delivery first.',
      );
      return null;
    }
    if (quote.cartFingerprint != _fingerprint(items) ||
        quote.dropZoneId != address.zoneId) {
      state = state.copyWith(
        error: 'Cart or delivery address changed. Recalculate delivery.',
      );
      return null;
    }
    if (state.deliveryMethod == DeliveryMethod.selfPickup &&
        state.paymentMethod == PaymentMethod.cashOnDelivery) {
      state = state.copyWith(error: 'Self Pickup requires Online Payment.');
      return null;
    }
    if (items.any((item) => item.product.requiresPrescription == true) &&
        prescriptions.isEmpty) {
      state = state.copyWith(
        error: 'Select a prescription for the RX medicine in your cart.',
      );
      return null;
    }
    if (walletAmount != 0) {
      state = state.copyWith(
        error: 'Wallet payment is unavailable in local demo mode.',
      );
      return null;
    }

    state = state.copyWith(isPlacing: true, clearError: true);
    final order = await _ref
        .read(orderRepositoryProvider)
        .createOrder(
          items: items,
          paymentMethod: state.paymentMethod,
          deliveryAddress: state.deliveryMethod == DeliveryMethod.selfPickup
              ? 'Self Pickup — ${pharmacy.name}'
              : address.fullAddressText,
          pharmacy: PharmacyModel(
            id: pharmacy.id,
            name: pharmacy.name,
            rating: 0,
            address: pharmacy.address,
            hours: '',
            eta: '',
            distanceKm: 0,
            zoneId: pharmacy.pickZoneId,
          ),
          deliveryFee: quote.fee,
        );
    state = state.copyWith(isPlacing: false, clearError: true);
    return {
      'order_number': order.orderNumber,
      'id': order.serverId ?? order.orderNumber,
    };
  }

  String _fingerprint(List<OrderItemModel> items) => items
      .map(
        (item) =>
            '${item.product.id}:${item.quantity}:${item.product.requiresPrescription}',
      )
      .join('|');
}
