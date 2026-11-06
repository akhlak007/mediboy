import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mediboy/core/network/token_store.dart';
import 'package:mediboy/core/providers/repository_providers.dart';
import 'package:mediboy/features/address/data/api_address_repository_impl.dart';
import 'package:mediboy/features/auth/data/api_auth_repository_impl.dart';
import 'package:mediboy/features/orders/data/api_order_repository_impl.dart';
import 'package:mediboy/features/pharmacy/data/api_pharmacy_repository_impl.dart';
import 'package:mediboy/features/prescriptions/presentation/providers/prescription_provider.dart';
import 'package:mediboy/features/product/data/mock_product_repository_impl.dart';
import 'package:mediboy/features/product/data/api_product_repository_impl.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('production repositories use the approved live API implementations', () {
    final container = ProviderContainer(
      overrides: [liveApiEnabledProvider.overrideWithValue(true)],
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
      container.read(mockProductRepositoryProvider),
      isA<MockProductRepositoryImpl>(),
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

  test('prescription provider starts without local dummy records', () {
    final container = ProviderContainer(
      overrides: [tokenStoreProvider.overrideWithValue(const NoTokenStore())],
    );
    addTearDown(container.dispose);

    expect(container.read(prescriptionProvider).items, isEmpty);
    expect(container.read(prescriptionProvider).selectedValues, isEmpty);
  });
}
