import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/json_utils.dart';

class OrderProductInput {
  final String productId;
  final int quantity;
  final bool? requiresPrescription;

  const OrderProductInput({
    required this.productId,
    required this.quantity,
    required this.requiresPrescription,
  });

  Map<String, dynamic> toJson() {
    final parsed = int.tryParse(productId.trim());
    return {
      'product_id': parsed ?? (productId.trim().isNotEmpty ? productId.trim() : 0),
      'quantity': quantity,
    };
  }
}

class PlaceOrderRequest {
  final String pharmacyId;
  final String pickupType;
  final List<OrderProductInput> products;
  final String paymentMethod;
  final String? priority;
  final String? deliveryFeeEstimateMapId;
  final String? deliveryTo;
  final String? deliveryAddress;
  final String? deliveryContact;
  final String? pickZoneId;
  final String? dropZoneId;
  final double walletAmount;
  final String? coupon;
  final List<String> prescriptions;

  const PlaceOrderRequest({
    required this.pharmacyId,
    required this.pickupType,
    required this.products,
    required this.paymentMethod,
    this.priority,
    this.deliveryFeeEstimateMapId,
    this.deliveryTo,
    this.deliveryAddress,
    this.deliveryContact,
    this.pickZoneId,
    this.dropZoneId,
    this.walletAmount = 0,
    this.coupon,
    this.prescriptions = const [],
  });

  Map<String, dynamic> toJson() {
    if (pharmacyId.isEmpty || products.isEmpty || paymentMethod.isEmpty) {
      throw const ApiException(
        'Pharmacy, products, and payment method are required.',
      );
    }
    if (pickupType == 'home_delivery') {
      final requiredValues = [
        priority,
        deliveryFeeEstimateMapId,
        deliveryTo,
        deliveryAddress,
        deliveryContact,
        pickZoneId,
        dropZoneId,
      ];
      if (requiredValues.any(
        (value) => value == null || value.trim().isEmpty,
      )) {
        throw const ApiException('Complete all home delivery information.');
      }
    }
    if (products.any((product) => product.requiresPrescription == null)) {
      throw const ApiException(
        'Prescription requirements could not be verified for every product.',
      );
    }
    if (products.any((product) => product.requiresPrescription == true) &&
        prescriptions.isEmpty) {
      throw const ApiException(
        'A prescription is required for one or more order products.',
      );
    }

    return {
      'pharmacy_id': int.tryParse(pharmacyId) ?? pharmacyId,
      'pickup_type': pickupType,
      'order_product': products.map((item) => item.toJson()).toList(),
      'payment_method': paymentMethod,
      if (priority != null) 'priority': priority,
      if (deliveryFeeEstimateMapId != null)
        'delivery_fee_est_map_id':
            int.tryParse(deliveryFeeEstimateMapId!) ?? deliveryFeeEstimateMapId,
      if (deliveryTo != null) 'deliveryTo': deliveryTo,
      if (deliveryAddress != null) 'deliveryAddress': deliveryAddress,
      if (deliveryContact != null) 'deliveryContact': deliveryContact,
      if (pickZoneId != null)
        'pick_zone_id': int.tryParse(pickZoneId!) ?? pickZoneId,
      if (dropZoneId != null)
        'drop_zone_id': int.tryParse(dropZoneId!) ?? dropZoneId,
      'wallet_amount': walletAmount,
      'coupon': coupon,
      'prescriptions': prescriptions,
    };
  }
}

class CommerceApiService {
  final ApiClient _client;

  const CommerceApiService(this._client);

  Future<Map<String, dynamic>> addToCart({
    required String productId,
    required int quantity,
  }) async {
    final response = await _client.post(
      '/cart',
      data: {
        'product_id': int.tryParse(productId) ?? productId,
        'quantity': quantity,
      },
    );
    return asJsonMap(response.data, context: 'add to cart');
  }

  Future<List<Map<String, dynamic>>> cartItems() async {
    final response = await _client.get('/carts');
    if (response.data is Map &&
        (response.data as Map).containsKey('product_id')) {
      return [asJsonMap(response.data, context: 'cart item')];
    }
    return _list(response.data, keys: const ['carts', 'cart', 'items', 'data']);
  }

  Future<Map<String, dynamic>> updateCartItem({
    required String cartItemId,
    required int quantity,
  }) async {
    final response = await _client.post(
      '/update_cart',
      data: {
        'cart_item_id': cartItemId,
        'id': cartItemId,
        'quantity': quantity,
      },
    );
    return asJsonMap(response.data, context: 'update cart');
  }

  Future<void> removeCartItem(String cartItemId) async {
    await _client.post(
      '/remove_cart',
      data: {'cart_item_id': cartItemId, 'id': cartItemId},
    );
  }

