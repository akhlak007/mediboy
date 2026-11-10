import '../../../pharmacy/domain/models/pharmacy_model.dart';
import '../../../product/domain/models/product_model.dart';

enum OrderStatus {
  pending('Pending'),
  confirmed('Confirmed'),
  processing('Processing'),
  packed('Packed'),
  readyForPickup('Ready for Pickup'),
  shipped('Shipped'),
  outForDelivery('Out for Delivery'),
  delivered('Delivered'),
  cancelled('Cancelled'),
  returned('Returned'),
  refunded('Refunded'),
  // Retained for compatibility with previously stored local orders.
  onTheWay('On Way');

  final String label;
  const OrderStatus(this.label);
}

enum PaymentStatus {
  pending('Pending'),
  partial('Partial Paid'),
  paid('Paid'),
  failed('Failed'),
  refunded('Refunded'),
  chargeback('Chargeback'),
  // Retained for compatibility with cancelled local orders.
  cancelled('Cancelled');

  final String label;
  const PaymentStatus(this.label);
}

enum PaymentMethod {
  cashOnDelivery('COD'),
  cash('COD'),
  online('Online'),
  bKash('bKash'),
  nagad('Nagad'),
  rocket('Rocket'),
  bankTransfer('Bank Transfer'),
  cardPayment('Card Payment'),
  // Retained for compatibility with the existing checkout flow.
  prepaid('Prepaid');

  final String label;
  const PaymentMethod(this.label);
}

class OrderItemModel {
  final String? cartItemId;
  final ProductModel product;
  final int quantity;
  final double unitPrice;

  const OrderItemModel({
    this.cartItemId,
    required this.product,
    required this.quantity,
    required this.unitPrice,
  });

  double get totalPrice => quantity * unitPrice;
}

class OrderPaymentModel {
  final String? id;
  final double amount;
  final String method;
  final String status;
  final String date;

  const OrderPaymentModel({
    this.id,
    required this.amount,
    required this.method,
    required this.status,
    required this.date,
  });

  bool get isPaid {
    final normalized = status.trim().toLowerCase();
    return normalized == 'paid' ||
        normalized == 'success' ||
        normalized == 'complete' ||
        normalized == 'completed';
  }

  OrderPaymentModel copyWith({
    String? id,
    double? amount,
    String? method,
    String? status,
    String? date,
  }) => OrderPaymentModel(
    id: id ?? this.id,
    amount: amount ?? this.amount,
    method: method ?? this.method,
    status: status ?? this.status,
    date: date ?? this.date,
  );
}

class OrderModel {
  final String? serverId;
  final String orderNumber;
  final String date;
  final String time;
  final OrderStatus status;
  final PaymentStatus paymentStatus;
  final PaymentMethod paymentMethod;
  final double grandTotal;
  final PharmacyModel pharmacy;
  final List<OrderItemModel> items;
  final String customerName;
  final String deliveryMethod;
  final String deliveryContact;
  final String deliveryAddress;
  final String assignedDeliveryPerson;
  final double? mrpTotal;
  final double offerTotal;
  final double deliveryFee;
  final bool requiredPrepaid;
  final double prepaidAmount;
  final double prepaidBalance;
  final String deliveryCode;
  final String paymentMethodRaw;
  final String deliveryMethodRaw;
  final double? subtotal;
  final double? paidAmount;
  final double? dueAmount;
  final List<OrderPaymentModel> payments;

  const OrderModel({
    this.serverId,
    required this.orderNumber,
    required this.date,
    required this.time,
    required this.status,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.grandTotal,
    required this.pharmacy,
    required this.items,
    this.customerName = 'Mediboy Customer',
    this.deliveryMethod = 'Home Delivery',
    this.deliveryContact = '',
    this.deliveryAddress = 'Chasara, Narayanganj',
    this.assignedDeliveryPerson = 'Not assigned',
    this.mrpTotal,
    this.offerTotal = 0,
    this.deliveryFee = 0,
    this.requiredPrepaid = false,
    this.prepaidAmount = 0,
    this.prepaidBalance = 0,
    this.deliveryCode = '',
    this.paymentMethodRaw = '',
    this.deliveryMethodRaw = '',
    this.subtotal,
    this.paidAmount,
    this.dueAmount,
    this.payments = const [],
  });

