import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mediboy/core/network/api_client.dart';
import 'package:mediboy/core/network/api_exception.dart';
import 'package:mediboy/core/network/json_utils.dart';
import 'package:mediboy/core/network/token_store.dart';
import 'package:mediboy/core/providers/repository_providers.dart';
import 'package:mediboy/features/address/data/address_api_service.dart';
import 'package:mediboy/features/address/data/api_address_repository_impl.dart';
import 'package:mediboy/features/address/domain/models/address_model.dart';
import 'package:mediboy/features/address/domain/repositories/address_repository.dart';
import 'package:mediboy/features/auth/data/account_api_service.dart';
import 'package:mediboy/features/auth/data/api_auth_repository_impl.dart';
import 'package:mediboy/features/auth/domain/models/user_model.dart';
import 'package:mediboy/features/auth/domain/repositories/auth_repository.dart';
import 'package:mediboy/features/auth/presentation/providers/auth_provider.dart';
import 'package:mediboy/features/cart/data/commerce_api_service.dart';
import 'package:mediboy/features/cart/presentation/providers/checkout_provider.dart';
import 'package:mediboy/features/orders/domain/models/order_model.dart';
import 'package:mediboy/features/orders/data/api_order_repository_impl.dart';
import 'package:mediboy/features/pharmacy/data/api_pharmacy_repository_impl.dart';
import 'package:mediboy/features/prescriptions/data/prescription_api_service.dart';
import 'package:mediboy/features/prescriptions/presentation/providers/prescription_provider.dart';
import 'package:mediboy/features/product/data/api_product_repository_impl.dart';
import 'package:mediboy/features/product/data/catalog_api_service.dart';
import 'package:mediboy/features/product/domain/models/product_model.dart';