  Future<List<Map<String, dynamic>>> availablePharmacies({
    required List<String> pharmacyIds,
    required String pickupType,
    required List<OrderProductInput> products,
  }) async {
    final validPharmacyIds = pharmacyIds
        .map((id) => int.tryParse(id.trim()) ?? (id.trim().isNotEmpty ? id.trim() : null))
        .whereType<Object>()
        .toList();

    if (validPharmacyIds.isEmpty) {
      debugPrint('[API #36] No pharmacy IDs provided. Returning empty.');
      return const [];
    }

    final normalizedPickupType =
        (pickupType == 'pickup' || pickupType == 'self_pickup')
            ? 'pickup'
            : 'home_delivery';

    final orderProductPayload = products
        .map((item) => item.toJson())
        .where((item) {
          final pid = item['product_id'];
          final qty = item['quantity'];
          final validPid = (pid is int && pid > 0) || (pid is String && pid.isNotEmpty);
          return validPid && qty is int && qty > 0;
        })
        .toList();

    final payload = {
      'pharmacy_ids': validPharmacyIds,
      'pickup_type': normalizedPickupType,
      'order_product': orderProductPayload,
    };

    debugPrint('[API #36 Request] POST /user/item_available_pharmacies: $payload');

    final response = await _client.post(
      '/user/item_available_pharmacies',
      data: payload,
    );

    debugPrint('[API #36 Response] Raw response: ${response.data}');

    final body = response.data;
    if (body is Map) {
      final success = body['success'];
      final status = body['status'];
      if (success == false || status == false) {
        final message = body['message'] ?? body['error'] ?? 'No available pharmacies found.';
        throw ApiException(message.toString());
      }
    }

    return _list(
      response.data,
      keys: const ['pharmacies', 'available_pharmacies', 'data'],
    );
  }

  Future<Map<String, dynamic>> deliveryFee({
    required String pharmacyId,
    required String pickZoneId,
    required String dropZoneId,
    required List<OrderProductInput> products,
  }) async {
    final payload = {
      'pharmacy_id': int.tryParse(pharmacyId) ?? pharmacyId,
      'pick_zone_id': int.tryParse(pickZoneId) ?? pickZoneId,
      'drop_zone_id': int.tryParse(dropZoneId) ?? dropZoneId,
      'order_product': products.map((item) => item.toJson()).toList(),
    };
    debugPrint('[API #37 Request] POST /user/delivery_fee_zone_to_zone: $payload');
    final response = await _client.post(
      '/user/delivery_fee_zone_to_zone',
      data: payload,
    );
    debugPrint('[API #37 Response] Raw response: ${response.data}');
    return asJsonMap(response.data, context: 'delivery fee');
  }

  Future<Map<String, dynamic>> walletRule() async {
    final response = await _client.get('/user/wallet_rule');
    return asJsonMap(response.data, context: 'wallet rule');
  }

  Future<Map<String, dynamic>> placeOrder(PlaceOrderRequest request) async {
    final response = await _client.post('/place_order', data: request.toJson());
    return asJsonMap(response.data, context: 'place order');
  }

  Future<List<Map<String, dynamic>>> orders() async {
    final response = await _client.get('/my_orders');
    final firstPageItems = _list(response.data, keys: const ['orders', 'data']);

    int lastPage = 1;
    final body = response.data;
    if (body is Map) {
      final ordersObj = body['orders'] ?? body['data'] ?? body;
      if (ordersObj is Map) {
        lastPage = int.tryParse(ordersObj['last_page']?.toString() ?? '') ?? 1;
        if (lastPage == 1 &&
            ordersObj['total'] != null &&
            ordersObj['per_page'] != null) {
          final total = int.tryParse(ordersObj['total'].toString()) ?? 0;
          final perPage = int.tryParse(ordersObj['per_page'].toString()) ?? 10;
          if (perPage > 0 && total > perPage) {
            lastPage = (total / perPage).ceil();
          }
        }
      }
    }

    if (lastPage <= 1) {
      return firstPageItems;
    }

    final maxPagesToFetch = lastPage.clamp(1, 20);
    final allItems = List<Map<String, dynamic>>.from(firstPageItems);
    try {
      final futures = <Future<dynamic>>[];
      for (int p = 2; p <= maxPagesToFetch; p++) {
        futures.add(
          _client.get('/my_orders', queryParameters: {'page': p}),
        );
      }
      final results = await Future.wait(futures);
      for (final res in results) {
        if (res != null && res.data != null) {
          allItems.addAll(_list(res.data, keys: const ['orders', 'data']));
        }
      }
    } catch (_) {
      // If fetching subsequent pages fails, return whatever was collected
    }
    return allItems;
  }

  Future<void> cancelOrder(String orderId) async {
    await _client.post(
      '/cancel_order',
      data: {'order_id': orderId, 'id': orderId},
    );
  }

  List<Map<String, dynamic>> _list(Object? body, {required List<String> keys}) {
    if (body == null) return const [];
    Object? raw = body;
    if (body is Map) {
      for (final key in keys) {
        if (body[key] != null) {
          raw = body[key];
          break;
        }
      }
    }
    if (raw is Map) {
      final rawMap = raw;
      for (final key in keys) {
        if (rawMap[key] != null) {
          raw = rawMap[key];
          break;
        }
      }
    }
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => asJsonMap(item, context: 'item'))
        .toList();
  }
}