  int get itemCount => items.length;

  double get resolvedMrpTotal =>
      mrpTotal ??
      items.fold(0, (sum, item) => sum + (item.product.mrp * item.quantity));

  double get resolvedSubtotal =>
      subtotal ??
      items.fold<double>(0.0, (sum, item) => sum + item.totalPrice);

  double get resolvedPaidAmount =>
      paidAmount ??
      (paymentStatus == PaymentStatus.paid
          ? grandTotal
          : prepaidAmount);

  double get resolvedDueAmount =>
      dueAmount ??
      (paymentStatus == PaymentStatus.paid
          ? 0.0
          : (grandTotal - resolvedPaidAmount).clamp(0.0, double.infinity));

  List<OrderPaymentModel> get resolvedPayments {
    final paidEntries = payments.where((p) => p.isPaid).toList();
    if (paidEntries.isNotEmpty) return paidEntries;
    if (resolvedPaidAmount > 0) {
      return [
        OrderPaymentModel(
          amount: resolvedPaidAmount,
          method: paymentMethodRaw.isNotEmpty
              ? paymentMethodRaw
              : paymentMethodDisplay.toLowerCase(),
          status: 'Paid',
          date: date,
        ),
      ];
    }
    return const [];
  }

  bool get hasOutstandingPrepaid => requiredPrepaid || prepaidBalance > 0;

  String get paymentMethodDisplay {
    final raw = paymentMethodRaw.trim().toLowerCase().replaceAll('_', ' ').replaceAll('-', ' ');
    if (raw == 'online' ||
        raw == 'online payment' ||
        raw == 'bkash' ||
        raw == 'nagad' ||
        raw == 'rocket' ||
        raw == 'card' ||
        raw == 'card payment' ||
        raw == 'bank transfer' ||
        raw == 'sslcommerz' ||
        raw == 'prepaid') {
      return 'Online';
    }
    if (raw == 'cod' ||
        raw == 'cash' ||
        raw == 'cash on delivery') {
      return 'COD';
    }
    switch (paymentMethod) {
      case PaymentMethod.online:
      case PaymentMethod.bKash:
      case PaymentMethod.nagad:
      case PaymentMethod.rocket:
      case PaymentMethod.cardPayment:
      case PaymentMethod.bankTransfer:
      case PaymentMethod.prepaid:
        return 'Online';
      case PaymentMethod.cash:
      case PaymentMethod.cashOnDelivery:
      default:
        return 'COD';
    }
  }

  OrderModel copyWith({
    OrderStatus? status,
    PaymentStatus? paymentStatus,
    PaymentMethod? paymentMethod,
    double? grandTotal,
    bool? requiredPrepaid,
    double? prepaidBalance,
    double? paidAmount,
    double? dueAmount,
    String? paymentMethodRaw,
    String? deliveryMethodRaw,
    List<OrderPaymentModel>? payments,
  }) => OrderModel(
    serverId: serverId,
    orderNumber: orderNumber,
    date: date,
    time: time,
    status: status ?? this.status,
    paymentStatus: paymentStatus ?? this.paymentStatus,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    grandTotal: grandTotal ?? this.grandTotal,
    pharmacy: pharmacy,
    items: items,
    customerName: customerName,
    deliveryMethod: deliveryMethod,
    deliveryContact: deliveryContact,
    deliveryAddress: deliveryAddress,
    assignedDeliveryPerson: assignedDeliveryPerson,
    mrpTotal: mrpTotal,
    offerTotal: offerTotal,
    deliveryFee: deliveryFee,
    requiredPrepaid: requiredPrepaid ?? this.requiredPrepaid,
    prepaidAmount: prepaidAmount,
    prepaidBalance: prepaidBalance ?? this.prepaidBalance,
    deliveryCode: deliveryCode,
    paymentMethodRaw: paymentMethodRaw ??
        (paymentMethod != null ? paymentMethod.label : this.paymentMethodRaw),
    deliveryMethodRaw: deliveryMethodRaw ?? this.deliveryMethodRaw,
    subtotal: subtotal,
    paidAmount: paidAmount ?? this.paidAmount,
    dueAmount: dueAmount ?? this.dueAmount,
    payments: payments ?? this.payments,
  );
}
