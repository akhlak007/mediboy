import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/features/product/data/mock_product_repository_impl.dart';
import 'package:mediboy/features/product/domain/models/product_model.dart';

void main() {
  test('mock catalogue provides products for every Home product row', () async {
    final products = await MockProductRepositoryImpl().getPopularProducts();

    for (final category in ProductCategory.values) {
      expect(
        products.where((product) => product.category == category),
        isNotEmpty,
        reason: '$category should have products for its Home row',
      );
    }
  });
}
