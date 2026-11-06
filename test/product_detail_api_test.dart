import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/core/network/api_client.dart';
import 'package:mediboy/core/network/token_store.dart';
import 'package:mediboy/core/providers/repository_providers.dart';
import 'package:mediboy/features/auth/domain/models/user_model.dart';
import 'package:mediboy/features/auth/presentation/providers/auth_provider.dart';
import 'package:mediboy/features/cart/presentation/providers/cart_provider.dart';
import 'package:mediboy/features/product/data/catalog_api_service.dart';
import 'package:mediboy/features/product/data/api_product_repository_impl.dart';
import 'package:mediboy/features/product/domain/models/product_model.dart';
import 'package:mediboy/features/product/presentation/product_detail_page.dart';
import 'package:mediboy/features/search/presentation/search_page.dart';

void main() {
  test('invalid admin cart increments safely fall back to one', () {
    final repository = ApiProductRepositoryImpl(
      CatalogApiService(
        ApiClient(dio: Dio(), tokenStore: const NoTokenStore()),
      ),
    );

    final fractional = repository.productFromJson({
      'id': 1,
      'productName': 'Fractional Increment',
      'type': 'Tablet',
      'cart_inc_value': 3.5,
      'cart_text': ' ',
    });
    final overBound = repository.productFromJson({
      'id': 2,
      'productName': 'Over-bound Increment',
      'type': 'Capsule',
      'cart_inc_value': ProductModel.maxSafeCartIncrement + 1,
    });

    expect(fractional.effectiveCartIncrement, 1);
    expect(fractional.cartQuantityOptions.last, 100);
    expect(fractional.cartQuantityLabel(1), '1 Tablet');
    expect(overBound.effectiveCartIncrement, 1);
    expect(overBound.cartQuantityOptions.last, 100);
  });

  test(
    'product detail provider uses the guest API product and maps fields',
    () async {
      final requests = <RequestOptions>[];
      final dio = Dio();
      final client = ApiClient(dio: dio, tokenStore: const NoTokenStore());
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': {
                    'id': 42,
                    'productName': 'API Medicine',
                    'genericName': 'API Generic',
                    'retail_max_price': 75,
                    'unit_in_pack': '10 tablets in a strip',
                    'cart_qty_inc': 10,
                    'cart_text': 'Capsule',
                    'quantity': '20 mg',
                    'type': 'Tablet',
                    'prescription': 'yes',
                    'description': '<p>Live &amp; verified &gt; dummy</p>',
                    'product_cover_image_path':
                        'https://cdn.example.test/medicine.png',
                    'company': {'name': 'API Pharma Ltd.'},
                  },
                },
              ),
            );
          },
        ),
      );
      final container = ProviderContainer(
        overrides: [
          publicCatalogApiServiceProvider.overrideWithValue(
            CatalogApiService(client),
          ),
        ],
      );
      addTearDown(container.dispose);

      final product = await container.read(
        productDetailDataProvider('42').future,
      );

      expect(requests.single.path, '/user/product_details/42');
      expect(product?.id, '42');
      expect(product?.name, 'API Medicine');
      expect(product?.manufacturer, 'API Pharma Ltd.');
      expect(product?.requiresPrescription, isTrue);
      expect(product?.description, 'Live & verified > dummy');
      expect(product?.imageUrl, 'https://cdn.example.test/medicine.png');
      expect(product?.cartIncrement, 10);
      expect(product?.cartText, 'Capsule');
      expect(product?.cartQuantityOptions, hasLength(100));
      expect(product?.cartQuantityOptions.first, 10);
      expect(product?.cartQuantityOptions[1], 20);
      expect(product?.cartQuantityOptions.last, 1000);
      expect(product?.cartQuantityLabel(1000), '1000 Capsule');
    },
  );

  testWidgets('Search hydrates API details before adding to cart', (
    tester,
  ) async {
    const searchProduct = ProductModel(
      id: '42',
      name: 'API Medicine',
      strength: '20 mg',
      form: 'Tablet',
      packSize: '10 tablets',
      genericName: 'API Generic',
      manufacturer: 'API Pharma Ltd.',
      price: 75,
      mrp: 75,
      description: '',
      requiresPrescription: null,
    );
    const detailedProduct = ProductModel(
      id: '42',
      name: 'API Medicine',
      strength: '20 mg',
      form: 'Tablet',
      packSize: '10 tablets',
      genericName: 'API Generic',
      manufacturer: 'API Pharma Ltd.',
      price: 75,
      mrp: 75,
      description: 'Live details',
      requiresPrescription: true,
    );
    final cart = CartNotifier(initialItems: const []);
    var detailCalls = 0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          searchResultsProvider.overrideWith((ref) async => [searchProduct]),
          productDetailDataProvider.overrideWith(
            (ref, id) async => detailCalls++ == 0 ? null : detailedProduct,
          ),
          cartProvider.overrideWith((ref) => cart),
        ],
        child: const MaterialApp(home: SearchPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add to Cart'));
    await tester.pumpAndSettle();

    expect(cart.state.items, isEmpty);
    expect(
      find.text('Unable to load this product. Please try again.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Add to Cart'));
    await tester.pumpAndSettle();

    expect(cart.state.items, hasLength(1));
    expect(detailCalls, 2);
    expect(cart.state.items.single.product.id, '42');
    expect(cart.state.items.single.product.requiresPrescription, isTrue);
    expect(cart.state.items.single.product.description, 'Live details');
  });

  testWidgets('Product Details adds the selected cart-increment quantity', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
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
    final cart = CartNotifier(initialItems: const []);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          productDetailDataProvider.overrideWith((ref, id) async => product),
          cartProvider.overrideWith((ref) => cart),
        ],
        child: const MaterialApp(
          home: ProductDetailPage(productId: 'increment-product'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final selector = tester.widget<DropdownButtonFormField<int>>(
      find.byType(DropdownButtonFormField<int>),
    );
    final dropdown = tester.widget<DropdownButton<int>>(
      find.byType(DropdownButton<int>),
    );
    expect(selector.initialValue, 10);
    expect(dropdown.items, hasLength(100));
    expect(dropdown.items!.first.value, 10);
    expect(dropdown.items!.last.value, 1000);

    selector.onChanged!(20);
    await tester.pump();
    await tester.ensureVisible(find.text('Add to Cart'));
    await tester.tap(find.text('Add to Cart'));
    await tester.pump();

    expect(cart.state.items.single.quantity, 20);
  });

  testWidgets('Product Details resets quantity when the product changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    const incrementTen = ProductModel(
      id: 'increment-ten',
      name: 'Ten Increment',
      strength: '10 mg',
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
    const incrementOne = ProductModel(
      id: 'increment-one',
      name: 'One Increment',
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

    Widget buildPage(String productId) => ProviderScope(
      overrides: [
        productDetailDataProvider.overrideWith(
          (ref, id) async =>
              id == incrementTen.id ? incrementTen : incrementOne,
        ),
      ],
      child: MaterialApp(home: ProductDetailPage(productId: productId)),
    );

    await tester.pumpWidget(buildPage(incrementTen.id));
    await tester.pumpAndSettle();
    var selector = tester.widget<DropdownButtonFormField<int>>(
      find.byType(DropdownButtonFormField<int>),
    );
    selector.onChanged!(20);
    await tester.pump();

    await tester.pumpWidget(buildPage(incrementOne.id));
    await tester.pumpAndSettle();
    selector = tester.widget<DropdownButtonFormField<int>>(
      find.byType(DropdownButtonFormField<int>),
    );

    expect(selector.initialValue, 1);
    expect(find.text('1 Tablet'), findsOneWidget);
  });

  test('dynamic increment factor N=5 populates exactly 100 rows (5, 10, 15, ..., 500)', () {
    const product = ProductModel(
      id: 'n-5-product',
      name: 'N5 Medicine',
      strength: '500 mg',
      form: 'Tablet',
      packSize: '5 tablets in strip',
      genericName: 'Generic',
      manufacturer: 'Pharma',
      price: 25,
      mrp: 25,
      description: 'Desc',
      cartIncrement: 5,
      cartText: 'Tablet',
    );

    expect(product.effectiveCartIncrement, 5);
    expect(product.cartQuantityOptions, hasLength(100));
    expect(product.cartQuantityOptions[0], 5);
    expect(product.cartQuantityOptions[1], 10);
    expect(product.cartQuantityOptions[2], 15);
    expect(product.cartQuantityOptions[99], 500);
    expect(product.cartQuantityLabel(5), '5 Tablet');
    expect(product.cartQuantityLabel(500), '500 Tablet');
  });

  test('ApiProductRepositoryImpl extracts increment factor N from multiple API aliases', () {
    final repository = ApiProductRepositoryImpl(
      CatalogApiService(ApiClient(tokenStore: const NoTokenStore())),
    );

    for (final field in [
      'cart_qty_inc',
      'cartQtyInc',
      'cart_quantity_increase',
      'cart_inc_value',
      'cart_increment_value',
      'cartIncValue',
      'cart_quantity_increment',
      'quantity_increase',
      'quantity_increment',
      'unit_increment',
      'increment_factor',
      'cart_increment',
    ]) {
      final product = repository.productFromJson({
        'id': 100,
        'productName': 'Alias Medicine',
        'type': 'Capsule',
        field: 15,
      });
      expect(product.effectiveCartIncrement, 15, reason: 'Failed for field: $field');
      expect(product.cartQuantityOptions.first, 15);
      expect(product.cartQuantityOptions.last, 1500);
    }
  });

  testWidgets('Product Details displays retry button on API failure without mock fallback', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    var retryCount = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productDetailDataProvider.overrideWith((ref, id) async {
            retryCount++;
            throw Exception('API #10 network connection failed');
          }),
        ],
        child: const MaterialApp(
          home: ProductDetailPage(productId: 'fail-product'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify retry UI is displayed and no product details or mock numbers are shown
    expect(find.text('Failed to load product details'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<int>), findsNothing);

    // Tap retry and verify provider is re-called
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(retryCount, 2);
  });

  testWidgets('Product Details displays retry button when API returns null product', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    var loadCount = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productDetailDataProvider.overrideWith((ref, id) async {
            loadCount++;
            return null;
          }),
        ],
        child: const MaterialApp(
          home: ProductDetailPage(productId: 'null-product'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Product not found'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(loadCount, 2);
  });
}

class _AuthenticatedAuthNotifier extends AuthNotifier {
  _AuthenticatedAuthNotifier(super.ref) {
    state = const AuthState(
      status: AuthStatus.authenticated,
      user: UserModel(
        id: 'user-1',
        firstName: 'Test',
        lastName: 'User',
        phone: '01700000000',
      ),
    );
  }

  @override
  Future<void> checkAuthStatus() async {}
}
