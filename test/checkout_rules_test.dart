import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/features/address/domain/models/address_model.dart';
import 'package:mediboy/features/cart/presentation/providers/checkout_provider.dart';
import 'package:mediboy/features/cart/presentation/providers/cart_provider.dart';
import 'package:mediboy/features/orders/domain/models/order_model.dart';
import 'package:mediboy/features/product/domain/models/product_model.dart';
import 'package:mediboy/core/providers/repository_providers.dart';

void main() {
  test(
    'cart starts empty and increments by the product cart increment',
    () async {
      const product = ProductModel(
        id: 'increment-product',
        name: 'Increment Medicine',
        strength: '20 mg',
        form: 'Capsule',
        packSize: '10 capsule in strip',
        genericName: 'Generic',
        manufacturer: 'Manufacturer',
        price: 10,
        mrp: 10,
        description: 'Description',
        cartIncrement: 10,
        cartText: 'Capsule',
      );
      final cart = CartNotifier();

      expect(cart.state.items, isEmpty);
      await cart.addToCart(product, quantity: 20);
      await cart.incrementQuantity(product.id);

      expect(cart.state.items.single.quantity, 30);

      const singleIncrementProduct = ProductModel(
        id: 'single-increment-product',
        name: 'Single Increment Medicine',
        strength: '1 mg',
        form: 'Tablet',
        packSize: '1 tablet',
        genericName: 'Generic',
        manufacturer: 'Manufacturer',
        price: 5,
        mrp: 5,
        description: 'Description',
        cartText: 'Tablet',
      );
      expect(singleIncrementProduct.cartQuantityOptions[2], 3);
      expect(singleIncrementProduct.cartQuantityOptions, hasLength(100));
      expect(singleIncrementProduct.cartQuantityOptions.last, 100);
      await cart.addToCart(singleIncrementProduct, quantity: 3);
      expect(
        cart.state.items
            .firstWhere((item) => item.product.id == singleIncrementProduct.id)
            .quantity,
        3,
      );

      const fiveIncrementProduct = ProductModel(
        id: 'five-increment-product',
        name: 'Five Increment Medicine',
        strength: '5 mg',
        form: 'Capsule',
        packSize: '5 capsule in strip',
        genericName: 'Generic',
        manufacturer: 'Manufacturer',
        price: 5,
        mrp: 5,
        description: 'Description',
        cartIncrement: 5,
        cartText: 'Capsule',
      );
      expect(fiveIncrementProduct.cartQuantityOptions, hasLength(100));
      expect(fiveIncrementProduct.cartQuantityOptions.first, 5);
      expect(fiveIncrementProduct.cartQuantityOptions[2], 15);
      expect(fiveIncrementProduct.cartQuantityOptions.last, 500);
      await cart.addToCart(fiveIncrementProduct, quantity: 15);
      expect(
        cart.state.items
            .firstWhere((item) => item.product.id == fiveIncrementProduct.id)
            .quantity,
        15,
      );

      const adminDrivenProduct = ProductModel(
        id: 'admin-driven-product',
        name: 'Admin Driven Medicine',
        strength: '3 mg',
        form: 'Capsule',
        packSize: '10 capsule in strip',
        genericName: 'Generic',
        manufacturer: 'Manufacturer',
        price: 3,
        mrp: 3,
        description: 'Description',
        cartIncrement: 3,
        cartText: 'Tablet',
      );
      expect(adminDrivenProduct.cartQuantityOptions, hasLength(100));
      expect(adminDrivenProduct.cartQuantityOptions.first, 3);
      expect(adminDrivenProduct.cartQuantityOptions.last, 300);
      expect(adminDrivenProduct.cartQuantityLabel(300), '300 Tablet');

      const unsafeIncrementProduct = ProductModel(
        id: 'unsafe-increment-product',
        name: 'Unsafe Increment Medicine',
        strength: '',
        form: 'Tablet',
        packSize: '',
        genericName: '',
        manufacturer: '',
        price: 1,
        mrp: 1,
        description: '',
        cartIncrement: ProductModel.maxSafeCartIncrement + 1,
      );
      expect(unsafeIncrementProduct.effectiveCartIncrement, 1);
      expect(unsafeIncrementProduct.cartQuantityOptions.last, 100);
    },
  );

  const address = AddressModel(
    id: 'address-1',
    fullName: 'Mock User',
    contactNumber: '01700000000',
    division: 'Dhaka',
    district: 'Narayanganj',
    thana: 'Fatullah',
    area: 'Chasara',
    pickupPoint: 'House 12',
    zoneId: 'mock-zone',
  );
  const items = [
    OrderItemModel(
      product: ProductModel(
        id: 'sergel-20',
        name: 'Sergel 20 mg',
        strength: '20 mg',
        form: 'Capsule',
        packSize: '10 capsule in strip',
        genericName: 'Esomeprazole',
        manufacturer: 'Healthcare Pharmaceuticals Ltd.',
        price: 7,
        mrp: 10,
        description: 'Mock description',
      ),
      quantity: 1,
      unitPrice: 7,
    ),
  ];

  test('self pickup forces online payment and removes delivery fee', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final subscription = container.listen(checkoutProvider, (_, __) {});
    addTearDown(subscription.close);
    final notifier = container.read(checkoutProvider.notifier);

    await notifier.initialize(address, items);
    expect(
      container.read(checkoutProvider).paymentMethod,
      PaymentMethod.cashOnDelivery,
    );

    await notifier.setDeliveryMethod(
      DeliveryMethod.selfPickup,
      address,
      items,
      'standard',
    );

    final state = container.read(checkoutProvider);
    expect(state.deliveryMethod, DeliveryMethod.selfPickup);
    expect(state.paymentMethod, PaymentMethod.online);
    expect(state.quote?.fee, 0);
  });

  test('home delivery supports COD and online payment', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final subscription = container.listen(checkoutProvider, (_, __) {});
    addTearDown(subscription.close);
    final notifier = container.read(checkoutProvider.notifier);

    await notifier.initialize(address, items);
    notifier.setPaymentMethod(PaymentMethod.online);
    expect(
      container.read(checkoutProvider).paymentMethod,
      PaymentMethod.online,
    );

    notifier.setPaymentMethod(PaymentMethod.cashOnDelivery);
    expect(
      container.read(checkoutProvider).paymentMethod,
      PaymentMethod.cashOnDelivery,
    );
  });

  test('cart draft selection persists into the placed local order', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final subscription = container.listen(checkoutProvider, (_, __) {});
    addTearDown(subscription.close);
    final notifier = container.read(checkoutProvider.notifier);

    await notifier.initialize(
      address,
      items,
      preferredPharmacyId: 'pharma_2',
      selfPickup: true,
    );
    final checkout = container.read(checkoutProvider);
    expect(checkout.selectedPharmacy?.id, 'pharma_2');
    expect(checkout.deliveryMethod, DeliveryMethod.selfPickup);
    expect(checkout.quote?.fee, 0);

    final result = await notifier.placeOrder(
      address: address,
      items: items,
      priority: 'standard',
      walletAmount: 0,
      prescriptions: const [],
    );
    final order = await container
        .read(orderRepositoryProvider)
        .getOrderByNumber(result!['order_number'] as String);
    expect(order?.pharmacy.id, 'pharma_2');
    expect(order?.deliveryFee, 0);
    expect(order?.grandTotal, 7);
  });
}
