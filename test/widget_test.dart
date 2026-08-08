import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/core/theme/app_colors.dart';
import 'package:mediboy/core/widgets/status_pill.dart';
import 'package:mediboy/core/widgets/status_stepper.dart';
import 'package:mediboy/features/orders/domain/models/order_model.dart';

void main() {
  test('Design system color tokens consistency', () {
    expect(AppColors.primary.toARGB32(), 0xFF001B50);
    expect(AppColors.statusConfirmedBg.toARGB32(), 0xFFDBEAFE);
    expect(AppColors.statusConfirmedForeground.toARGB32(), 0xFF2563EB);
  });

  testWidgets('StatusPill renders correctly with order status tokens', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: StatusPill.fromOrderStatus(OrderStatus.confirmed)),
      ),
    );
    expect(find.text('Confirmed'), findsOneWidget);
  });

  testWidgets('StatusStepper renders steps correctly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatusStepper(currentStatus: OrderStatus.confirmed),
        ),
      ),
    );
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('On the Way'), findsOneWidget);
    expect(find.text('Delivered'), findsOneWidget);
  });
}
