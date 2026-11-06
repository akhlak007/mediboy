import 'product_model.dart';

class ProductSectionModel {
  final String id;
  final String title;
  final List<ProductModel> products;

  const ProductSectionModel({
    required this.id,
    required this.title,
    required this.products,
  });
}
