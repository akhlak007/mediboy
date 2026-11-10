import 'package:intl/intl.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/json_utils.dart';
import '../../cart/data/commerce_api_service.dart';
import '../../pharmacy/domain/models/pharmacy_model.dart';
import '../../product/domain/models/product_model.dart';
import '../domain/models/order_model.dart';
import '../domain/repositories/order_repository.dart';

class ApiOrderRepositoryImpl implements OrderRepository {
  final CommerceApiService _commerce;

  const ApiOrderRepositoryImpl({required CommerceApiService commerce})
    : _commerce = commerce;

  @override
  Future<List<OrderModel>> getOrders({
    OrderStatus? filterStatus,
    String? searchQuery,
  }) async {
    var orders = (await _commerce.orders()).map(_fromJson).toList();
    if (filterStatus != null) {
      orders = orders.where((order) => order.status == filterStatus).toList();
    }
    if (searchQuery?.trim().isNotEmpty ?? false) {
      final query = searchQuery!.trim().toLowerCase();
      orders = orders
          .where((order) => order.orderNumber.toLowerCase().contains(query))
          .toList();
    }
    return orders;
  }

  @override
  Future<OrderModel?> getOrderByNumber(String orderNumber) async {
    final normalized = orderNumber.replaceFirst('#', '');
    for (final order in await getOrders()) {
      if (order.orderNumber.replaceFirst('#', '') == normalized) return order;
    }
    return null;
  }

  @override
  Future<void> cancelOrder(String orderNumber) async {
    final order = await getOrderByNumber(orderNumber);
    if (order == null) throw const ApiException('Order not found.');
    if (order.status != OrderStatus.pending &&
        order.status != OrderStatus.confirmed) {
      throw const ApiException(
        'Only pending or confirmed orders can be cancelled.',
      );
    }
    await _commerce.cancelOrder(
      order.serverId ?? order.orderNumber.replaceFirst('#', ''),
    );
  }

  @override
  Future<void> updateOrderStatus(String orderNumber, OrderStatus status) {
    throw const ApiException('Customers cannot directly update order status.');
  }

  @override
  Future<void> issueRefund(String orderNumber) {
    throw const ApiException('Refunds are managed by Mediboy support.');
  }

  @override
  Future<void> completePrepaidPayment(String orderNumber) {
    throw const ApiException(
      'Online payment is unavailable in the frontend-only build.',
    );
  }

  @override
  Future<OrderModel> createOrder({
    required List<OrderItemModel> items,
    required PaymentMethod paymentMethod,
    required String deliveryAddress,
    required PharmacyModel pharmacy,
    required double deliveryFee,
  }) async {
    throw const ApiException(
      'Select an API-priced pharmacy, delivery service, wallet amount, and '
      'required prescriptions before placing the order.',
    );
  }

