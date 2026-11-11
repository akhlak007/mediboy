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
  final double maxUsagePercentage;

  const WalletRules({
    required this.minimumOrderAmount,
    required this.minimumUsage,
    required this.maximumUsage,
    this.maxUsagePercentage = 100.0,
  });

  factory WalletRules.fromApi(Map<String, dynamic> response) {
    Object? nested = response['wallet_rule'] ?? response['data'] ?? response;
    if (nested is List && nested.isNotEmpty) {
      nested = nested.first;
    }
    final map = asJsonMap(nested, context: 'wallet rules');
    final minimumOrderAmount = _readMoney(map, const [
      'min_order_amount',
      'minimum_order_amount',
      'min_order',
      'minimum_order',
      'order_minimum',
      'min_order_total',
      'minimum_order_total',
    ], fallback: 0.0);
    final minimumUsage = _readMoney(map, const [
      'min_wallet_use_amount',
      'min_wallet_usage',
      'minimum_wallet_usage',
      'minimum_wallet_amount',
      'min_wallet_amount',
      'min_amount',
      'minimum_amount',
      'min_usage',
      'minimum_usage',
      'min_use_amount',
      'min_use',
      'min',
    ], fallback: 1.0);
    var maximumUsage = _readMoney(map, const [
      'max_wallet_use_amount',
      'max_wallet_usage',
      'maximum_wallet_usage',
      'maximum_wallet_amount',
      'max_wallet_amount',
      'max_amount',
      'maximum_amount',
      'max_usage',
      'maximum_usage',
      'max_use_amount',
      'max_use',
      'max',
    ], fallback: 1000.0);
    final percentage = _readMoney(map, const [
      'max_wallet_use_percentage',
      'max_wallet_percentage',
      'wallet_percentage',
      'max_percentage',
      'percentage',
    ], fallback: 100.0);
    if (maximumUsage < minimumUsage) {
      maximumUsage = minimumUsage;
    }
    return WalletRules(
      minimumOrderAmount: minimumOrderAmount,
      minimumUsage: minimumUsage,
      maximumUsage: maximumUsage,
      maxUsagePercentage: percentage,
    );
  }

  static double _readMoney(
    Map<String, dynamic> map,
    List<String> keys, {
    required double fallback,
  }) {
    Object? raw;
    for (final key in keys) {
      if (map.containsKey(key)) {
        raw = map[key];
        break;
      }
    }
    if (raw == null) return fallback;
    final value = double.tryParse(raw.toString().trim());
    if (value == null || !value.isFinite || value < 0) {
      return fallback;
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

class DeliveryServiceFee {
  final String id;
  final String serviceType;
  final double deliveryCharge;
  final String estDeliveryTime;

  const DeliveryServiceFee({
    required this.id,
    required this.serviceType,
    required this.deliveryCharge,
    required this.estDeliveryTime,
  });

  factory DeliveryServiceFee.fromJson(Map<String, dynamic> json) {
    final charge = double.tryParse(
          (json['delivery_charge'] ??
                  json['delivery_fee'] ??
                  json['charge'] ??
                  json['amount'] ??
                  json['fee'])
              ?.toString() ??
              '',
        ) ??
        0.0;
    return DeliveryServiceFee(
      id: stringValue(json['id'] ?? json['delivery_fee_map_id'] ?? '1'),
      serviceType: stringValue(json['service_type'], fallback: 'standard').toLowerCase(),
      deliveryCharge: charge,
      estDeliveryTime: stringValue(
        json['est_delivery_time'] ?? json['delivery_time'] ?? json['time'],
        fallback: '2-3hr',
      ),
    );
  }
}

List<DeliveryServiceFee> parseDeliveryServiceFees(Map<String, dynamic> response) {
  final raw = response['delivery_fee'] ?? response['data'] ?? response;
  final map = raw is Map<String, dynamic>
      ? raw
      : (raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{});
  final feesList = map['service_type_fees'];
  if (feesList is List && feesList.isNotEmpty) {
    return feesList
        .whereType<Map>()
        .map((e) => DeliveryServiceFee.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
  final feeRaw = map['fee'] ?? map['delivery_fee'] ?? map['amount'] ?? map['charge'];
  final fee = double.tryParse(feeRaw?.toString() ?? '');
  if (fee != null && fee >= 0) {
    return [
      DeliveryServiceFee(
        id: stringValue(map['id'] ?? map['delivery_fee_est_map_id'] ?? '1'),
        serviceType: 'standard',
        deliveryCharge: fee,
        estDeliveryTime: stringValue(map['est_delivery_time'], fallback: '2-3hr'),
      ),
    ];
  }
  return const [];
}

PharmacyModel? availablePharmacyFromApi(
  Map<String, dynamic> json,
  PharmacyModel? fallback, {
  String? defaultZoneId,
}) {
  final nested = json['pharmacy'] is Map
      ? asJsonMap(json['pharmacy'], context: 'available pharmacy')
      : json;
  final id = stringValue(json['pharmacy_id'] ?? nested['id'] ?? fallback?.id);
  final zoneMap = json['pharmacy_zone_map'];
  final pickZoneId = stringValue(
    json['pick_zone_id'] ??
        json['zone_id'] ??
        (zoneMap is Map ? zoneMap['zone_id'] : null) ??
        fallback?.zoneId ??
        defaultZoneId,
    fallback: defaultZoneId ?? '1',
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
  final open = stringValue(
    nested['openTime'] ?? nested['open_time'] ?? fallback?.hours,
  );
  final close = stringValue(
    nested['closeTime'] ?? nested['close_time'],
  );
  final hours = (open.isNotEmpty && close.isNotEmpty)
      ? '$open - $close'
      : (open.isNotEmpty ? open : (fallback?.hours ?? ''));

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
    hours: hours,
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
  bool _hasUserSelectedPaymentMethod = false;

  CheckoutNotifier(this._ref) : super(const CheckoutState());

  Future<void> initialize(
    AddressModel address,
    List<OrderItemModel> items, {
    String? preferredPharmacyId,
    PharmacyModel? preferredPharmacy,
    bool selfPickup = false,
    String priority = 'standard',
    double? fallbackDeliveryFee,
  }) async {
    final generation = ++_generation;
    final effectiveZoneId = (address.zoneId?.isNotEmpty ?? false)
        ? address.zoneId!
        : (preferredPharmacy?.zoneId?.isNotEmpty ?? false)
            ? preferredPharmacy!.zoneId!
            : '1';
    final effectiveAddress = (address.zoneId?.isNotEmpty ?? false)
        ? address
        : address.copyWith(zoneId: effectiveZoneId);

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
      List<CheckoutPharmacy> pharmacies;
      try {
        pharmacies = await _loadAvailablePharmacies(
          effectiveAddress,
          items,
          preferredPharmacy: preferredPharmacy,
          selfPickup: selfPickup,
        );
      } catch (loadError) {
        if (preferredPharmacy != null) {
          pharmacies = [
            CheckoutPharmacy(
              id: preferredPharmacy.id,
              name: preferredPharmacy.name,
              pickZoneId: (preferredPharmacy.zoneId?.isNotEmpty ?? false)
                  ? preferredPharmacy.zoneId!
                  : effectiveZoneId,
              address: preferredPharmacy.address,
              offerTotal: preferredPharmacy.offerTotal ??
                  items.fold<double>(
                    0.0,
                    (sum, i) => sum + (i.product.price * i.quantity),
                  ),
            ),
          ];
        } else {
          rethrow;
        }
      }
      double walletBalance = 0.0;
      try {
        walletBalance = await _ref
            .read(accountApiServiceProvider)
            .walletBalance();
      } catch (e) {
        debugPrint('[Checkout Flow] walletBalance failed: $e');
      }
      WalletRules? walletRules;
      try {
        final rulesJson = await _ref.read(commerceApiServiceProvider).walletRule();
        walletRules = WalletRules.fromApi(rulesJson);
      } catch (e) {
        debugPrint('[Checkout Flow] walletRules failed: $e');
      }
      if (generation != _generation) return;
      final selectedPharmacy = pharmacies.firstWhere(
        (pharmacy) => pharmacy.id == preferredPharmacyId,
        orElse: () => pharmacies.first,
      );
      final deliveryMethod = selfPickup
          ? DeliveryMethod.selfPickup
          : DeliveryMethod.homeDelivery;
      final resolvedPaymentMethod = selfPickup
          ? PaymentMethod.online
          : (_hasUserSelectedPaymentMethod
              ? state.paymentMethod
              : PaymentMethod.cashOnDelivery);
      state = state.copyWith(
        pharmacies: pharmacies,
        selectedPharmacy: selectedPharmacy,
        deliveryMethod: deliveryMethod,
        paymentMethod: resolvedPaymentMethod,
        walletBalance: walletBalance,
        walletRules: walletRules,
        walletAvailable: walletBalance > 0,
        isLoading: false,
        clearError: true,
      );
      await calculateQuote(
        effectiveAddress,
        items,
        priority,
        fallbackFee: fallbackDeliveryFee,
      );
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
        method == DeliveryMethod.selfPickup && _isCashMethod(state.paymentMethod)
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
        _isCashMethod(method)) {
      state = state.copyWith(error: 'Self Pickup requires Online Payment.');
      return;
    }
    _hasUserSelectedPaymentMethod = true;
    state = state.copyWith(paymentMethod: method, clearError: true);
  }

  Future<void> calculateQuote(
    AddressModel address,
    List<OrderItemModel> items,
    String priority, {
    double? fallbackFee,
  }) async {
    final pharmacy = state.selectedPharmacy;
    final dropZoneId = (address.zoneId != null && address.zoneId!.isNotEmpty)
        ? address.zoneId!
        : '1';
    if (pharmacy == null) return;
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
            dropZoneId: dropZoneId,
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
            pickZoneId: pharmacy.pickZoneId.isNotEmpty ? pharmacy.pickZoneId : dropZoneId,
            dropZoneId: dropZoneId,
            products: checkoutProductInputs(items),
          );
      if (generation != _generation) return;
      final fees = parseDeliveryServiceFees(response);
      final raw = response['delivery_fee'] ?? response['data'] ?? response;
      final map = asJsonMap(raw, context: 'delivery quote');

      DeliveryServiceFee? matched;
      for (final f in fees) {
        if (f.serviceType == priority.toLowerCase()) {
          matched = f;
          break;
        }
      }
      matched ??= fees.isNotEmpty ? fees.first : null;

      final estimateId = matched?.id ??
          stringValue(
            map['id'] ??
                map['delivery_fee_est_map_id'] ??
                map['estimate_id'] ??
                response['id'] ??
                response['delivery_fee_est_map_id'] ??
                'estimate-${pharmacy.id}',
          );
      final fee = matched?.deliveryCharge ??
          double.tryParse(
            (map['fee'] ?? map['delivery_fee'] ?? map['amount'] ?? map['charge'])
                ?.toString() ?? '',
          ) ??
          fallbackFee;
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
          priority: stringValue(matched?.serviceType ?? map['priority'], fallback: priority),
          cartFingerprint: _fingerprint(items),
          dropZoneId: stringValue(
            map['drop_zone_id'],
            fallback: dropZoneId,
          ),
        ),
        isQuoting: false,
        clearError: true,
      );
    } catch (error) {
      if (generation != _generation) return;
      if (fallbackFee != null && fallbackFee >= 0) {
        state = state.copyWith(
          quote: DeliveryQuote(
            estimateId: 'estimate-${pharmacy.id}',
            fee: fallbackFee,
            pickZoneId: pharmacy.pickZoneId,
            pharmacyId: pharmacy.id,
            priority: priority,
            cartFingerprint: _fingerprint(items),
            dropZoneId: dropZoneId,
          ),
          isQuoting: false,
          clearError: true,
        );
        return;
      }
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
        _isCashMethod(state.paymentMethod)) {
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
    final zoneId = (address.zoneId?.isNotEmpty ?? false)
        ? address.zoneId!
        : (preferredPharmacy?.zoneId?.isNotEmpty ?? false)
            ? preferredPharmacy!.zoneId!
            : '1';
    debugPrint('[Checkout Flow] Active Zone ID: $zoneId');
    var serviceRows = await _ref
        .read(catalogApiServiceProvider)
        .servicePharmacies(zoneId);
    var servicePharmacies = serviceRows
        .map((row) => servicePharmacyFromApi(row, zoneId))
        .where((pharmacy) => pharmacy.id.isNotEmpty)
        .toList(growable: false);
    if (servicePharmacies.isEmpty && zoneId != '1') {
      try {
        serviceRows = await _ref
            .read(catalogApiServiceProvider)
            .servicePharmacies('1');
        servicePharmacies = serviceRows
            .map((row) => servicePharmacyFromApi(row, '1'))
            .where((pharmacy) => pharmacy.id.isNotEmpty)
            .toList(growable: false);
      } catch (_) {}
    }
    if (servicePharmacies.isEmpty && preferredPharmacy != null) {
      servicePharmacies = [preferredPharmacy];
    }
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
    if (preferredPharmacy != null &&
        preferredPharmacy.id.trim().isNotEmpty &&
        !validPharmacyIds.contains(preferredPharmacy.id.trim())) {
      validPharmacyIds.add(preferredPharmacy.id.trim());
    }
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
    if (preferredPharmacy != null) {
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
          return availablePharmacyFromApi(row, byId[id], defaultZoneId: zoneId);
        })
        .whereType<PharmacyModel>()
        .map(
          (pharmacy) => CheckoutPharmacy(
            id: pharmacy.id,
            name: pharmacy.name,
            pickZoneId: (pharmacy.zoneId?.isNotEmpty ?? false)
                ? pharmacy.zoneId!
                : zoneId,
            address: pharmacy.address,
            offerTotal: pharmacy.offerTotal ??
                items.fold<double>(
                  0.0,
                  (sum, i) => sum + (i.product.price * i.quantity),
                ),
          ),
        )
        .toList(growable: false);
    final result = List<CheckoutPharmacy>.from(available);
    if (preferredPharmacy != null &&
        !result.any((p) => p.id == preferredPharmacy.id)) {
      result.add(
        CheckoutPharmacy(
          id: preferredPharmacy.id,
          name: preferredPharmacy.name,
          pickZoneId: (preferredPharmacy.zoneId?.isNotEmpty ?? false)
              ? preferredPharmacy.zoneId!
              : zoneId,
          address: preferredPharmacy.address,
          offerTotal: preferredPharmacy.offerTotal ??
              items.fold<double>(
                0.0,
                (sum, i) => sum + (i.product.price * i.quantity),
              ),
        ),
      );
    }
    if (result.isEmpty) {
      throw const ApiException(
        'No pharmacy has every cart item in stock. Items in your cart are currently out of stock in nearby pharmacies.',
      );
    }
    return result;
  }

  bool _isCashMethod(PaymentMethod method) =>
      method == PaymentMethod.cash || method == PaymentMethod.cashOnDelivery;

  String _paymentMethodValue(PaymentMethod method) =>
      _isCashMethod(method) ? 'cod' : 'online';

  String _message(Object error) =>
      error is ApiException ? error.message : error.toString();

  String _fingerprint(List<OrderItemModel> items) => items
      .map(
        (item) =>
            '${item.product.id}:${item.quantity}:${item.product.requiresPrescription}',
      )
      .join('|');
}
