import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/json_utils.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../../address/domain/models/address_model.dart';
import '../../../orders/domain/models/order_model.dart';
import '../../../pharmacy/domain/models/pharmacy_model.dart';
import '../../../product/data/catalog_api_service.dart';
import '../../data/commerce_api_service.dart';

enum DeliveryMethod { homeDelivery, selfPickup }

class CheckoutPharmacy {
  final String id;
  final String name;
  final String pickZoneId;
  final String address;
  final double offerTotal;

  const CheckoutPharmacy({
    required this.id,
    required this.name,
    required this.pickZoneId,
    this.address = '',
    required this.offerTotal,
  });
}

class WalletRules {
  final double minimumOrderAmount;
  final double minimumUsage;
  final double maximumUsage;

  const WalletRules({
    required this.minimumOrderAmount,
    required this.minimumUsage,
    required this.maximumUsage,
  });

  factory WalletRules.fromApi(Map<String, dynamic> response) {
    final nested = response['wallet_rule'] ?? response['data'] ?? response;
    final map = asJsonMap(nested, context: 'wallet rules');
    final minimumOrderAmount = _requiredMoney(map, const [
      'minimum_order_amount',
      'min_order_amount',
      'minimum_order',
      'order_minimum',
    ]);
    final minimumUsage = _requiredMoney(map, const [
      'minimum_wallet_usage',
      'min_wallet_usage',
      'minimum_wallet_amount',
      'min_wallet_amount',
    ]);
    final maximumUsage = _requiredMoney(map, const [
      'maximum_wallet_usage',
      'max_wallet_usage',
      'maximum_wallet_amount',
      'max_wallet_amount',
    ]);
    if (maximumUsage < minimumUsage) {
      throw const ApiException('The server returned invalid wallet limits.');
    }
    return WalletRules(
      minimumOrderAmount: minimumOrderAmount,
      minimumUsage: minimumUsage,
      maximumUsage: maximumUsage,
    );
  }

  static double _requiredMoney(Map<String, dynamic> map, List<String> keys) {
    Object? raw;
    for (final key in keys) {
      if (map.containsKey(key)) {
        raw = map[key];
        break;
      }
    }
    final value = double.tryParse(raw?.toString() ?? '');
    if (value == null || !value.isFinite || value < 0) {
      throw const ApiException('The server returned invalid wallet limits.');
    }
    return value;
  }
}

List<OrderProductInput> checkoutProductInputs(List<OrderItemModel> items) =>
    items
        .map(
          (item) => OrderProductInput(
            productId: item.product.id,
            quantity: item.quantity,
            requiresPrescription: item.product.requiresPrescription,
          ),
        )
        .toList(growable: false);

PharmacyModel servicePharmacyFromApi(Map<String, dynamic> json, String zoneId) {
  final image = catalogMediaUrl(json['pharmacy_cover_image_path']);
  return PharmacyModel(
    id: stringValue(json['id'] ?? json['pharmacy_id']),
    name: stringValue(
      json['pharmacyName'] ?? json['name'],
      fallback: 'Mediboy Pharmacy',
    ),
    rating: doubleValue(json['rating']),
    address: stringValue(json['placeDetails'] ?? json['address']),
    hours: '',
    eta: stringValue(json['eta']),
    distanceKm: doubleValue(json['distance_km']),
    imageUrl: image.isEmpty ? null : image,
    zoneId: stringValue(json['zone_id'], fallback: zoneId),
  );
}

