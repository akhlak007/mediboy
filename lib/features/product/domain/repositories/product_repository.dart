import '../models/product_model.dart';

abstract class ProductRepository {
  Future<List<ProductModel>> getPopularProducts();
  Future<List<ProductModel>> searchProducts(String query);
  Future<ProductModel?> getProductById(String id);
  Future<List<ProductModel>> getRelatedProducts(String productId);
}
