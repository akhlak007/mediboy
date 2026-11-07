import '../domain/models/order_model.dart';
import '../domain/repositories/order_repository.dart';
import '../../pharmacy/domain/models/pharmacy_model.dart';
import '../../product/domain/models/product_model.dart';

class MockOrderRepositoryImpl implements OrderRepository {
  static const PharmacyModel _mediplus = PharmacyModel(
    id: 'pharma_1',
    name: 'MediPlus Pharmacy',
    rating: 4.5,
    address: 'BB. Road Dhaka Narayanganj Link Road',
    hours: '10 Am-12 PM',
    eta: '45 min',
    distanceKm: 1.4,
  );

  static const ProductModel _sergel = ProductModel(
    id: 'prod_1',
    name: 'Sergel 20 mg',
    strength: '20 mg',
    form: 'Capsule',
    packSize: '10 capsule in a strip',
    genericName: 'Esomeprazole Magnesium Trihydrate',
    manufacturer: 'Healthcare Pharmaceutical company',
    price: 7.00,
    mrp: 10.00,
    isOtc: true,
    description: 'Sergel 20 mg Capsule is indicated for treatment of GERD.',
    imageUrl: 'assets/images/dummy_medicine.png',
  );

  static const ProductModel _ace = ProductModel(
    id: 'prod_2',
    name: 'Ace XR 30 mg',
    strength: '30 mg',
    form: 'Tablet',
    packSize: '10 tablet in a strip',
    genericName: 'Paracetamol Extended Release',
    manufacturer: 'Square Pharmaceuticals Ltd.',
    price: 7.00,
    mrp: 9.00,
    isOtc: true,
    description: 'Ace XR 30 mg Tablet for pain relief.',
    imageUrl: 'assets/images/dummy_medicine.png',
  );

  final List<OrderModel> _orders = [
    const OrderModel(
      orderNumber: 'MB1025',
      date: '02 Jun 2026',
      time: '10:30 AM',
      status: OrderStatus.confirmed,
      paymentStatus: PaymentStatus.paid,
      paymentMethod: PaymentMethod.bKash,
      paymentMethodRaw: 'bKash',
      grandTotal: 1250.00,
      pharmacy: _mediplus,
      items: [
        OrderItemModel(product: _sergel, quantity: 2, unitPrice: 500.00),
        OrderItemModel(product: _ace, quantity: 1, unitPrice: 250.00),
      ],
      customerName: 'Arif Rahman',
      deliveryAddress: 'House 12, Road 4, Chasara, Narayanganj',
      assignedDeliveryPerson: 'Sabbir Hossain',
    ),
    const OrderModel(
      orderNumber: 'MB1024',
      date: '01 Jun 2026',
      time: '04:15 PM',
      status: OrderStatus.onTheWay,
      paymentStatus: PaymentStatus.pending,
      paymentMethod: PaymentMethod.cashOnDelivery,
      paymentMethodRaw: 'cod',
      grandTotal: 350.00,
      mrpTotal: 400,
      offerTotal: 80,
      deliveryFee: 30,
      requiredPrepaid: true,
      prepaidBalance: 120,
      deliveryCode: 'MB-4821',
      pharmacy: _mediplus,
      items: [OrderItemModel(product: _sergel, quantity: 1, unitPrice: 350.00)],
      customerName: 'Nusrat Jahan',
      deliveryAddress: 'Block C, Bashundhara R/A, Dhaka',
      assignedDeliveryPerson: 'Rafi Ahmed',
    ),
    const OrderModel(
      orderNumber: 'MB1023',
      date: '31 May 2026',
      time: '02:45 PM',
      status: OrderStatus.delivered,
      paymentStatus: PaymentStatus.paid,
      paymentMethod: PaymentMethod.nagad,
      paymentMethodRaw: 'nagad',
      grandTotal: 2100.00,
      pharmacy: _mediplus,
      items: [
        OrderItemModel(product: _sergel, quantity: 3, unitPrice: 500.00),
        OrderItemModel(product: _ace, quantity: 2, unitPrice: 300.00),
      ],
      customerName: 'Tanvir Hasan',
      deliveryAddress: 'Dhanmondi 27, Dhaka',
      assignedDeliveryPerson: 'Mahin Islam',
    ),
    const OrderModel(
      orderNumber: 'MB1022',
      date: '30 May 2026',
      time: '11:20 AM',
      status: OrderStatus.cancelled,
      paymentStatus: PaymentStatus.failed,
      paymentMethod: PaymentMethod.rocket,
      paymentMethodRaw: 'rocket',
      grandTotal: 560.00,
      pharmacy: _mediplus,
      items: [OrderItemModel(product: _sergel, quantity: 2, unitPrice: 280.00)],
      customerName: 'Sadia Islam',
      deliveryAddress: 'Uttara Sector 7, Dhaka',
      assignedDeliveryPerson: 'Not assigned',
    ),
  ];

