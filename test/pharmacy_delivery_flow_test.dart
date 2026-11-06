import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/core/network/api_client.dart';
import 'package:mediboy/core/network/token_store.dart';
import 'package:mediboy/features/cart/data/commerce_api_service.dart';
import 'package:mediboy/features/cart/presentation/providers/checkout_provider.dart';

void main() {
  group('API #36 item_available_pharmacies and API #37 delivery_fee_zone_to_zone', () {
    late Dio dio;
    late ApiClient client;
    late CommerceApiService service;
    late List<Map<String, dynamic>> capturedRequests;

    setUp(() {
      dio = Dio();
      capturedRequests = [];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            capturedRequests.add({
              'path': options.path,
              'data': options.data,
            });
            if (options.path == '/user/item_available_pharmacies') {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'pharmacies': [
                      {
                        'id': 1,
                        'name': 'Pharmacy 1',
                        'zone_id': 101,
                        'pharmacy_total': 70.0,
                      },
                    ],
                  },
                ),
              );
              return;
            }
            if (options.path == '/user/delivery_fee_zone_to_zone') {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'delivery_fee': {
                      'id': 55,
                      'fee': 45.0,
                      'pick_zone_id': 101,
                      'drop_zone_id': 202,
                    },
                  },
                ),
              );
              return;
            }
            handler.next(options);
          },
        ),
      );
      client = ApiClient(dio: dio, tokenStore: _FakeTokenStore('test-token'));
      service = CommerceApiService(client);
    });

    test('API #36 sends integer IDs, enum pickup_type, and integer order_product', () async {
      final result = await service.availablePharmacies(
        pharmacyIds: ['1', '2', '3'],
        pickupType: 'pickup',
        products: const [
          OrderProductInput(
            productId: '10',
            quantity: 2,
            requiresPrescription: false,
          ),
        ],
      );

      expect(result, isNotEmpty);
      expect(capturedRequests, hasLength(1));
      final req = capturedRequests.first;
      expect(req['path'], '/user/item_available_pharmacies');

      final data = req['data'] as Map<String, dynamic>;
      // 1. pharmacy_ids are integer IDs
      expect(data['pharmacy_ids'], equals([1, 2, 3]));
      expect(data['pharmacy_ids'].first, isA<int>());

      // 2. pickup_type is 'pickup'
      expect(data['pickup_type'], 'pickup');

      // 3. order_product mapping
      final products = data['order_product'] as List;
      expect(products, hasLength(1));
      final firstProduct = products.first as Map<String, dynamic>;
      expect(firstProduct['product_id'], 10);
      expect(firstProduct['product_id'], isA<int>());
      expect(firstProduct['quantity'], 2);
      expect(firstProduct['quantity'], isA<int>());
    });

    test('API #36 normalizes self_pickup to pickup and home_delivery stays home_delivery', () async {
      await service.availablePharmacies(
        pharmacyIds: ['5'],
        pickupType: 'self_pickup',
        products: const [
          OrderProductInput(
            productId: '99',
            quantity: 1,
            requiresPrescription: false,
          ),
        ],
      );
      expect(capturedRequests.last['data']['pickup_type'], 'pickup');

      await service.availablePharmacies(
        pharmacyIds: ['5'],
        pickupType: 'home_delivery',
        products: const [
          OrderProductInput(
            productId: '99',
            quantity: 1,
            requiresPrescription: false,
          ),
        ],
      );
      expect(capturedRequests.last['data']['pickup_type'], 'home_delivery');
    });

    test('API #36 skips request and returns empty when pharmacyIds list is empty', () async {
      final result = await service.availablePharmacies(
        pharmacyIds: const [],
        pickupType: 'home_delivery',
        products: const [
          OrderProductInput(
            productId: '99',
            quantity: 1,
            requiresPrescription: false,
          ),
        ],
      );
      expect(result, isEmpty);
      expect(capturedRequests, isEmpty);
    });

    test('API #37 sends pharmacy_id, pick_zone_id, drop_zone_id, and order_product', () async {
      final res = await service.deliveryFee(
        pharmacyId: '1',
        pickZoneId: '101',
        dropZoneId: '202',
        products: const [
          OrderProductInput(
            productId: '10',
            quantity: 2,
            requiresPrescription: false,
          ),
        ],
      );

      expect(res, isNotEmpty);
      expect(capturedRequests, hasLength(1));
      final req = capturedRequests.first;
      expect(req['path'], '/user/delivery_fee_zone_to_zone');

      final data = req['data'] as Map<String, dynamic>;
      expect(data['pharmacy_id'], 1);
      expect(data['pick_zone_id'], 101);
      expect(data['drop_zone_id'], 202);
      final products = data['order_product'] as List;
      expect(products.first['product_id'], 10);
      expect(products.first['quantity'], 2);
    });

    test('parseDeliveryServiceFees correctly extracts Standard and Express service_type_fees', () {
      final apiResponse = {
        'delivery_fee': {
          'id': 1,
          'pick_zone_id': 1,
          'drop_zone_id': 1,
          'service_type_fees': [
            {
              'id': 1,
              'delivery_fee_map_id': 1,
              'service_type': 'standard',
              'delivery_charge': 59.98,
              'est_delivery_time': '2-3hr',
            },
            {
              'id': 2,
              'delivery_fee_map_id': 1,
              'service_type': 'express',
              'delivery_charge': 69.98,
              'est_delivery_time': '1-2hr',
            },
          ],
        },
      };

      final fees = parseDeliveryServiceFees(apiResponse);
      expect(fees, hasLength(2));

      final standard = fees.firstWhere((f) => f.serviceType == 'standard');
      expect(standard.id, '1');
      expect(standard.deliveryCharge, 59.98);
      expect(standard.estDeliveryTime, '2-3hr');

      final express = fees.firstWhere((f) => f.serviceType == 'express');
      expect(express.id, '2');
      expect(express.deliveryCharge, 69.98);
      expect(express.estDeliveryTime, '1-2hr');
    });

    test('parseDeliveryServiceFees falls back safely to flat fee when service_type_fees is not present', () {
      final legacyResponse = {
        'delivery_fee': {
          'id': 88,
          'fee': 40.0,
          'pick_zone_id': 1,
          'drop_zone_id': 1,
        },
      };

      final fees = parseDeliveryServiceFees(legacyResponse);
      expect(fees, hasLength(1));
      expect(fees.first.serviceType, 'standard');
      expect(fees.first.deliveryCharge, 40.0);
    });
  });
}

class _FakeTokenStore implements TokenStore {
  final String? _token;
  _FakeTokenStore(this._token);

  @override
  Future<void> clear() async {}

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async {}
}

