import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/core/network/api_client.dart';
import 'package:mediboy/core/network/token_store.dart';
import 'package:mediboy/features/address/domain/models/address_model.dart';
import 'package:mediboy/features/auth/data/account_api_service.dart';
import 'package:mediboy/features/cart/data/commerce_api_service.dart';
import 'package:mediboy/features/cart/presentation/providers/checkout_provider.dart';
import 'package:mediboy/features/cart/presentation/providers/cart_provider.dart';
import 'package:mediboy/features/orders/domain/models/order_model.dart';
import 'package:mediboy/features/product/domain/models/product_model.dart';
import 'package:mediboy/features/product/data/catalog_api_service.dart';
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
      expect(cart.state.uniqueItemCount, 3);
      expect(cart.state.totalItemCount, 48);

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
    final container = _checkoutContainer();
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
    final container = _checkoutContainer();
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

  test(
    'wallet limits are validated against live rules and gross total',
    () async {
      final container = _checkoutContainer();
      addTearDown(container.dispose);
      final subscription = container.listen(checkoutProvider, (_, __) {});
      addTearDown(subscription.close);
      final notifier = container.read(checkoutProvider.notifier);

      await notifier.initialize(address, items);

      expect(notifier.validateWalletAmount(0), isNull);
      expect(
        notifier.validateWalletAmount(0.5),
        'Use at least 1.00 from your wallet.',
      );
      expect(notifier.validateWalletAmount(20), isNull);
      expect(
        notifier.validateWalletAmount(38),
        'You can use up to 37.00 from your wallet.',
      );
    },
  );

  test('selected API pharmacy persists into the placed order', () async {
    final container = _checkoutContainer();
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
    expect(result?['order_number'], 'API-ORDER-1');
  });

  test('checkout sends cod for COD, online for Online/Card, and preserves user selection across initialize', () async {
    final placedPayloads = <Map<String, dynamic>>[];
    final container = _checkoutContainer(onPlaceOrder: placedPayloads.add);
    addTearDown(container.dispose);
    final subscription = container.listen(checkoutProvider, (_, __) {});
    addTearDown(subscription.close);
    final notifier = container.read(checkoutProvider.notifier);

    await notifier.initialize(address, items);
    await notifier.placeOrder(
      address: address,
      items: items,
      priority: 'standard',
      walletAmount: 0,
      prescriptions: const [],
    );
    expect(placedPayloads.last['payment_method'], 'cod');

    // Selecting Online / Card while initialize runs again must keep Online
    notifier.setPaymentMethod(PaymentMethod.online);
    await notifier.initialize(address, items);
    expect(container.read(checkoutProvider).paymentMethod, PaymentMethod.online);

    await notifier.placeOrder(
      address: address,
      items: items,
      priority: 'standard',
      walletAmount: 0,
      prescriptions: const [],
    );
    expect(placedPayloads.last['payment_method'], 'online');
  });
}

ProviderContainer _checkoutContainer({
  void Function(Map<String, dynamic>)? onPlaceOrder,
}) {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        Object data;
        switch (options.path) {
          case '/user/service_pharmacies':
            data = {
              'pharmacies': [
                {'id': 'pharma_1', 'name': 'One'},
                {'id': 'pharma_2', 'name': 'Two'},
              ],
            };
          case '/user/item_available_pharmacies':
            data = {
              'pharmacies': [
                {
                  'id': 'pharma_1',
                  'name': 'One',
                  'zone_id': 'pick-1',
                  'pharmacy_total': 7,
                },
                {
                  'id': 'pharma_2',
                  'name': 'Two',
                  'zone_id': 'pick-2',
                  'pharmacy_total': 7,
                },
              ],
            };
          case '/user/current_wallet':
            data = {'wallet_balance': 100};
          case '/user/wallet_rule':
            data = {
              'wallet_rule': {
                'minimum_order_amount': 0,
                'minimum_wallet_usage': 1,
                'maximum_wallet_usage': 100,
              },
            };
          case '/user/delivery_fee_zone_to_zone':
            data = {
              'delivery_fee': {
                'id': 'estimate-1',
                'fee': 30,
                'pick_zone_id': options.data['pick_zone_id'],
              },
            };
          case '/place_order':
            if (onPlaceOrder != null && options.data is Map) {
              onPlaceOrder(Map<String, dynamic>.from(options.data as Map));
            }
            data = {'order_number': 'API-ORDER-1'};
          default:
            data = {'success': true};
        }
        handler.resolve(
          Response<dynamic>(
            requestOptions: options,
            statusCode: 200,
            data: data,
          ),
        );
      },
    ),
  );
  final client = ApiClient(dio: dio, tokenStore: const NoTokenStore());
  return ProviderContainer(
    overrides: [
      catalogApiServiceProvider.overrideWithValue(CatalogApiService(client)),
      commerceApiServiceProvider.overrideWithValue(CommerceApiService(client)),
      accountApiServiceProvider.overrideWithValue(AccountApiService(client)),
    ],
  );
}
