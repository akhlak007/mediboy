import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/features/orders/data/mock_order_repository_impl.dart';
import 'package:mediboy/features/orders/domain/models/order_model.dart';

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
}
