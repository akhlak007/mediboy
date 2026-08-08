import '../../../pharmacy/domain/models/pharmacy_model.dart';
import '../../../product/domain/models/product_model.dart';

enum OrderStatus {
  pending('Pending'),
  confirmed('Confirmed'),
  onTheWay('On the Way'),
  delivered('Delivered'),
  cancelled('Cancelled'),
  processing('Processing');

  final String label;
  const OrderStatus(this.label);
}

enum PaymentStatus {
  paid('Paid'),
  partial('Partial'),
  pending('Pending'),
  failed('Failed'),
  cancelled('Cancelled'),
  refunded('Refunded');

  final String label;
  const PaymentStatus(this.label);
}

enum PaymentMethod {
  bKash('bKash'),
  cashOnDelivery('Cash on Delivery'),
  nagad('Nagad'),
  rocket('Rocket'),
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
  });

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
}