const _walletRulesJson = <String, dynamic>{
  'minimum_order_amount': 0,
  'minimum_wallet_usage': 0,
  'maximum_wallet_usage': 1000,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('API infrastructure', () {
    test('attaches stored bearer token', () async {
      final tokenStore = _MemoryTokenStore('secret-token');
      final stub = _StubInterceptor((_) => {'ok': true});
      final client = _client(tokenStore, stub);

      await client.get('/userdetails');

      expect(stub.requests.single.path, '/userdetails');
      expect(
        stub.requests.single.headers['Authorization'],
        'Bearer secret-token',
      );
    });

    test('normalizes Laravel validation errors', () async {
      final tokenStore = _MemoryTokenStore();
      final dio = Dio();
      final client = ApiClient(dio: dio, tokenStore: tokenStore);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.reject(
            DioException(
              requestOptions: options,
              response: Response<dynamic>(
                requestOptions: options,
                statusCode: 422,
                data: {
                  'message': 'Invalid input',
                  'errors': {
                    'phoneNumber': ['The phone number is invalid.'],
                  },
                },
              ),
              type: DioExceptionType.badResponse,
            ),
          ),
        ),
      );

      await expectLater(
        client.post('/login'),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'status', 422)
              .having(
                (error) => error.validationErrors['phoneNumber'],
                'field error',
                ['The phone number is invalid.'],
              ),
        ),
      );
    });

    test('rejects HTTP-200 failure envelopes', () async {
      final client = _client(
        _MemoryTokenStore(),
        _StubInterceptor(
          (_) => {'success': false, 'message': 'Operation failed.'},
        ),
      );

      await expectLater(
        client.get('/failed'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.message,
            'message',
            'Operation failed.',
          ),
        ),
      );
    });

    test('401 clears the token and publishes session expiry', () async {
      final tokenStore = _MemoryTokenStore('expired-token');
      var expiryEvents = 0;
      final dio = Dio();
      dio.httpClientAdapter = _StatusAdapter(401);
      final client = ApiClient(
        dio: dio,
        tokenStore: tokenStore,
        onUnauthorized: () => expiryEvents++,
      );

      await expectLater(
        client.get('/userdetails'),
        throwsA(isA<ApiException>()),
      );
      expect(tokenStore.value, isNull);
      expect(expiryEvents, 1);
    });
  });

  test('login uses documented payload and persists token', () async {
    final tokenStore = _MemoryTokenStore();
    final stub = _StubInterceptor(
      (_) => {
        'success': true,
        'token': 'api-token',
        'user': {'id': 6},
      },
    );
    final service = AccountApiService(_client(tokenStore, stub));

    await service.login('01600000000', 'password');

    expect(tokenStore.value, 'api-token');
    expect(stub.requests.single.path, '/login');
    expect(stub.requests.single.data, {
      'phoneNumber': '01600000000',
      'password': 'password',
    });
  });

  test(
    'registration and password reset use the documented OTP sequence',
    () async {
      final tokenStore = _MemoryTokenStore();
      final stub = _StubInterceptor((request) {
        if (request.path == '/register') {
          return {
            'token': 'registered-token',
            'user': {'id': 7, 'firstName': 'Test', 'lastName': 'User'},
          };
        }
        return {'success': true};
      });
      final service = AccountApiService(_client(tokenStore, stub));

      await service.sendRegistrationOtp('01700000000');
      await service.register(
        firstName: 'Test',
        lastName: 'User',
        phone: '01700000000',
        password: 'password123',
        otp: '7008',
      );
      await service.sendPasswordResetOtp('01700000000');
      await service.verifyPasswordResetOtp('01700000000', '7008');
      await service.resetPassword(
        phone: '01700000000',
        password: 'newpassword123',
        otp: '7008',
      );

      expect(stub.requests.map((request) => request.path), [
        '/user/guest_user_send_otp',
        '/register',
        '/user/send_otp',
        '/user/verify_otp',
        '/user/password_reset',
      ]);
      expect(stub.requests[1].data['otp'], '7008');
      expect(stub.requests[3].data, {'number': '01700000000', 'otp': '7008'});
      expect(stub.requests[4].data['password'], 'newpassword123');
      expect(tokenStore.value, 'registered-token');
    },
  );

  test(
    'registration forwards optional referral ID and falls back to login when token omitted',
    () async {
      final tokenStore = _MemoryTokenStore();
      final stub = _StubInterceptor((request) {
        if (request.path == '/register') {
          return {
            'success': true,
            'user': {
              'id': 99,
              'firstName': 'Amina',
              'lastName': 'Khan',
              'phoneNumber': '01779160450',
            },
          };
        }
        if (request.path == '/login') {
          return {
            'token': 'login-fallback-token',
            'user': {'id': 99, 'firstName': 'Amina', 'lastName': 'Khan'},
          };
        }
        return {'success': true};
      });
      final repo = ApiAuthRepositoryImpl(
        api: AccountApiService(_client(tokenStore, stub)),
        tokenStore: tokenStore,
      );

      final user = await repo.register(
        'Amina',
        'Khan',
        '01779160450',
        'secret123',
        '4321',
        referralId: '42',
      );

      expect(user.id, '99');
      expect(tokenStore.value, 'login-fallback-token');
      expect(stub.requests.map((r) => r.path), ['/register', '/login']);
      expect(stub.requests.first.data['ref_by'], 42);
      expect(stub.requests.first.data['termsConditions'], 1);
      expect(stub.requests.first.data['otp'], '4321');
    },
  );

  test(
    'authenticated password update uses the existing API contract',
    () async {
      final stub = _StubInterceptor((_) => {'success': true});
      final service = AccountApiService(
        _client(_MemoryTokenStore('api-token'), stub),
      );

      await service.updatePassword(
        currentPassword: 'current-secret',
        newPassword: 'new-secret',
      );

      expect(stub.requests.single.path, '/update_password');
      expect(stub.requests.single.data['current_passowrd'], 'current-secret');
      expect(stub.requests.single.data['new_passowrd'], 'new-secret');
    },
  );

  test(
    'password update exposes backend error message on failure envelope or status code',
    () async {
      for (final errorEnvelope in [
        {'success': false, 'message': 'Current password does not match.'},
        {'status': 0, 'message': 'Current password is wrong.'},
        {'status': 'failed', 'message': 'Incorrect current password.'},
        {
          'message': 'The given data was invalid.',
          'errors': {
            'current_passowrd': ['Current password is not correct.'],
          },
        },
      ]) {
        final stub = _StubInterceptor((_) => errorEnvelope);
        final service = AccountApiService(
          _client(_MemoryTokenStore('api-token'), stub),
        );

        await expectLater(
          service.updatePassword(
            currentPassword: 'wrong-secret',
            newPassword: 'new-secret',
          ),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'message',
              isNotEmpty,
            ),
          ),
        );
      }
    },
  );

  test('failed login bootstrap clears the newly issued token', () async {
    final tokenStore = _MemoryTokenStore();
    final stub = _StubInterceptor((request) {
      if (request.path == '/login') return {'token': 'temporary-token'};
      if (request.path == '/userdetails') return {'data': <String, dynamic>{}};
      return {'wallet_balance': 0};
    });
    final client = _client(tokenStore, stub);
    final repository = ApiAuthRepositoryImpl(
      api: AccountApiService(client),
      tokenStore: tokenStore,
    );

    await expectLater(
      repository.login('01600000000', 'password'),
      throwsA(isA<ApiException>()),
    );
    expect(tokenStore.value, isNull);
  });

  test(
    'registration remains authenticated when guest migration fails',
    () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_ThrowingLogoutRepository()),
          addressRepositoryProvider.overrideWithValue(
            _ThrowingMigrationAddressRepository(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final success = await container
          .read(authStateProvider.notifier)
          .register('Test', 'User', '01700000000', 'password123', '7008');

      final state = container.read(authStateProvider);
      expect(success, isTrue);
      expect(state.status, AuthStatus.authenticated);
      expect(state.user, isNotNull);
      expect(state.errorMessage, 'Guest migration failed.');
    },
  );

  test(
    'remote logout failure still transitions local state to guest',
    () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_ThrowingLogoutRepository()),
          tokenStoreProvider.overrideWithValue(_MemoryTokenStore('token')),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(authStateProvider.notifier);
      await notifier.checkAuthStatus();
      expect(
        container.read(authStateProvider).status,
        AuthStatus.authenticated,
      );

      await notifier.logout();

      final state = container.read(authStateProvider);
      expect(state.status, AuthStatus.guestWithAddress);
      expect(state.isLoading, isFalse);
      expect(state.errorMessage, 'Remote logout failed.');
    },
  );

  test('live provider switch selects API repository implementations', () {
    final container = ProviderContainer(
      overrides: [
        liveApiEnabledProvider.overrideWithValue(true),
        tokenStoreProvider.overrideWithValue(_MemoryTokenStore()),
        dioProvider.overrideWithValue(Dio()),
      ],
    );
    addTearDown(container.dispose);

    expect(
      container.read(addressRepositoryProvider),
      isA<ApiAddressRepositoryImpl>(),
    );
    expect(
      container.read(authRepositoryProvider),
      isA<ApiAuthRepositoryImpl>(),
    );
    expect(
      container.read(productRepositoryProvider),
      isA<ApiProductRepositoryImpl>(),
    );
    expect(
      container.read(pharmacyRepositoryProvider),
      isA<ApiPharmacyRepositoryImpl>(),
    );
    expect(
      container.read(orderRepositoryProvider),
      isA<ApiOrderRepositoryImpl>(),
    );
  });

  test(
    'address service uses corrected areas route and parses zone map',
    () async {
      final stub = _StubInterceptor((request) {
        if (request.path == '/user/areas/1') {
          return {
            'areas': [
              {'id': 2, 'name': 'Wapdarpull-Taltola', 'thana_id': 1},
            ],
          };
        }
        return {
          'zone_map': {'area_id': 2, 'zone_id': 1},
        };
      });
      final service = AddressApiService(_client(_MemoryTokenStore(), stub));

      final areas = await service.areas('1');
      final zone = await service.zoneMap('2');

      expect(areas.single.id, '2');
      expect(areas.single.parentId, '1');
      expect(zone?.zoneId, '1');
      expect(stub.requests.map((request) => request.path), [
        '/user/areas/1',
        '/user/zone_map/2',
      ]);
    },
  );

  test(
    'active address merges address details with the returned zone',
    () async {
      final tokenStore = _MemoryTokenStore('token');
      final stub = _StubInterceptor((request) {
        if (request.path == '/get_active_delivery_address') {
          return {
            'active_delivery_address': {
              'id': 10,
              'delivery_address_id': 42,
              'zone_id': 1,
            },
          };
        }
        return {
          'addresses': [
            {
              'id': 42,
              'fullName': 'Fazle Rabbi',
              'contactNumber': '01600000000',
              'division': {'id': 1, 'name': 'Dhaka'},
              'district': {'id': 1, 'name': 'Narayanganj'},
              'thana': {'id': 1, 'name': 'Fatullah'},
              'area': {'id': 1, 'name': 'Wapdarpull-Fakira'},
              'pickupPoint': 'Test pickup point',
            },
          ],
        };
      });
      final client = _client(tokenStore, stub);
      final repository = ApiAddressRepositoryImpl(
        api: AddressApiService(client),
        tokenStore: tokenStore,
      );

      final address = await repository.getActiveAddress();

      expect(address?.id, '42');
      expect(address?.zoneId, '1');
      expect(address?.pickupPoint, 'Test pickup point');
      expect(address?.isActive, isTrue);
    },
  );

  test(
    'guest address migration uses profile defaults and clears local copy',
    () async {
      SharedPreferences.setMockInitialValues({
        'saved_addresses': jsonEncode([
          {
            'id': 'guest_1',
            'fullName': '',
            'contactNumber': '',
            'division': 'Dhaka',
            'district': 'Narayanganj',
            'thana': 'Fatullah',
            'area': 'Wapdarpull-Fakira',
            'pickupPoint': 'Test pickup point',
            'isActive': true,
            'divisionId': '1',
            'districtId': '1',
            'thanaId': '1',
            'areaId': '1',
            'zoneId': '1',
          },
        ]),
      });
      final tokenStore = _MemoryTokenStore('token');
      final stub = _StubInterceptor((_) => {'success': true});
      final client = _client(tokenStore, stub);
      final repository = ApiAddressRepositoryImpl(
        api: AddressApiService(client),
        tokenStore: tokenStore,
      );

      await repository.syncGuestAddress(
        defaultName: 'Profile Name',
        defaultPhone: '01700000000',
      );

      final request = stub.requests.single;
      expect(request.path, '/user/save_guest_user_active_address');
      expect(request.data['fullName'], 'Profile Name');
      expect(request.data['contactNumber'], '01700000000');
      final saved = (await SharedPreferences.getInstance()).getString(
        'saved_addresses',
      );
      expect(jsonDecode(saved!), isEmpty);
    },
  );

  test('product repository maps prices, company, image, and RX flag', () async {
    final stub = _StubInterceptor(
      (_) => {
        'status': true,
        'data': [
          {
            'id': 1,
            'title': 'Popular Products',
            'products': [
              {
                'id': 1,
                'productName': 'Sergel',
                'genericName': 'Esomeprazole',
                'retail_max_price': 7,
                'quantity': '20 mg',
                'type': 'Capsule',
                'unit_in_pack': '10 capsules',
                'prescription_item': true,
                'product_cover_image_path': 'https://example.test/sergel.jpg',
                'company': {'name': 'Healthcare Pharmaceuticals Ltd.'},
              },
            ],
          },
        ],
      },
    );
    final catalog = CatalogApiService(_client(_MemoryTokenStore(), stub));
    final repository = ApiProductRepositoryImpl(catalog);

    final products = await repository.getPopularProducts();

    expect(products.single.name, 'Sergel');
    expect(products.single.price, 7);
    expect(products.single.requiresPrescription, isTrue);
    expect(products.single.isOtc, isFalse);
    expect(products.single.manufacturer, 'Healthcare Pharmaceuticals Ltd.');
  });

  test(
    'home banner request uses mobile placement and maps API images',
    () async {
      final stub = _StubInterceptor(
        (_) => {
          'data': [
            {
              'id': 1,
              'title': 'Fast delivery',
              'image': 'https://img/banner.jpg',
            },
          ],
        },
      );
      final catalog = CatalogApiService(_client(_MemoryTokenStore(), stub));

      final banners = await catalog.banners();

      expect(stub.requests.single.path, '/users/banners');
      expect(stub.requests.single.queryParameters, {
        'placement': 'home_top',
        'platform': 'mobile_app',
      });
      expect(banners.single.title, 'Fast delivery');
      expect(banners.single.imageUrl, 'https://img/banner.jpg');
    },
  );

  test('cart mutations use documented methods and payload keys', () async {
    final stub = _StubInterceptor((_) => {'success': true});
    final service = CommerceApiService(
      _client(_MemoryTokenStore('token'), stub),
    );

    await service.addToCart(productId: '45', quantity: 2);
    await service.updateCartItem(cartItemId: '9', quantity: 3);
    await service.removeCartItem('9');

    expect(stub.requests.map((request) => request.path), [
      '/cart',
      '/update_cart',
      '/remove_cart',
    ]);
    expect(stub.requests[0].data, {'product_id': 45, 'quantity': 2});
    expect(stub.requests[1].data['cart_item_id'], '9');
    expect(stub.requests[1].data['quantity'], 3);
    expect(stub.requests[2].data['cart_item_id'], '9');
  });

  test(
    'prescription upload uses indexed Files fields and rejects oversize',
    () async {
      final directory = await Directory.systemTemp.createTemp('mediboy-rx-');
      addTearDown(() => directory.delete(recursive: true));
      final small = File('${directory.path}/rx.png');
      await small.writeAsBytes([1, 2, 3]);
      final stub = _StubInterceptor((_) => {'success': true});
      final service = PrescriptionApiService(
        _client(_MemoryTokenStore('token'), stub),
      );

      await service.upload([small.path]);

      final form = stub.requests.single.data as FormData;
      expect(
        form.files.map((entry) => entry.key),
        contains('files[0]'),
      );
      expect(
        form.files.map((entry) => entry.key),
        contains('Files[0]'),
      );

      await service.uploadAndSelect([small.path]);

      final checkoutForm = stub.requests.last.data as FormData;
      expect(
        checkoutForm.files.map((entry) => entry.key),
        contains('files[0]'),
      );

      final large = File('${directory.path}/too-large.png');
      await large.open(mode: FileMode.write).then((file) async {
        await file.truncate(PrescriptionApiService.maxFileBytes + 1);
        await file.close();
      });
      await expectLater(
        service.upload([large.path]),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('larger than 10 MB'),
          ),
        ),
      );

      final invalidExt = File('${directory.path}/invalid.pdf');
      await invalidExt.writeAsBytes([1, 2]);
      await expectLater(
        service.upload([invalidExt.path]),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('must be JPG, JPEG, or PNG'),
          ),
        ),
      );
    },
  );

  test('upload-and-select keeps the uploaded prescription selected', () async {
    final directory = await Directory.systemTemp.createTemp('mediboy-rx-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/rx-new.png');
    await file.writeAsBytes([1, 2, 3]);
    final stub = _StubInterceptor((request) {
      if (request.path == '/uploadselectprescription') {
        return {
          'data': {
            'prescriptions': ['server-rx-new.png'],
          },
        };
      }
      if (request.path == '/prescription') {
        return {'prescriptions': <dynamic>[]};
      }
      return {'success': true};
    });
    final client = _client(_MemoryTokenStore('token'), stub);
    final container = ProviderContainer(
      overrides: [
        liveApiEnabledProvider.overrideWithValue(true),
        prescriptionApiServiceProvider.overrideWithValue(
          PrescriptionApiService(client),
        ),
      ],
    );
    addTearDown(container.dispose);

    final success = await container.read(prescriptionProvider.notifier).upload([
      file.path,
    ], select: true);

    expect(success, isTrue);
    expect(
      container.read(prescriptionProvider).selectedValues,
      contains('server-rx-new.png'),
    );
  });

  test(
    'successful upload-and-select survives a prescription refresh failure',
    () async {
      final directory = await Directory.systemTemp.createTemp('mediboy-rx-');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/rx-refresh.png');
      await file.writeAsBytes([1, 2, 3]);
      final stub = _StubInterceptor((request) {
        if (request.path == '/uploadselectprescription') {
          return {
            'data': {
              'prescriptions': ['server-rx-refresh.png'],
            },
          };
        }
        if (request.path == '/prescription') {
          return DioException(
            requestOptions: request,
            response: Response(
              requestOptions: request,
              statusCode: 500,
              data: {'message': 'Refresh unavailable'},
            ),
          );
        }
        return {'success': true};
      });
      final client = _client(_MemoryTokenStore('token'), stub);
      final container = ProviderContainer(
        overrides: [
          liveApiEnabledProvider.overrideWithValue(true),
          prescriptionApiServiceProvider.overrideWithValue(
            PrescriptionApiService(client),
          ),
        ],
      );
      addTearDown(container.dispose);

      final success = await container
          .read(prescriptionProvider.notifier)
          .upload([file.path], select: true);

      expect(success, isTrue);
      expect(
        container.read(prescriptionProvider).selectedValues,
        contains('server-rx-refresh.png'),
      );
    },
  );

  test('order payload enforces home delivery fields and exact API keys', () {
    const product = OrderProductInput(
      productId: '1',
      quantity: 2,
      requiresPrescription: false,
    );
    expect(
      () => const PlaceOrderRequest(
        pharmacyId: '1',
        pickupType: 'home_delivery',
        products: [product],
        paymentMethod: 'cod',
      ).toJson(),
      throwsA(isA<ApiException>()),
    );

    final payload = const PlaceOrderRequest(
      pharmacyId: '1',
      pickupType: 'home_delivery',
      products: [product],
      paymentMethod: 'cod',
      priority: 'standard',
      deliveryFeeEstimateMapId: '3',
      deliveryTo: 'Test User',
      deliveryAddress: 'Test Address',
      deliveryContact: '01700000000',
      pickZoneId: '1',
      dropZoneId: '2',
    ).toJson();

    expect(payload['order_product'], [
      {'product_id': 1, 'quantity': 2},
    ]);
    expect(payload['delivery_fee_est_map_id'], 3);
    expect(payload['deliveryTo'], 'Test User');
    expect(payload['pick_zone_id'], 1);
    expect(payload['drop_zone_id'], 2);
  });

  test('order payload blocks RX items without a prescription', () {
    expect(
      () => const PlaceOrderRequest(
        pharmacyId: '1',
        pickupType: 'store_pickup',
        products: [
          OrderProductInput(
            productId: '1',
            quantity: 1,
            requiresPrescription: true,
          ),
        ],
        paymentMethod: 'cod',
      ).toJson(),
      throwsA(isA<ApiException>()),
    );
  });

  test('order payload blocks products with unknown RX status', () {
    expect(
      () => const PlaceOrderRequest(
        pharmacyId: '1',
        pickupType: 'store_pickup',
        products: [
          OrderProductInput(
            productId: '1',
            quantity: 1,
            requiresPrescription: null,
          ),
        ],
        paymentMethod: 'cod',
      ).toJson(),
      throwsA(isA<ApiException>()),
    );
  });

  test('strict RX parsing preserves malformed values as unknown', () {
    expect(strictBoolValue(true), isTrue);
    expect(strictBoolValue('0'), isFalse);
    expect(strictBoolValue('not-a-boolean'), isNull);
    expect(strictBoolValue(2), isNull);
  });

  test('checkout rejects an empty item-availability result', () async {
    final stub = _StubInterceptor((request) {
      if (request.path == '/user/service_pharmacies') {
        return {
          'pharmacies': [
            {'id': 1, 'name': 'Service Pharmacy', 'zone_id': 9},
          ],
        };
      }
      if (request.path == '/user/item_available_pharmacies') {
        return {'pharmacies': <dynamic>[]};
      }
      return {'success': true};
    });
    final client = _client(_MemoryTokenStore('token'), stub);
    final container = ProviderContainer(
      overrides: [
        catalogApiServiceProvider.overrideWithValue(CatalogApiService(client)),
        commerceApiServiceProvider.overrideWithValue(
          CommerceApiService(client),
        ),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(checkoutProvider, (_, __) {});
    addTearDown(subscription.close);

    await container.read(checkoutProvider.notifier).initialize(
      _checkoutAddress,
      [_checkoutItem],
    );

    final state = container.read(checkoutProvider);
    expect(state.pharmacies, isEmpty);
    expect(state.error, contains('No pharmacy has every cart item'));
  });

  test('checkout carries service-pharmacy zone into delivery quote', () async {
    final stub = _StubInterceptor((request) {
      if (request.path == '/user/service_pharmacies') {
        return {
          'pharmacies': [
            {'id': 1, 'pharmacyName': 'Service Pharmacy'},
          ],
        };
      }
      if (request.path == '/user/item_available_pharmacies') {
        return {
          'pharmacies': [
            {
              'id': 1,
              'pharmacyName': 'Service Pharmacy',
              'pharmacy_zone_map': {'zone_id': 9},
              'pharmacy_total': 100,
            },
          ],
        };
      }
      if (request.path == '/user/current_wallet') {
        return {'wallet_balance': 0};
      }
      if (request.path == '/user/wallet_rule') {
        return {'wallet_rule': _walletRulesJson};
      }
      if (request.path == '/user/delivery_fee_zone_to_zone') {
        return {
          'delivery_fee': {
            'id': 12,
            'fee': 40,
            'pick_zone_id': request.data['pick_zone_id'],
          },
        };
      }
      return {'success': true};
    });
    final client = _client(_MemoryTokenStore('token'), stub);
    final container = ProviderContainer(
      overrides: [
        catalogApiServiceProvider.overrideWithValue(CatalogApiService(client)),
        commerceApiServiceProvider.overrideWithValue(
          CommerceApiService(client),
        ),
        accountApiServiceProvider.overrideWithValue(AccountApiService(client)),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(checkoutProvider, (_, __) {});
    addTearDown(subscription.close);

    await container.read(checkoutProvider.notifier).initialize(
      _checkoutAddress,
      [_checkoutItem],
    );

    final quoteRequest = stub.requests.singleWhere(
      (request) => request.path == '/user/delivery_fee_zone_to_zone',
    );
    expect(quoteRequest.data['pick_zone_id'], 9);
    expect(container.read(checkoutProvider).quote?.estimateId, '12');
  });

  test(
    'checkout reinitialization clears an invalidated quote loader',
    () async {
      final pendingQuote = Completer<Object?>();
      var quoteRequests = 0;
      final stub = _AsyncStubInterceptor((request) async {
        if (request.path == '/user/service_pharmacies' ||
            request.path == '/user/item_available_pharmacies') {
          return {
            'pharmacies': [
              {'id': 1, 'name': 'One', 'zone_id': 11, 'pharmacy_total': 100},
              {'id': 2, 'name': 'Two', 'zone_id': 22, 'pharmacy_total': 100},
            ],
          };
        }
        if (request.path == '/user/current_wallet') {
          return {'wallet_balance': 0};
        }
        if (request.path == '/user/wallet_rule') {
          return {'wallet_rule': _walletRulesJson};
        }
        if (request.path == '/user/delivery_fee_zone_to_zone') {
          quoteRequests++;
          if (quoteRequests == 2) return pendingQuote.future;
          return {
            'delivery_fee': {
              'id': 90 + quoteRequests,
              'fee': 20,
              'pick_zone_id': request.data['pick_zone_id'],
            },
          };
        }
        return {'success': true};
      });
      final client = _client(_MemoryTokenStore('token'), stub);
      final container = ProviderContainer(
        overrides: [
          catalogApiServiceProvider.overrideWithValue(
            CatalogApiService(client),
          ),
          commerceApiServiceProvider.overrideWithValue(
            CommerceApiService(client),
          ),
          accountApiServiceProvider.overrideWithValue(
            AccountApiService(client),
          ),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(checkoutProvider, (_, __) {});
      addTearDown(subscription.close);
      final notifier = container.read(checkoutProvider.notifier);

      await notifier.initialize(_checkoutAddress, [_checkoutItem]);
      final quoteFuture = notifier.selectPharmacy(
        container.read(checkoutProvider).pharmacies.first,
        _checkoutAddress,
        [_checkoutItem],
        'express',
      );
      await Future<void>.delayed(Duration.zero);
      expect(container.read(checkoutProvider).isQuoting, isTrue);

      await notifier.initialize(_checkoutAddress, [_checkoutItem]);
      expect(container.read(checkoutProvider).isQuoting, isFalse);

      pendingQuote.complete({
        'delivery_fee': {'id': 99, 'fee': 20, 'pick_zone_id': 11},
      });
      await quoteFuture;
    },
  );

  test('checkout discards stale delivery quote responses', () async {
    final firstQuote = Completer<Object?>();
    final secondQuote = Completer<Object?>();
    var quoteRequests = 0;
    final stub = _AsyncStubInterceptor((request) async {
      if (request.path == '/user/service_pharmacies') {
        return {
          'pharmacies': [
            {'id': 1, 'name': 'One', 'zone_id': 11, 'pharmacy_total': 100},
            {'id': 2, 'name': 'Two', 'zone_id': 22, 'pharmacy_total': 100},
          ],
        };
      }
      if (request.path == '/user/item_available_pharmacies') {
        return {
          'pharmacies': [
            {'id': 1, 'name': 'One', 'zone_id': 11, 'pharmacy_total': 100},
            {'id': 2, 'name': 'Two', 'zone_id': 22, 'pharmacy_total': 100},
          ],
        };
      }
      if (request.path == '/user/current_wallet') return {'wallet_balance': 0};
      if (request.path == '/user/wallet_rule') {
        return {'wallet_rule': _walletRulesJson};
      }
      if (request.path == '/user/delivery_fee_zone_to_zone') {
        quoteRequests++;
        if (quoteRequests == 1) {
          return {
            'delivery_fee': {
              'id': 100,
              'fee': 30,
              'pick_zone_id': request.data['pick_zone_id'],
            },
          };
        }
        return request.data['pharmacy_id'] == 1
            ? firstQuote.future
            : secondQuote.future;
      }
      return {'success': true};
    });
    final client = _client(_MemoryTokenStore('token'), stub);
    final container = ProviderContainer(
      overrides: [
        catalogApiServiceProvider.overrideWithValue(CatalogApiService(client)),
        commerceApiServiceProvider.overrideWithValue(
          CommerceApiService(client),
        ),
        accountApiServiceProvider.overrideWithValue(AccountApiService(client)),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(checkoutProvider, (_, __) {});
    addTearDown(subscription.close);
    final notifier = container.read(checkoutProvider.notifier);
    await notifier.initialize(_checkoutAddress, [_checkoutItem]);
    final pharmacies = container.read(checkoutProvider).pharmacies;

    final oldRequest = notifier.selectPharmacy(
      pharmacies.first,
      _checkoutAddress,
      [_checkoutItem],
      'express',
    );
    await Future<void>.delayed(Duration.zero);
    final newRequest = notifier.selectPharmacy(
      pharmacies.last,
      _checkoutAddress,
      [_checkoutItem],
      'standard',
    );
    await Future<void>.delayed(Duration.zero);
    secondQuote.complete({
      'delivery_fee': {'id': 202, 'fee': 40, 'pick_zone_id': 22},
    });
    await newRequest;
    firstQuote.complete({
      'delivery_fee': {'id': 101, 'fee': 30, 'pick_zone_id': 11},
    });
    await oldRequest;

    final state = container.read(checkoutProvider);
    expect(state.selectedPharmacy?.id, '2');
    expect(state.quote?.estimateId, '202');
    expect(state.quote?.priority, 'standard');
  });

  test('checkout discards stale initialization responses', () async {
    final oldServiceResponse = Completer<Object?>();
    final stub = _AsyncStubInterceptor((request) async {
      if (request.path == '/user/service_pharmacies') {
        if (request.data['zone_id'] == '5') return oldServiceResponse.future;
        return {
          'pharmacies': [
            {'id': 2, 'name': 'New Pharmacy', 'zone_id': 22},
          ],
        };
      }
      if (request.path == '/user/item_available_pharmacies') {
        final id = (request.data['pharmacy_ids'] as List).first;
        return {
          'pharmacies': [
            {
              'id': id,
              'name': 'Pharmacy $id',
              'zone_id': id == 1 ? 11 : 22,
              'pharmacy_total': 100,
            },
          ],
        };
      }
      if (request.path == '/user/current_wallet') return {'wallet_balance': 0};
      if (request.path == '/user/wallet_rule') {
        return {'wallet_rule': _walletRulesJson};
      }
      if (request.path == '/user/delivery_fee_zone_to_zone') {
        return {
          'delivery_fee': {
            'id': 202,
            'fee': 40,
            'pick_zone_id': request.data['pick_zone_id'],
          },
        };
      }
      return {'success': true};
    });
    final client = _client(_MemoryTokenStore('token'), stub);
    final container = ProviderContainer(
      overrides: [
        catalogApiServiceProvider.overrideWithValue(CatalogApiService(client)),
        commerceApiServiceProvider.overrideWithValue(
          CommerceApiService(client),
        ),
        accountApiServiceProvider.overrideWithValue(AccountApiService(client)),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(checkoutProvider, (_, __) {});
    addTearDown(subscription.close);
    final notifier = container.read(checkoutProvider.notifier);

    final oldInitialization = notifier.initialize(_checkoutAddress, [
      _checkoutItem,
    ]);
    await Future<void>.delayed(Duration.zero);
    await notifier.initialize(_checkoutAddressTwo, [_checkoutItem]);
    oldServiceResponse.complete({
      'pharmacies': [
        {'id': 1, 'name': 'Old Pharmacy', 'zone_id': 11},
      ],
    });
    await oldInitialization;

    final state = container.read(checkoutProvider);
    expect(state.selectedPharmacy?.id, '2');
    expect(state.quote?.estimateId, '202');
    expect(state.quote?.dropZoneId, '6');
  });

  test(
    'cancellation sends server ID for pending and confirmed orders',
    () async {
      for (final status in ['pending', 'confirmed']) {
        final stub = _StubInterceptor((request) {
          if (request.path == '/my_orders') {
            return {
              'orders': {
                'data': [_orderJson(status: status)],
              },
            };
          }
          return {'success': true};
        });
        final repository = ApiOrderRepositoryImpl(
          commerce: CommerceApiService(
            _client(_MemoryTokenStore('token'), stub),
          ),
        );

        await repository.cancelOrder('654677');

        expect(stub.requests.last.path, '/cancel_order');
        expect(stub.requests.last.data['order_id'], '26');
      }
    },
  );

  test('order details map web summary, delivery, and payment fields', () async {
    final stub = _StubInterceptor((request) {
      if (request.path == '/my_orders') {
        return {
          'orders': {
            'data': [
              {
                ..._orderJson(status: 'confirmed'),
                'pickup_type': 'home_delivery',
                'mrp_total': '250.00',
                'offer_total': '25.00',
                'delivery_fee': '30.00',
                'required_prepaid': true,
                'prepaid_amount': '50.00',
                'delivery_code': '7788',
                'assigned_delivery_person': {'name': 'Rider One'},
                'delivery_to': {
                  'deliveryTo': 'Test User',
                  'deliveryContact': '01700000000',
                  'deliveryAddress': 'Test Address',
                },
              },
            ],
          },
        };
      }
      return {'success': true};
    });
    final repository = ApiOrderRepositoryImpl(
      commerce: CommerceApiService(_client(_MemoryTokenStore('token'), stub)),
    );

    final order = await repository.getOrderByNumber('654677');

    expect(order, isNotNull);
    expect(order!.deliveryMethod, 'Home Delivery');
    expect(order.deliveryMethodRaw, 'home_delivery');
    expect(order.deliveryContact, '01700000000');
    expect(order.assignedDeliveryPerson, 'Rider One');
    expect(order.mrpTotal, 250);
    expect(order.offerTotal, 25);
    expect(order.deliveryFee, 30);
    expect(order.requiredPrepaid, isTrue);
    expect(order.prepaidAmount, 50);
    expect(order.prepaidBalance, 0);
    expect(order.deliveryCode, '7788');
    expect(order.resolvedPaidAmount, 50);
    expect(order.resolvedDueAmount, 50);
  });

  test('order details parse order_payments into payment history', () async {
    final stub = _StubInterceptor((request) {
      if (request.path == '/my_orders') {
        return {
          'orders': {
            'data': [
              {
                ..._orderJson(status: 'pending'),
                'orderNo': '57',
                'grand_total': '384.45',
                'order_payments': [
                  {
                    'id': 11,
                    'amount': '50.00',
                    'payment_method': 'bKash',
                    'status': 'pending',
                    'created_at': '2026-11-09T11:10:00.000000Z',
                  },
                  {
                    'id': 12,
                    'amount': '20.00',
                    'payment_method': 'wallet',
                    'status': 'paid',
                    'created_at': '2026-11-09T11:15:00.000000Z',
                  },
                ],
              },
            ],
          },
        };
      }
      return {'success': true};
    });
    final repository = ApiOrderRepositoryImpl(
      commerce: CommerceApiService(_client(_MemoryTokenStore('token'), stub)),
    );

    final order = await repository.getOrderByNumber('57');

    expect(order, isNotNull);
    expect(order!.resolvedPaidAmount, 20.0);
    expect(order.payments, hasLength(2));
    expect(order.resolvedPayments, hasLength(1));
    expect(order.resolvedPayments.first.id, '12');
    expect(order.resolvedPayments.first.amount, 20.0);
    expect(order.resolvedPayments.first.method, 'wallet');
    expect(order.resolvedPayments.first.status, 'Paid');
    expect(order.resolvedPayments.first.date, '2026-11-09T11:15:00.000000Z');
  });

  test('order payment method and status variants are normalized', () async {
    Future<OrderModel> load(String method, String paymentStatus) async {
      final stub = _StubInterceptor(
        (_) => {
          'orders': {
            'data': [
              {
                ..._orderJson(status: 'confirmed'),
                'payment_method': method,
                'payment_status': paymentStatus,
              },
            ],
          },
        },
      );
      final repository = ApiOrderRepositoryImpl(
        commerce: CommerceApiService(_client(_MemoryTokenStore('token'), stub)),
      );
      return (await repository.getOrderByNumber('654677'))!;
    }

    expect(
      (await load('bank-transfer', 'partial paid')).paymentMethod,
      PaymentMethod.bankTransfer,
    );
    expect(
      (await load('bank-transfer', 'partial paid')).paymentStatus,
      PaymentStatus.partial,
    );
    expect(
      (await load('prepaid', 'chargeback')).paymentMethod,
      PaymentMethod.prepaid,
    );
    expect(
      (await load('cash on delivery', 'canceled')).paymentMethod,
      PaymentMethod.cashOnDelivery,
    );
    expect(
      (await load('cash on delivery', 'canceled')).paymentStatus,
      PaymentStatus.cancelled,
    );
    expect((await load('cash', 'pending')).paymentMethodDisplay, 'cash');
    expect((await load('Cash', 'pending')).paymentMethodDisplay, 'Cash');
    expect((await load('cod', 'pending')).paymentMethodDisplay, 'cod');
    expect((await load('online', 'paid')).paymentMethodDisplay, 'online');
    expect((await load('bKash', 'paid')).paymentMethodDisplay, 'bKash');
  });

  test('parses pre_paid_amount, discount_delivery_fee and sums paid order_payments', () async {
    final stub = _StubInterceptor(
      (_) => {
        'orders': {
          'data': [
            {
              ..._orderJson(status: 'confirmed'),
              'discount_delivery_fee': '60.00',
              'pre_paid_amount': '40.00',
              'grand_total': '124.89',
              'order_payments': [
                {'amount': '30.00', 'status': 'paid'},
                {'amount': '10.00', 'status': 'pending'},
                {'amount': '10.00', 'status': 'paid'},
              ],
            },
          ],
        },
      },
    );
    final repository = ApiOrderRepositoryImpl(
      commerce: CommerceApiService(_client(_MemoryTokenStore('token'), stub)),
    );
    final order = (await repository.getOrderByNumber('654677'))!;
    expect(order.deliveryFee, 60.00);
    expect(order.prepaidAmount, 40.00);
    expect(order.resolvedPaidAmount, 40.00);
    expect(order.resolvedDueAmount, 84.89);
  });

  test('non-pending and unknown order statuses cannot be cancelled', () async {
    Future<void> verify(String status) async {
      final stub = _StubInterceptor(
        (_) => {
          'orders': {
            'data': [_orderJson(status: status)],
          },
        },
      );
      final repository = ApiOrderRepositoryImpl(
        commerce: CommerceApiService(_client(_MemoryTokenStore('token'), stub)),
      );
      await expectLater(
        repository.cancelOrder('654677'),
        throwsA(isA<ApiException>()),
      );
      expect(stub.requests, hasLength(1));
    }

    await verify('processing');
    await verify('unexpected_status');
  });
}

Map<String, dynamic> _orderJson({required String status}) => {
  'id': 26,
  'orderNo': '654677',
  'status': status,
  'payment_status': 'pending',
  'payment_method': 'cod',
  'grand_total': '100.00',
  'created_at': '2026-10-30T09:31:02Z',
  'pharmacy': {'id': 1, 'pharmacyName': 'Roni Pharmacy'},
  'delivery_to': {'deliveryTo': 'Test User', 'deliveryAddress': 'Test Address'},
  'order_items': <dynamic>[],
};

const _checkoutAddress = AddressModel(
  id: 'address-1',
  fullName: 'Test User',
  contactNumber: '01700000000',
  division: 'Dhaka',
  district: 'Dhaka',
  thana: 'Test Thana',
  area: 'Test Area',
  pickupPoint: 'Test Road',
  zoneId: '5',
);

const _checkoutAddressTwo = AddressModel(
  id: 'address-2',
  fullName: 'Test User',
  contactNumber: '01700000000',
  division: 'Dhaka',
  district: 'Dhaka',
  thana: 'Other Thana',
  area: 'Other Area',
  pickupPoint: 'Other Road',
  zoneId: '6',
);

const _checkoutItem = OrderItemModel(
  product: ProductModel(
    id: '10',
    name: 'Test Product',
    strength: '10 mg',
    form: 'Tablet',
    packSize: '10',
    genericName: 'Test',
    manufacturer: 'Test',
    price: 10,
    mrp: 10,
    description: 'Test',
    requiresPrescription: false,
  ),
  quantity: 1,
  unitPrice: 10,
);

ApiClient _client(TokenStore tokenStore, Interceptor interceptor) {
  final dio = Dio();
  final client = ApiClient(dio: dio, tokenStore: tokenStore);
  dio.interceptors.add(interceptor);
  return client;
}

class _MemoryTokenStore implements TokenStore {
  String? value;

  _MemoryTokenStore([this.value]);

  @override
  Future<void> clear() async => value = null;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async => value = token;
}

class _StubInterceptor extends Interceptor {
  final Object? Function(RequestOptions request) responder;
  final List<RequestOptions> requests = [];

  _StubInterceptor(this.responder);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    requests.add(options);
    handler.resolve(
      Response<dynamic>(
        requestOptions: options,
        statusCode: 200,
        data: responder(options),
      ),
    );
  }
}

class _AsyncStubInterceptor extends Interceptor {
  final Future<Object?> Function(RequestOptions request) responder;
  final List<RequestOptions> requests = [];

  _AsyncStubInterceptor(this.responder);

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    requests.add(options);
    handler.resolve(
      Response<dynamic>(
        requestOptions: options,
        statusCode: 200,
        data: await responder(options),
      ),
    );
  }
}

class _StatusAdapter implements HttpClientAdapter {
  final int statusCode;

  _StatusAdapter(this.statusCode);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    '{"message":"Unauthorized"}',
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

class _ThrowingLogoutRepository implements AuthRepository {
  static const user = UserModel(
    id: '6',
    firstName: 'Fazle',
    lastName: 'Rabbi',
    phone: '01600000000',
  );

  @override
  Future<UserModel?> getCurrentUser() async => user;

  @override
  Future<UserModel> login(String phone, String password) async => user;

  @override
  Future<void> logout() => throw const ApiException('Remote logout failed.');

  @override
  Future<UserModel> register(
    String firstName,
    String lastName,
    String phone,
    String password,
    String otp, {
    String? referralId,
  }) async => user;

  @override
  Future<void> sendRegistrationOtp(String phone) async {}

  @override
  Future<void> sendPasswordResetOtp(String phone) async {}

  @override
  Future<void> verifyPasswordResetOtp(String phone, String otp) async {}

  @override
  Future<void> resetPassword(String phone, String password, String otp) async {}

  @override
  Future<UserModel> updateProfile(UserModel updatedUser) async => updatedUser;
}

class _ThrowingMigrationAddressRepository implements AddressRepository {
  @override
  Future<void> syncGuestAddress({
    required String defaultName,
    required String defaultPhone,
  }) => throw const ApiException('Guest migration failed.');

  @override
  Future<void> deleteAddress(String addressId) async {}

  @override
  Future<AddressModel?> getActiveAddress() async => null;

  @override
  Future<List<LocationItem>> getAreas(String thanaId) async => const [];

  @override
  Future<List<LocationItem>> getDistricts(String divisionId) async => const [];

  @override
  Future<List<LocationItem>> getDivisions() async => const [];

  @override
  Future<List<AddressModel>> getSavedAddresses() async => const [];

  @override
  Future<List<LocationItem>> getThanas(String districtId) async => const [];

  @override
  Future<String?> getZoneIdForArea(String areaId) async => null;

  @override
  Future<void> saveAddress(AddressModel address) async {}

  @override
  Future<void> setActiveAddress(String addressId) async {}
}
