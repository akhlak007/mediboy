import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';

import '../network/api_client.dart';
import '../network/token_store.dart';

import '../../features/address/data/address_api_service.dart';
import '../../features/address/data/api_address_repository_impl.dart';
import '../../features/address/domain/repositories/address_repository.dart';

import '../../features/auth/data/account_api_service.dart';
import '../../features/auth/data/api_auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';

import '../../features/cart/data/commerce_api_service.dart';
import '../../features/prescriptions/data/prescription_api_service.dart';

import '../../features/orders/data/api_order_repository_impl.dart';
import '../../features/orders/domain/repositories/order_repository.dart';

import '../../features/pharmacy/data/mock_pharmacy_repository_impl.dart';
import '../../features/pharmacy/data/api_pharmacy_repository_impl.dart';
import '../../features/pharmacy/domain/repositories/pharmacy_repository.dart';

import '../../features/product/data/catalog_api_service.dart';
import '../../features/product/data/api_product_repository_impl.dart';
import '../../features/product/data/mock_product_repository_impl.dart';
import '../../features/product/domain/models/product_model.dart';
import '../../features/product/domain/models/product_section_model.dart';
import '../../features/product/domain/repositories/product_repository.dart';

/// Legacy compatibility flag retained for test overrides.
/// Production repositories use the approved live Mediboy API integrations.
final liveApiEnabledProvider = Provider<bool>((ref) => true);

/// Increment to force zone-dependent home data to reload after address changes.
final homeDataRevisionProvider = StateProvider<int>((ref) => 0);
final sessionExpiryProvider = StateProvider<int>((ref) => 0);

final tokenStoreProvider = Provider<TokenStore>((ref) {
  return const SecureTokenStore();
});

final dioProvider = Provider<Dio>((ref) => Dio());

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    dio: ref.watch(dioProvider),
    tokenStore: ref.watch(tokenStoreProvider),
    onUnauthorized: () {
      ref.read(sessionExpiryProvider.notifier).state++;
    },
  );
});

final accountApiServiceProvider = Provider<AccountApiService>((ref) {
  return AccountApiService(ref.watch(apiClientProvider));
});

final addressApiServiceProvider = Provider<AddressApiService>((ref) {
  return AddressApiService(ref.watch(apiClientProvider));
});

final catalogApiServiceProvider = Provider<CatalogApiService>((ref) {
  return CatalogApiService(ref.watch(apiClientProvider));
});

final publicApiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(dio: Dio(), tokenStore: const NoTokenStore());
});

final publicCatalogApiServiceProvider = Provider<CatalogApiService>((ref) {
  return CatalogApiService(ref.watch(publicApiClientProvider));
});

final publicAddressApiServiceProvider = Provider<AddressApiService>((ref) {
  return AddressApiService(ref.watch(publicApiClientProvider));
});

final homeBannersProvider = FutureProvider<List<BannerData>>((ref) async {
  return ref.watch(publicCatalogApiServiceProvider).banners();
});

final commerceApiServiceProvider = Provider<CommerceApiService>((ref) {
  return CommerceApiService(ref.watch(apiClientProvider));
});

final prescriptionApiServiceProvider = Provider<PrescriptionApiService>((ref) {
  return PrescriptionApiService(ref.watch(apiClientProvider));
});

final addressRepositoryProvider = Provider<AddressRepository>((ref) {
  return ApiAddressRepositoryImpl(
    api: ref.watch(addressApiServiceProvider),
    tokenStore: ref.watch(tokenStoreProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return ApiAuthRepositoryImpl(
    api: ref.watch(accountApiServiceProvider),
    tokenStore: ref.watch(tokenStoreProvider),
  );
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ref.watch(apiProductRepositoryProvider);
});

final pharmacyRepositoryProvider = Provider<PharmacyRepository>((ref) {
  return ApiPharmacyRepositoryImpl(
    api: ref.watch(publicCatalogApiServiceProvider),
    addressRepository: ref.watch(addressRepositoryProvider),
    locationApi: ref.watch(publicAddressApiServiceProvider),
  );
});

final mockProductRepositoryProvider = Provider<ProductRepository>((ref) {
  return MockProductRepositoryImpl();
});

final apiProductRepositoryProvider = Provider<ProductRepository>((ref) {
  return ApiProductRepositoryImpl(ref.watch(publicCatalogApiServiceProvider));
});

final mockPharmacyRepositoryProvider = Provider<PharmacyRepository>((ref) {
  return MockPharmacyRepositoryImpl();
});

final homeApiPharmacyRepositoryProvider = Provider<PharmacyRepository>((ref) {
  return ApiPharmacyRepositoryImpl(
    api: ref.watch(publicCatalogApiServiceProvider),
    addressRepository: ref.watch(addressRepositoryProvider),
    locationApi: ref.watch(publicAddressApiServiceProvider),
  );
});

final homeProductSectionsProvider = FutureProvider<List<ProductSectionModel>>((
  ref,
) async {
  return ref.watch(apiProductRepositoryProvider).getHomeSections();
});

final homePharmaciesProvider = FutureProvider((ref) async {
  ref.watch(homeDataRevisionProvider);
  return ref.watch(homeApiPharmacyRepositoryProvider).getNearestPharmacies();
});

final productDetailDataProvider = FutureProvider.family<ProductModel?, String>((
  ref,
  id,
) async {
  return ref.watch(apiProductRepositoryProvider).getProductById(id);
});

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return ApiOrderRepositoryImpl(
    commerce: ref.watch(commerceApiServiceProvider),
  );
});