  @override
  Future<List<OrderModel>> getOrders({
    OrderStatus? filterStatus,
    String? searchQuery,
  }) async {
    await Future.delayed(const Duration(milliseconds: 150));
    var result = List<OrderModel>.from(_orders);
    if (filterStatus != null) {
      result = result.where((o) => o.status == filterStatus).toList();
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = searchQuery.trim().toLowerCase();
      result = result
          .where((o) => o.orderNumber.toLowerCase().contains(q))
          .toList();
    }
    return result;
  }

  @override
  Future<OrderModel?> getOrderByNumber(String orderNumber) async {
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      return _orders.firstWhere((o) => o.orderNumber == orderNumber);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cancelOrder(String orderNumber) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final index = _orders.indexWhere((o) => o.orderNumber == orderNumber);
    if (index >= 0) {
      final old = _orders[index];
      _orders[index] = OrderModel(
        orderNumber: old.orderNumber,
        date: old.date,
        time: old.time,
        status: OrderStatus.cancelled,
        paymentStatus: PaymentStatus.cancelled,
        paymentMethod: old.paymentMethod,
        grandTotal: old.grandTotal,
        pharmacy: old.pharmacy,
        items: old.items,
        customerName: old.customerName,
        deliveryAddress: old.deliveryAddress,
        assignedDeliveryPerson: old.assignedDeliveryPerson,
      );
    }
  }

  @override
  Future<void> updateOrderStatus(String orderNumber, OrderStatus status) async {
    await Future.delayed(const Duration(milliseconds: 180));
    final index = _orders.indexWhere(
      (order) => order.orderNumber == orderNumber,
    );
    if (index < 0) return;
    final old = _orders[index];
    _orders[index] = OrderModel(
      orderNumber: old.orderNumber,
      date: old.date,
      time: old.time,
      status: status,
      paymentStatus: old.paymentStatus,
      paymentMethod: old.paymentMethod,
      grandTotal: old.grandTotal,
      pharmacy: old.pharmacy,
      items: old.items,
      customerName: old.customerName,
      deliveryAddress: old.deliveryAddress,
      assignedDeliveryPerson: old.assignedDeliveryPerson,
    );
  }

  @override
  Future<void> issueRefund(String orderNumber) async {
    await Future.delayed(const Duration(milliseconds: 180));
    final index = _orders.indexWhere(
      (order) => order.orderNumber == orderNumber,
    );
    if (index < 0) return;
    final old = _orders[index];
    _orders[index] = OrderModel(
      orderNumber: old.orderNumber,
      date: old.date,
      time: old.time,
      status: OrderStatus.refunded,
      paymentStatus: PaymentStatus.refunded,
      paymentMethod: old.paymentMethod,
      grandTotal: old.grandTotal,
      pharmacy: old.pharmacy,
      items: old.items,
      customerName: old.customerName,
      deliveryAddress: old.deliveryAddress,
      assignedDeliveryPerson: old.assignedDeliveryPerson,
    );
  }

  @override
  Future<void> completePrepaidPayment(String orderNumber) async {
    await Future.delayed(const Duration(milliseconds: 180));
    final index = _orders.indexWhere(
      (order) => order.orderNumber == orderNumber,
    );
    if (index < 0) return;
    _orders[index] = _orders[index].copyWith(
      requiredPrepaid: false,
      prepaidBalance: 0,
      paymentStatus: PaymentStatus.paid,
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
    await Future.delayed(const Duration(milliseconds: 300));
    final total = items.fold<double>(0, (sum, i) => sum + i.totalPrice);
    final mrpTotal = items.fold<double>(
      0,
      (sum, item) => sum + (item.product.mrp * item.quantity),
    );
    final requiresPrepaid = items.any((item) => item.product.isColdChain);
    final orderNum = '#${123460 + _orders.length + 1}';
    final newOrder = OrderModel(
      orderNumber: orderNum,
      date: '08 august 2026',
      time: '09:45:00',
      status: OrderStatus.confirmed,
      paymentStatus: requiresPrepaid
          ? PaymentStatus.partial
          : paymentMethod == PaymentMethod.prepaid ||
                paymentMethod == PaymentMethod.online
          ? PaymentStatus.paid
          : PaymentStatus.pending,
      paymentMethod: paymentMethod,
      grandTotal: total + deliveryFee,
      pharmacy: pharmacy,
      items: items,
      deliveryAddress: deliveryAddress,
      mrpTotal: mrpTotal,
      offerTotal: (mrpTotal - total).clamp(0, double.infinity),
      deliveryFee: deliveryFee,
      requiredPrepaid: requiresPrepaid,
      prepaidBalance: requiresPrepaid ? total * .25 : 0,
      deliveryCode: 'MB-${1000 + _orders.length}',
    );
    _orders.insert(0, newOrder);
    return newOrder;
  }
}
