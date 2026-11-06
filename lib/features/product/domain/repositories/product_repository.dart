import '../models/product_model.dart';
import '../models/product_section_model.dart';

abstract class ProductRepository {
  Future<List<ProductModel>> getPopularProducts();
  Future<List<ProductSectionModel>> getHomeSections();
  Future<List<ProductModel>> searchProducts(String query);
  Future<ProductModel?> getProductById(String id);
  Future<List<ProductModel>> getRelatedProducts(String productId);
}
