import '../models/order_model.dart';
import '../../../pharmacy/domain/models/pharmacy_model.dart';

abstract class OrderRepository {
  Future<List<OrderModel>> getOrders({
    OrderStatus? filterStatus,
    String? searchQuery,
  });
  Future<OrderModel?> getOrderByNumber(String orderNumber);
  Future<void> cancelOrder(String orderNumber);
  Future<void> updateOrderStatus(String orderNumber, OrderStatus status);
  Future<void> issueRefund(String orderNumber);
  Future<void> completePrepaidPayment(String orderNumber);
  Future<OrderModel> createOrder({
    required List<OrderItemModel> items,
    required PaymentMethod paymentMethod,
    required String deliveryAddress,
    required PharmacyModel pharmacy,
    required double deliveryFee,
  });
}
