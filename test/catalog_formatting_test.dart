import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/features/product/domain/models/product_model.dart';
import 'package:mediboy/features/product/data/mock_product_repository_impl.dart';
import 'package:mediboy/features/product/data/catalog_api_service.dart';

void main() {
  const product = ProductModel(
    id: 'sergel-20',
    name: 'Sergel 20 mg',
    strength: '20 mg',
    form: 'Capsule',
    packSize: '10 capsule in strip',
    genericName: 'Esomeprazole Magnesium Trihydrate',
    manufacturer: 'Healthcare Pharmaceuticals Ltd.',
    price: 7,
    mrp: 10,
    description: 'Mock description',
  );

  test('catalog title does not repeat strength', () {
    expect(product.brandName, 'Sergel');
    expect(product.brandAndStrength, 'Sergel 20 mg');
    expect(product.catalogTitle, 'Sergel 20 mg Capsule');
  });

  test('offer and prescription helpers expose web-parity values', () {
    expect(product.offerPrice, 7);
    expect(product.requiresPrescription, isFalse);
    expect(product.dosageForm, 'Capsule');
  });

  test('mock prescription medicines require a selected prescription', () async {
    final products = await MockProductRepositoryImpl().searchProducts('Sertal');
    expect(products, isNotEmpty);
    expect(
      products.every((product) => product.requiresPrescription == true),
      isTrue,
    );
  });

  test('catalog media paths are normalized for network images', () {
    expect(
      catalogMediaUrl('/storage/pharmacies/avatar.png'),
      'https://beta-api.mediboy.org/storage/pharmacies/avatar.png',
    );
    expect(
      catalogMediaUrl('https://cdn.mediboy.org/banner.png'),
      'https://cdn.mediboy.org/banner.png',
    );
    expect(catalogMediaUrl(null), isEmpty);
  });
}
