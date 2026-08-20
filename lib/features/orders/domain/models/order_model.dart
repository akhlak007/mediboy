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
  onTheWay('Out for Delivery');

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
  cashOnDelivery('Cash on Delivery'),
  cash('Cash'),
  online('Online Payment'),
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
  final ProductModel product;
  final int quantity;
  final double unitPrice;

  const OrderItemModel({
    required this.product,
    required this.quantity,
    required this.unitPrice,
  });

  double get totalPrice => quantity * unitPrice;
}

class OrderModel {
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
  final String deliveryAddress;
  final String assignedDeliveryPerson;

  const OrderModel({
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
    this.deliveryAddress = 'Chasara, Narayanganj',
    this.assignedDeliveryPerson = 'Not assigned',
  });

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
}