PharmacyModel? availablePharmacyFromApi(
  Map<String, dynamic> json,
  PharmacyModel? fallback,
) {
  final nested = json['pharmacy'] is Map
      ? asJsonMap(json['pharmacy'], context: 'available pharmacy')
      : json;
  final id = stringValue(json['pharmacy_id'] ?? nested['id'] ?? fallback?.id);
  final zoneMap = json['pharmacy_zone_map'];
  final pickZoneId = stringValue(
    json['pick_zone_id'] ??
        json['zone_id'] ??
        (zoneMap is Map ? zoneMap['zone_id'] : null) ??
        fallback?.zoneId,
  );
  final offerRaw =
      json['pharmacy_offer_total'] ??
      json['pharmacy_total'] ??
      json['offer_total'] ??
      json['offered_total'] ??
      json['total_price'] ??
      json['total'];
  final offerTotal = double.tryParse(offerRaw?.toString() ?? '');
  if (id.isEmpty ||
      pickZoneId.isEmpty ||
      offerTotal == null ||
      !offerTotal.isFinite ||
      offerTotal < 0) {
    return null;
  }
  final image = catalogMediaUrl(
    nested['pharmacy_cover_image_path'] ?? fallback?.imageUrl,
  );
  return PharmacyModel(
    id: id,
    name: stringValue(
      nested['pharmacyName'] ?? nested['name'],
      fallback: fallback?.name ?? 'Mediboy Pharmacy',
    ),
    rating: doubleValue(nested['rating'], fallback: fallback?.rating ?? 0),
    address: stringValue(
      nested['placeDetails'] ?? nested['address'],
      fallback: fallback?.address ?? '',
    ),
    hours: fallback?.hours ?? '',
    eta: stringValue(json['eta'], fallback: fallback?.eta ?? ''),
    distanceKm: fallback?.distanceKm ?? 0,
    imageUrl: image.isEmpty ? fallback?.imageUrl : image,
    zoneId: pickZoneId,
    offerTotal: offerTotal,
  );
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
  final WalletRules? walletRules;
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
    this.walletRules,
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
    WalletRules? walletRules,
    bool clearWalletRules = false,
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
    walletRules: clearWalletRules ? null : (walletRules ?? this.walletRules),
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

    state = state.copyWith(
      isLoading: true,
      isQuoting: false,
      clearError: true,
      clearQuote: true,
      clearWalletRules: true,
    );
    try {
      final pharmacies = await _loadAvailablePharmacies(
        address,
        items,
        preferredPharmacy: preferredPharmacy,
        selfPickup: selfPickup,
      );
      final walletBalance = await _ref
          .read(accountApiServiceProvider)
          .walletBalance();
      final walletRules = WalletRules.fromApi(
        await _ref.read(commerceApiServiceProvider).walletRule(),
      );
      if (generation != _generation) return;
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
        walletBalance: walletBalance,
        walletRules: walletRules,
        walletAvailable: walletBalance > 0,
        isLoading: false,
        clearError: true,
      );
      await calculateQuote(address, items, priority);
    } catch (error) {
      if (generation != _generation) return;
      state = state.copyWith(
        isLoading: false,
        isQuoting: false,
        error: _message(error),
      );
    }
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
    state = state.copyWith(isQuoting: true, clearError: true, clearQuote: true);
    try {
      if (state.deliveryMethod == DeliveryMethod.selfPickup) {
        if (generation != _generation) return;
        state = state.copyWith(
          quote: DeliveryQuote(
            estimateId: 'self-pickup',
            fee: 0,
            pickZoneId: pharmacy.pickZoneId,
            pharmacyId: pharmacy.id,
            priority: priority,
            cartFingerprint: _fingerprint(items),
            dropZoneId: address.zoneId!,
          ),
          isQuoting: false,
          clearError: true,
        );
        return;
      }
      final response = await _ref
          .read(commerceApiServiceProvider)
          .deliveryFee(
            pharmacyId: pharmacy.id,
            pickZoneId: pharmacy.pickZoneId,
            dropZoneId: address.zoneId!,
            products: checkoutProductInputs(items),
          );
      if (generation != _generation) return;
      final raw = response['delivery_fee'] ?? response['data'] ?? response;
      final map = asJsonMap(raw, context: 'delivery quote');
      final estimateId = stringValue(
        map['id'] ??
            map['delivery_fee_est_map_id'] ??
            map['estimate_id'] ??
            response['id'] ??
            response['delivery_fee_est_map_id'] ??
            'estimate-${pharmacy.id}',
      );
      final feeRaw = map['fee'] ?? map['delivery_fee'] ?? map['amount'] ?? map['charge'];
      final fee = double.tryParse(feeRaw?.toString() ?? '');
      if (fee == null || !fee.isFinite || fee < 0) {
        throw const ApiException(
          'The server returned an invalid delivery quote.',
        );
      }
      state = state.copyWith(
        quote: DeliveryQuote(
          estimateId: estimateId,
          fee: fee,
          pickZoneId: stringValue(
            map['pick_zone_id'],
            fallback: pharmacy.pickZoneId,
          ),
          pharmacyId: pharmacy.id,
          priority: stringValue(map['priority'], fallback: priority),
          cartFingerprint: _fingerprint(items),
          dropZoneId: stringValue(
            map['drop_zone_id'],
            fallback: address.zoneId!,
          ),
        ),
        isQuoting: false,
        clearError: true,
      );
    } catch (error) {
      if (generation != _generation) return;
      state = state.copyWith(
        isQuoting: false,
        clearQuote: true,
        error: _message(error),
      );
    }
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
    final walletError = validateWalletAmount(walletAmount);
    if (walletError != null) {
      state = state.copyWith(error: walletError);
      return null;
    }

    state = state.copyWith(isPlacing: true, clearError: true);
    try {
      final response = await _ref
          .read(commerceApiServiceProvider)
          .placeOrder(
            PlaceOrderRequest(
              pharmacyId: pharmacy.id,
              pickupType: state.deliveryMethod == DeliveryMethod.selfPickup
                  ? 'self_pickup'
                  : 'home_delivery',
              products: checkoutProductInputs(items),
              paymentMethod: _paymentMethodValue(state.paymentMethod),
              priority: state.deliveryMethod == DeliveryMethod.homeDelivery
                  ? priority
                  : null,
              deliveryFeeEstimateMapId:
                  state.deliveryMethod == DeliveryMethod.homeDelivery
                  ? quote.estimateId
                  : null,
              deliveryTo: state.deliveryMethod == DeliveryMethod.homeDelivery
                  ? address.fullName
                  : null,
              deliveryAddress:
                  state.deliveryMethod == DeliveryMethod.homeDelivery
                  ? address.fullAddressText
                  : null,
              deliveryContact:
                  state.deliveryMethod == DeliveryMethod.homeDelivery
                  ? address.contactNumber
                  : null,
              pickZoneId: state.deliveryMethod == DeliveryMethod.homeDelivery
                  ? quote.pickZoneId
                  : null,
              dropZoneId: state.deliveryMethod == DeliveryMethod.homeDelivery
                  ? quote.dropZoneId
                  : null,
              walletAmount: walletAmount,
              prescriptions: prescriptions,
            ),
          );
      state = state.copyWith(isPlacing: false, clearError: true);
      return response;
    } catch (error) {
      state = state.copyWith(isPlacing: false, error: _message(error));
      return null;
    }
  }

  String? validateWalletAmount(double amount) {
    if (!amount.isFinite || amount < 0) return 'Enter a valid wallet amount.';
    if (amount == 0) return null;
    final rules = state.walletRules;
    final pharmacy = state.selectedPharmacy;
    final quote = state.quote;
    if (rules == null || pharmacy == null || quote == null) {
      return 'Wallet rules are not available. Retry checkout.';
    }
    final grossTotal = pharmacy.offerTotal + quote.fee;
    if (grossTotal < rules.minimumOrderAmount) {
      return 'Wallet requires an order of at least ${rules.minimumOrderAmount.toStringAsFixed(2)}.';
    }
    if (amount < rules.minimumUsage) {
      return 'Use at least ${rules.minimumUsage.toStringAsFixed(2)} from your wallet.';
    }
    final maximum = [
      rules.maximumUsage,
      state.walletBalance,
      grossTotal,
    ].reduce((a, b) => a < b ? a : b);
    if (amount > maximum) {
      return 'You can use up to ${maximum.toStringAsFixed(2)} from your wallet.';
    }
    return null;
  }

  Future<List<CheckoutPharmacy>> _loadAvailablePharmacies(
    AddressModel address,
    List<OrderItemModel> items, {
    required PharmacyModel? preferredPharmacy,
    required bool selfPickup,
  }) async {
    final zoneId = address.zoneId ?? '';
    debugPrint('[Checkout Flow] Active Zone ID: $zoneId');
    final serviceRows = await _ref
        .read(catalogApiServiceProvider)
        .servicePharmacies(zoneId);
    final servicePharmacies = serviceRows
        .map((row) => servicePharmacyFromApi(row, zoneId))
        .where((pharmacy) => pharmacy.id.isNotEmpty)
        .toList(growable: false);
    debugPrint(
      '[Checkout Flow] Service Pharmacies found: ${servicePharmacies.length}, IDs: ${servicePharmacies.map((p) => p.id).toList()}',
    );
    if (servicePharmacies.isEmpty) {
      throw const ApiException('No pharmacy serves this delivery address.');
    }
    final validPharmacyIds = servicePharmacies
        .map((p) => p.id.trim())
        .where((id) => id.isNotEmpty)
        .toList();
    if (validPharmacyIds.isEmpty) {
      throw const ApiException('No valid pharmacies found for this delivery address.');
    }
    final availableRows = await _ref
        .read(commerceApiServiceProvider)
        .availablePharmacies(
          pharmacyIds: validPharmacyIds.map((id) => id.toString()).toList(),
          pickupType: selfPickup ? 'pickup' : 'home_delivery',
          products: checkoutProductInputs(items),
        );
    final byId = <String, PharmacyModel>{
      for (final pharmacy in servicePharmacies) pharmacy.id: pharmacy,
    };
    if (preferredPharmacy != null && byId.containsKey(preferredPharmacy.id)) {
      byId[preferredPharmacy.id] = preferredPharmacy;
    }
    final available = availableRows
        .map((row) {
          final id = stringValue(
            row['pharmacy_id'] ??
                (row['pharmacy'] is Map
                    ? (row['pharmacy'] as Map)['id']
                    : row['id']),
          );
          return availablePharmacyFromApi(row, byId[id]);
        })
        .whereType<PharmacyModel>()
        .map(
          (pharmacy) => CheckoutPharmacy(
            id: pharmacy.id,
            name: pharmacy.name,
            pickZoneId: pharmacy.zoneId!,
            address: pharmacy.address,
            offerTotal: pharmacy.offerTotal!,
          ),
        )
        .toList(growable: false);
    if (available.isEmpty) {
      throw const ApiException(
        'No pharmacy has every cart item right now. Items in your cart are currently out of stock in nearby pharmacies.',
      );
    }
    return available;
  }

  String _paymentMethodValue(PaymentMethod method) => switch (method) {
    PaymentMethod.cash || PaymentMethod.cashOnDelivery => 'cash',
    _ => 'online',
  };

  String _message(Object error) =>
      error is ApiException ? error.message : error.toString();

  String _fingerprint(List<OrderItemModel> items) => items
      .map(
        (item) =>
            '${item.product.id}:${item.quantity}:${item.product.requiresPrescription}',
      )
      .join('|');
}
