import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mediboy/core/theme/app_colors.dart';
import 'package:mediboy/core/theme/app_spacing.dart';
import 'package:mediboy/core/widgets/order_card.dart';
import 'package:mediboy/core/widgets/status_pill.dart';
import 'package:mediboy/core/widgets/status_stepper.dart';
import 'package:mediboy/core/utils/text_utils.dart';
import 'package:mediboy/features/cart/presentation/cart_page.dart';
import 'package:mediboy/features/auth/presentation/login_page.dart';
import 'package:mediboy/features/auth/presentation/register_page.dart';
import 'package:mediboy/features/offers/presentation/offers_page.dart';
import 'package:mediboy/features/orders/domain/models/order_model.dart';
import 'package:mediboy/features/orders/presentation/my_orders_page.dart';
import 'package:mediboy/features/pharmacy/domain/models/pharmacy_model.dart';
import 'package:mediboy/features/product/domain/models/product_model.dart';
import 'package:mediboy/features/product/presentation/product_detail_page.dart';
import 'package:mediboy/core/widgets/loading_skeleton.dart';

void main() {
  testWidgets(
    'LoginPage renders a centered account hero with a titleless AppBar',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: LoginPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.widget<AppBar>(find.byType(AppBar)).title, isNull);
      expect(find.byIcon(Icons.person_outline), findsOneWidget);
      expect(find.byIcon(Icons.local_pharmacy_rounded), findsNothing);
      expect(find.text('Welcome Back'), findsOneWidget);
      expect(
        find.text('Log in to manage orders, wallet & prescriptions'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'RegisterPage renders a centered account hero with a titleless AppBar',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: RegisterPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.widget<AppBar>(find.byType(AppBar)).title, isNull);
      expect(find.byIcon(Icons.person_add_outlined), findsOneWidget);
      expect(find.text('Create Account'), findsNWidgets(2));
      expect(
        find.text('Order medicines & healthcare supplies in 45 minutes.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ProductDescriptionSection preserves source text with local serif styling',
    (WidgetTester tester) async {
      const description =
          'Take after a meal.\nKeep the original order and formatting exactly.';

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ProductDescriptionSection(description: description),
          ),
        ),
      );

      expect(find.text(description), findsOneWidget);
      expect(find.text('Product Description'), findsOneWidget);
      expect(find.text('Product Overview'), findsNothing);
      expect(find.text('How to Use'), findsNothing);
      final descriptionIcon = tester.widget<Icon>(
        find.byIcon(Icons.description_outlined),
      );
      expect(descriptionIcon.size, 18);
      expect(descriptionIcon.color, AppColors.primary);
      final iconContainer = tester.widget<Container>(
        find.ancestor(
          of: find.byIcon(Icons.description_outlined),
          matching: find.byType(Container),
        ).first,
      );
      expect(iconContainer.constraints?.minWidth, 32);
      expect(iconContainer.constraints?.minHeight, 32);
      final iconDecoration = iconContainer.decoration as BoxDecoration;
      expect(iconDecoration.color, AppColors.primaryLight);
      expect(iconDecoration.shape, BoxShape.circle);
      final descriptionText = tester.widget<Text>(find.text(description));
      expect(descriptionText.style?.fontFamily, 'Times New Roman');
      final titleText = tester.widget<Text>(find.text('Product Description'));
      expect(titleText.style?.fontFamily, isNot('Times New Roman'));
      final card = tester.widget<Container>(
        find.ancestor(
          of: find.text('Product Description'),
          matching: find.byType(Container),
        ),
      );
      expect(card.padding, const EdgeInsets.all(AppSpacing.spaceLg));
      final cardDecoration = card.decoration as BoxDecoration;
      expect(cardDecoration.color, AppColors.surface);
      expect(cardDecoration.borderRadius, AppRadius.borderLg);
      expect(cardDecoration.boxShadow, AppElevation.elevationLow);
    },
  );

  test('Design system color tokens consistency', () {
    expect(AppColors.primary.toARGB32(), 0xFF001B50);
    expect(AppColors.statusPendingForeground.toARGB32(), 0xFFF5A623);
    expect(AppColors.statusConfirmedForeground.toARGB32(), 0xFF2D6CDF);
    expect(AppColors.statusOnTheWayForeground.toARGB32(), 0xFF9B59F6);
    expect(AppColors.statusDeliveredForeground.toARGB32(), 0xFF2ECC71);
    expect(AppColors.statusCancelledForeground.toARGB32(), 0xFFE74C3C);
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
    expect(find.text('Processing'), findsOneWidget);
    expect(find.text('Packed'), findsOneWidget);
    expect(find.text('Shipped'), findsOneWidget);
    expect(find.text('Out for Delivery'), findsOneWidget);
    expect(find.text('Delivered'), findsOneWidget);
  });

  testWidgets('OrderCard renders properly with details and action buttons', (
    WidgetTester tester,
  ) async {
    const dummyProduct = ProductModel(
      id: 'p1',
      name: 'Napa Extra',
      genericName: 'Paracetamol',
      manufacturer: 'Beximco',
      strength: '500mg',
      form: 'Tablet',
      packSize: '10s',
      price: 25.0,
      mrp: 30.0,
      description: 'Pain relief and fever medication',
      imageUrl: 'assets/images/dummy.png',
    );

    const dummyPharmacy = PharmacyModel(
      id: 'ph1',
      name: 'Central Pharma',
      address: 'Dhanmondi, Dhaka',
      rating: 4.8,
      hours: '24 Hours',
      eta: '30 mins',
    );

    final dummyOrder = OrderModel(
      orderNumber: '123456',
      date: '03 june 2026',
      time: '22:10:30',
      status: OrderStatus.confirmed,
      paymentStatus: PaymentStatus.pending,
      paymentMethod: PaymentMethod.cashOnDelivery,
      grandTotal: 12000,
      pharmacy: dummyPharmacy,
      items: const [
        OrderItemModel(product: dummyProduct, quantity: 3, unitPrice: 4000),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrderCard(
            order: dummyOrder,
            onViewDetails: () {},
            onCancelOrder: () {},
          ),
        ),
      ),
    );

    expect(find.text('#123456'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('3 Items'), findsOneWidget);
    expect(find.text('Cash on Delivery'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('No'), findsOneWidget);
    expect(find.text('12000'), findsOneWidget);
    expect(find.text('View Details'), findsOneWidget);
    expect(find.text('Cancel Order'), findsOneWidget);
  });

  testWidgets('MyOrdersPage renders header and summary without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: MyOrdersPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('My Orders'), findsNWidgets(2)); // Header + Summary card
    expect(find.text('Track my all orders'), findsOneWidget);
    expect(find.text('Pending'), findsWidgets);
    expect(find.text('Confirmed'), findsWidgets);
    expect(find.text('On the Way'), findsWidgets);
    expect(find.text('Delivered'), findsWidgets);
    expect(find.text('Cancelled'), findsWidgets);
    expect(find.text('search by order number'), findsOneWidget);
    expect(find.text('All Status'), findsOneWidget);
    expect(find.textContaining('Showing '), findsOneWidget);
    expect(find.textContaining('1 of '), findsOneWidget);
  });

  testWidgets('OffersPage renders Feature Coming Soon UI and interactions', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: OffersPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Offers & Discounts'), findsOneWidget);
    expect(find.text('FEATURE COMING SOON'), findsOneWidget);
    expect(find.text('Exciting Offers Are On The Way! 🎉'), findsOneWidget);
    expect(find.text('Upcoming Exclusive Benefits'), findsOneWidget);
    expect(find.text('Seasonal Medicine Discounts'), findsOneWidget);
    expect(find.text('Free Express Delivery Perks'), findsOneWidget);
    expect(find.text('Prescription Upload Cashback'), findsOneWidget);
    expect(find.text('Browse Available Medicines'), findsOneWidget);

    // Tap the Notify Me button
    final notifyBtn = find.text('Notify Me When Available');
    expect(notifyBtn, findsOneWidget);
    await tester.tap(notifyBtn);
    await tester.pumpAndSettle();

    expect(find.text('Notification Enabled ✓'), findsOneWidget);
  });

  testWidgets('CartPage renders 3-zone fixed layout (top header, scrollable middle, fixed footer)', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: CartPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // 1. Zone 1 - Fixed Top Section
    expect(find.textContaining('Shopping Cart ·'), findsOneWidget);
    expect(find.text('Review your items and proceed to checkout'), findsOneWidget);

    // 2. Zone 2 - Scrollable Middle Section (Cart Items)
    expect(find.text('Sergel 20 mg'), findsOneWidget);
    expect(find.text('Ace XR 30 mg'), findsOneWidget);
    expect(find.text('Add More'), findsNWidgets(2));

    // 3. Zone 3 - Fixed Bottom Section (Total, Delivery switcher, Checkout)
    expect(find.text('Deliver to: '), findsNothing);
    expect(find.text('Home Delivery'), findsOneWidget);
    expect(find.text('Pickup'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Proceed to Checkout'), findsOneWidget);
  });

  test('truncateAtWordBoundary trims cleanly at word and comma boundaries', () {
    // Example from user request: "111, Main Area, Sadar Upazila, Narayanganj" -> "111, Main Area, Sadar..."
    expect(
      truncateAtWordBoundary('111, Main Area, Sadar Upazila, Narayanganj', maxLength: 24),
      '111, Main Area, Sadar...',
    );

    // Short strings remain untouched
    expect(
      truncateAtWordBoundary('Chasara, Fatullah', maxLength: 24),
      'Chasara, Fatullah',
    );

    // Comma boundary cut
    expect(
      truncateAtWordBoundary('Chasara, Fatullah, Narayanganj, Dhaka', maxLength: 20),
      'Chasara, Fatullah...',
    );
  });

  testWidgets('Skeleton shimmer widgets render smoothly without error', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                StatusSummarySkeleton(),
                OrderControlsSkeleton(),
                OrderCardSkeleton(),
                PharmacyCardsSkeleton(),
                PopularProductsSkeleton(),
                ProductGridCardSkeleton(),
                AddressCardSkeleton(),
                OrderDetailSkeleton(),
                ProductDetailSkeleton(),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(StatusSummarySkeleton), findsOneWidget);
    expect(find.byType(OrderControlsSkeleton), findsOneWidget);
    expect(find.byType(OrderCardSkeleton), findsOneWidget);
    expect(find.byType(PharmacyCardsSkeleton), findsOneWidget);
    expect(find.byType(PopularProductsSkeleton), findsOneWidget);
  });
}