  OrderModel _fromJson(Map<String, dynamic> json) {
    final pharmacyJson = json['pharmacy'] is Map
        ? asJsonMap(json['pharmacy'])
        : <String, dynamic>{};
    final deliveryJson = json['delivery_to'] is Map
        ? asJsonMap(json['delivery_to'])
        : <String, dynamic>{};
    final itemRows = json['order_items'] is List
        ? asJsonList(json['order_items'])
        : const <dynamic>[];
    final items = itemRows.map((row) => _item(asJsonMap(row))).toList();
    final assignedJson = json['assigned_delivery_person'] is Map
        ? asJsonMap(json['assigned_delivery_person'])
        : json['delivery_person'] is Map
        ? asJsonMap(json['delivery_person'])
        : const <String, dynamic>{};
    final created = DateTime.tryParse(
      stringValue(json['created_at'] ?? json['orderDate']),
    );
    final paymentRaw = json['payment_method'] ??
        json['paymentMethod'] ??
        json['payment_type'] ??
        json['paymentType'] ??
        json['payment_mode'] ??
        json['paymentMode'] ??
        json['method'] ??
        (json['payment'] is Map
            ? (json['payment'] as Map)['method'] ??
                (json['payment'] as Map)['payment_method']
            : null) ??
        (json['payment_details'] is Map
            ? (json['payment_details'] as Map)['payment_method'] ??
                (json['payment_details'] as Map)['method']
            : null);
    final deliveryRaw = json['pickup_type'] ??
        json['delivery_method'] ??
        json['deliveryMethod'] ??
        deliveryJson['deliveryMethod'] ??
        deliveryJson['pickup_type'];
    final payments = _payments(json);
    return OrderModel(
      serverId: _optionalString(json['id']),
      orderNumber: stringValue(
        json['orderNo'] ?? json['order_number'] ?? json['id'],
      ),
      date: stringValue(json['date'] ?? json['orderDate']).isNotEmpty
          ? stringValue(json['date'] ?? json['orderDate'])
          : (created == null
              ? ''
              : DateFormat('yyyy-MM-dd').format(created.toLocal())),
      time: created == null
          ? stringValue(json['time'])
          : DateFormat('hh:mm a').format(created.toLocal()),
      status: _status(json['status']),
      paymentStatus: _paymentStatus(
        json['payment_status'] ?? json['paymentStatus'],
      ),
      paymentMethod: _payment(paymentRaw),
      grandTotal: doubleValue(json['grand_total'] ?? json['grandTotal']),
      pharmacy: PharmacyModel(
        id: stringValue(pharmacyJson['id'] ?? json['pharmacy_id']),
        name: stringValue(
          pharmacyJson['pharmacyName'] ?? pharmacyJson['name'],
          fallback: 'Mediboy Pharmacy',
        ),
        rating: 0,
        address: stringValue(
          pharmacyJson['placeDetails'] ?? pharmacyJson['address'],
        ),
        hours: '',
        eta: '',
        distanceKm: 0,
        imageUrl: pharmacyJson['pharmacy_cover_image_path']?.toString(),
      ),
      items: items,
      customerName: stringValue(
        deliveryJson['deliveryTo'] ?? json['customer_name'],
        fallback: 'Mediboy Customer',
      ),
      deliveryMethod: _deliveryMethod(deliveryRaw),
      deliveryContact: stringValue(
        deliveryJson['deliveryContact'] ??
            json['delivery_contact'] ??
            json['contact_number'],
      ),
      deliveryAddress: stringValue(
        deliveryJson['deliveryAddress'] ??
            deliveryJson['address'] ??
            json['delivery_address'] ??
            json['address'] ??
            _formatAddressParts(deliveryJson),
      ),
      assignedDeliveryPerson: stringValue(
        assignedJson['name'] ??
            assignedJson['full_name'] ??
            json['assigned_delivery_person_name'] ??
            (assignedJson.isEmpty ? json['assigned_delivery_person'] : null),
        fallback: 'Not assigned',
      ),
      mrpTotal: _optionalMoney(json['mrp_total'] ?? json['mrpTotal']),
      offerTotal: doubleValue(
        json['offer_total'] ?? json['offerTotal'] ?? json['discount_total'],
      ),
      deliveryFee: doubleValue(
        json['discount_delivery_fee'] ??
            json['delivery_fee'] ??
            json['deliveryFee'] ??
            json['delivery_charge'],
      ),
      requiredPrepaid: boolValue(
        json['required_prepaid'] ?? json['requires_prepaid'],
      ),
      prepaidAmount: doubleValue(
        json['pre_paid_amount'] ??
            json['prepaid_amount'] ??
            json['paid_in_advance'],
      ),
      prepaidBalance: doubleValue(
        json['prepaid_balance'] ??
            json['outstanding_prepaid_balance'] ??
            json['prepaid_due'],
      ),
      deliveryCode: stringValue(
        json['delivery_code'] ??
            json['delivery_confirmation_code'] ??
            json['confirmation_code'] ??
            deliveryJson['deliveryCode'] ??
            deliveryJson['delivery_code'],
      ),
      paymentMethodRaw: stringValue(
        paymentRaw,
        fallback: _payment(paymentRaw).label,
      ),
      deliveryMethodRaw: stringValue(
        deliveryRaw,
        fallback: 'home_delivery',
      ),
      subtotal: _optionalMoney(
        json['subtotal'] ??
            json['sub_total'] ??
            json['item_total'] ??
            json['items_total'] ??
            json['subTotal'],
      ),
      paidAmount: _calculatePaidAmount(json, payments),
      dueAmount: _optionalMoney(
        json['due'] ??
            json['due_amount'] ??
            json['amount_due'] ??
            json['prepaid_balance'] ??
            json['prepaid_due'],
      ),
      payments: payments,
    );
  }

  List<OrderPaymentModel> _payments(Map<String, dynamic> json) {
    final rawPayments = json['order_payments'] ??
        json['orderPayments'] ??
        json['payments'] ??
        json['payment_history'];
    if (rawPayments is! List) return const [];
    final list = <OrderPaymentModel>[];
    for (final p in rawPayments) {
      if (p is Map) {
        final amount = doubleValue(p['amount'] ?? p['paid_amount']);
        final methodRaw = stringValue(
          p['payment_method'] ??
              p['method'] ??
              p['channel'] ??
              p['type'] ??
              p['payment_type'],
        ).trim();
        final method = methodRaw.isEmpty ? 'wallet' : methodRaw;
        final statusRaw = stringValue(p['status']).trim();
        final status = statusRaw.isEmpty
            ? 'Paid'
            : statusRaw[0].toUpperCase() + statusRaw.substring(1).toLowerCase();
        final date = stringValue(
          p['created_at'] ??
              p['date'] ??
              p['payment_date'] ??
              p['updated_at'] ??
              json['created_at'] ??
              json['date'],
        ).trim();
        list.add(
          OrderPaymentModel(
            id: p['id']?.toString(),
            amount: amount,
            method: method,
            status: status,
            date: date,
          ),
        );
      }
    }
    return list;
  }

