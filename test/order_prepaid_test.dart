import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/features/orders/data/mock_order_repository_impl.dart';
import 'package:mediboy/features/orders/domain/models/order_model.dart';
import 'package:mediboy/features/pharmacy/domain/models/pharmacy_model.dart';
import 'package:mediboy/features/product/domain/models/product_model.dart';

void main() {
  test('mock prepaid requirement clears after simulated payment', () async {
    final repository = MockOrderRepositoryImpl();
    final before = await repository.getOrderByNumber('MB1024');

    expect(before, isNotNull);
    expect(before!.hasOutstandingPrepaid, isTrue);
    expect(before.paymentMethod.label, 'COD');

    await repository.completePrepaidPayment('MB1024');
    final after = await repository.getOrderByNumber('MB1024');

    expect(after!.hasOutstandingPrepaid, isFalse);
    expect(after.requiredPrepaid, isFalse);
    expect(after.prepaidBalance, 0);
    expect(after.paymentStatus, PaymentStatus.paid);
  });

  test('order item count is the number of distinct line items', () {
    const product = ProductModel(
      id: 'medicine',
      name: 'Medicine',
      strength: '20 mg',
      form: 'Tablet',
      packSize: '10 tablets',
      genericName: 'Generic',
      manufacturer: 'Manufacturer',
      price: 10,
      mrp: 12,
      description: 'Description',
    );
    final order = OrderModel(
      orderNumber: 'ORDER-1',
      date: '01 Nov 2026',
      time: '10:00 AM',
      status: OrderStatus.pending,
      paymentStatus: PaymentStatus.pending,
      paymentMethod: PaymentMethod.cashOnDelivery,
      grandTotal: 170,
      pharmacy: const PharmacyModel(
        id: 'pharmacy',
        name: 'Pharmacy',
        address: 'Address',
        rating: 0,
        hours: '',
        eta: '',
        distanceKm: 0,
      ),
      items: const [
        OrderItemModel(product: product, quantity: 10, unitPrice: 10),
        OrderItemModel(product: product, quantity: 5, unitPrice: 10),
      ],
    );

    expect(order.itemCount, 2);
  });
}
