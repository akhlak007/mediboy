import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/address/data/mock_address_repository_impl.dart';
import '../../features/address/domain/repositories/address_repository.dart';

import '../../features/auth/data/mock_auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';

import '../../features/orders/data/mock_order_repository_impl.dart';
import '../../features/orders/domain/repositories/order_repository.dart';

import '../../features/pharmacy/data/mock_pharmacy_repository_impl.dart';
import '../../features/pharmacy/domain/repositories/pharmacy_repository.dart';

import '../../features/product/data/mock_product_repository_impl.dart';
import '../../features/product/domain/repositories/product_repository.dart';

/// Dependency Injection Providers using Riverpod.
/// To swap to real Dio API implementations in the future, simply replace
/// the returning instance (e.g. DioAddressRepositoryImpl()) here.

final addressRepositoryProvider = Provider<AddressRepository>((ref) {
  return MockAddressRepositoryImpl();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return MockAuthRepositoryImpl();
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return MockProductRepositoryImpl();
});

final pharmacyRepositoryProvider = Provider<PharmacyRepository>((ref) {
  return MockPharmacyRepositoryImpl();
});

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return MockOrderRepositoryImpl();
});