  double? _calculatePaidAmount(
    Map<String, dynamic> json,
    List<OrderPaymentModel> parsedPayments,
  ) {
    final orderPayments = json['order_payments'] ?? json['orderPayments'];
    if (orderPayments is List) {
      return parsedPayments
          .where((p) => p.isPaid)
          .fold<double>(0.0, (sum, p) => sum + p.amount);
    }
    return _optionalMoney(
      json['paid'] ??
          json['paid_amount'] ??
          json['amount_paid'] ??
          json['paid_total'] ??
          json['pre_paid_amount'] ??
          json['prepaid_amount'],
    );
  }

  String _formatAddressParts(Map<String, dynamic> map) {
    final parts = [
      map['division'],
      map['district'],
      map['thana'],
      map['area'],
      map['pickup_point'] ?? map['drop_point'] ?? map['placeDetails'],
    ]
        .where((p) => p != null && p.toString().trim().isNotEmpty)
        .map((p) => p.toString().trim())
        .toList();
    return parts.join(', ');
  }

  double? _optionalMoney(Object? value) {
    if (value == null) return null;
    final parsed = double.tryParse(value.toString());
    return parsed?.isFinite == true ? parsed : null;
  }

  String _deliveryMethod(Object? value) {
    final normalized = stringValue(value).toLowerCase().replaceAll(' ', '_');
    return switch (normalized) {
      'pickup' || 'self_pickup' => 'Self Pickup',
      _ => 'Home Delivery',
    };
  }

  OrderItemModel _item(Map<String, dynamic> json) {
    final productJson = json['product'] is Map
        ? asJsonMap(json['product'])
        : <String, dynamic>{};
    final rxValue =
        productJson['prescription_item'] ?? productJson['prescription'];
    final rx = rxValue == null ? null : boolValue(rxValue);
    final price = doubleValue(
      json['pharmacy_unit_price'] ?? json['unit_price'] ?? json['mrp'],
    );
    return OrderItemModel(
      product: ProductModel(
        id: stringValue(productJson['id'] ?? json['product_id']),
        name: stringValue(productJson['productName'] ?? productJson['name']),
        strength: stringValue(productJson['quantity']),
        form: stringValue(productJson['type']),
        packSize: stringValue(productJson['unit_in_pack']),
        genericName: stringValue(productJson['genericName']),
        manufacturer: '',
        price: price,
        mrp: doubleValue(productJson['retail_max_price'] ?? json['mrp']),
        isOtc: rx == false,
        requiresPrescription: rx,
        description: '',
        imageUrl: productJson['product_cover_image_path']?.toString(),
        cartIncrement: ProductModel.normalizeCartIncrement(
          intValue(
            productJson['cart_qty_inc'] ??
                productJson['cartQtyInc'] ??
                productJson['cart_quantity_increase'] ??
                productJson['cart_inc_value'],
            fallback: 1,
          ),
        ),
        cartText: stringValue(
          productJson['cart_text'] ?? productJson['cartText'],
        ),
      ),
      quantity: intValue(json['quantity'], fallback: 1),
      unitPrice: price,
    );
  }

  OrderStatus _status(Object? value) => switch (_normalizedEnum(value)) {
    'pending' => OrderStatus.pending,
    'confirmed' => OrderStatus.confirmed,
    'processing' => OrderStatus.processing,
    'packed' => OrderStatus.packed,
    'ready_for_pickup' => OrderStatus.readyForPickup,
    'shipped' => OrderStatus.shipped,
    'on_way' || 'on_the_way' || 'out_for_delivery' => OrderStatus.onTheWay,
    'delivered' => OrderStatus.delivered,
    'returned' => OrderStatus.returned,
    'refunded' => OrderStatus.refunded,
    'canceled' || 'cancelled' => OrderStatus.cancelled,
    _ => throw ApiException('Unsupported order status: ${stringValue(value)}.'),
  };

  PaymentStatus _paymentStatus(Object? value) =>
      switch (_normalizedEnum(value)) {
        'pending' => PaymentStatus.pending,
        'paid' => PaymentStatus.paid,
        'partial' || 'partial_paid' => PaymentStatus.partial,
        'failed' => PaymentStatus.failed,
        'refunded' => PaymentStatus.refunded,
        'chargeback' => PaymentStatus.chargeback,
        'cancelled' || 'canceled' => PaymentStatus.cancelled,
        _ => PaymentStatus.pending,
      };

  PaymentMethod _payment(Object? value) => switch (_normalizedEnum(value)) {
    'bkash' => PaymentMethod.bKash,
    'nagad' => PaymentMethod.nagad,
    'rocket' => PaymentMethod.rocket,
    'card' || 'card_payment' => PaymentMethod.cardPayment,
    'online' || 'online_payment' => PaymentMethod.online,
    'bank_transfer' => PaymentMethod.bankTransfer,
    'prepaid' => PaymentMethod.prepaid,
    'cod' || 'cash_on_delivery' => PaymentMethod.cashOnDelivery,
    'cash' => PaymentMethod.cash,
    _ => PaymentMethod.cashOnDelivery,
  };

  String _normalizedEnum(Object? value) => stringValue(
    value,
  ).trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');

  String? _optionalString(Object? value) {
    final result = stringValue(value).trim();
    return result.isEmpty ? null : result;
  }
}
