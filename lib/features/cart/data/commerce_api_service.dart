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

  Map<String, dynamic> toJson() => {
    'product_id': int.tryParse(productId) ?? productId,
    'quantity': quantity,
  };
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
    final response = await _client.post(
      '/user/item_available_pharmacies',
      data: {
        'pharmacy_ids': pharmacyIds
            .map((id) => int.tryParse(id) ?? id)
            .toList(),
        'pickup_type': pickupType,
        'order_product': products.map((item) => item.toJson()).toList(),
      },
    );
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
    final response = await _client.post(
      '/user/delivery_fee_zone_to_zone',
      data: {
        'pharmacy_id': int.tryParse(pharmacyId) ?? pharmacyId,
        'pick_zone_id': int.tryParse(pickZoneId) ?? pickZoneId,
        'drop_zone_id': int.tryParse(dropZoneId) ?? dropZoneId,
        'order_product': products.map((item) => item.toJson()).toList(),
      },
    );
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
    return _list(response.data, keys: const ['orders', 'data']);
  }

  Future<void> cancelOrder(String orderId) async {
    await _client.post(
      '/cancel_order',
      data: {'order_id': orderId, 'id': orderId},
    );
  }

  List<Map<String, dynamic>> _list(Object? body, {required List<String> keys}) {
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
    return asJsonList(
      raw,
      context: 'list',
    ).map((item) => asJsonMap(item, context: 'item')).toList();
  }
}
