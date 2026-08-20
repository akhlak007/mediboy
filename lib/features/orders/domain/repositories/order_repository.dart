import '../models/order_model.dart';

abstract class OrderRepository {
  Future<List<OrderModel>> getOrders({
    OrderStatus? filterStatus,
    String? searchQuery,
  });
  Future<OrderModel?> getOrderByNumber(String orderNumber);
  Future<void> cancelOrder(String orderNumber);
  Future<void> updateOrderStatus(String orderNumber, OrderStatus status);
  Future<void> issueRefund(String orderNumber);
  Future<OrderModel> createOrder({
    required List<OrderItemModel> items,
    required PaymentMethod paymentMethod,
    required String deliveryAddress,
  });
}
