import '../../../core/network/json_utils.dart';
import '../domain/models/product_model.dart';
import '../domain/models/product_section_model.dart';
import '../domain/repositories/product_repository.dart';
import 'catalog_api_service.dart';

class ApiProductRepositoryImpl implements ProductRepository {
  final CatalogApiService _api;

  const ApiProductRepositoryImpl(this._api);

  @override
  Future<List<ProductModel>> getPopularProducts() async {
    final sections = await _api.productSections();
    if (sections.isEmpty) return const [];
    final popular = sections.where(
      (section) => section.title.toLowerCase().contains('popular'),
    );
    final source = popular.isEmpty ? sections.first : popular.first;
    return source.products.map(productFromJson).toList();
  }

  @override
  Future<List<ProductSectionModel>> getHomeSections() async {
    final sections = await _api.productSections();
    return sections
        .map(
          (section) => ProductSectionModel(
            id: section.id,
            title: section.title,
            products: section.products.map(productFromJson).toList(),
          ),
        )
        .where((section) => section.products.isNotEmpty)
        .toList();
  }

  @override
  Future<List<ProductModel>> searchProducts(String query) async {
    if (query.trim().isEmpty) return const [];
    return (await _api.search(query.trim())).map(productFromJson).toList();
  }

  @override
  Future<ProductModel?> getProductById(String id) async {
    final json = await _api.productDetails(id);
    return json == null ? null : productFromJson(json);
  }

  @override
  Future<List<ProductModel>> getRelatedProducts(String productId) async {
    final product = await getProductById(productId);
    if (product == null) return const [];
    final results = await searchProducts(product.genericName);
    return results.where((item) => item.id != productId).take(8).toList();
  }

  ProductModel productFromJson(Map<String, dynamic> json) {
    final company = json['company'];
    final manufacturer = company is Map
        ? stringValue(company['name'])
        : stringValue(json['company_name'] ?? json['manufacturer']);
    final rxValue = json['prescription_item'] ?? json['prescription'];
    final rx = strictBoolValue(rxValue);
    final retailPrice = doubleValue(
      json['retail_max_price'] ?? json['mrp'] ?? json['price'],
    );
    final offerPrice = doubleValue(
      json['offer_price'] ?? json['sale_price'] ?? retailPrice,
      fallback: retailPrice,
    );
    final mappedCartIncrement = _cartIncrement(
      json['cart_qty_inc'] ??
          json['cartQtyInc'] ??
          json['cart_quantity_increase'] ??
          json['cart_inc_value'] ??
          json['cart_increment_value'] ??
          json['cartIncValue'] ??
          json['cart-increase-value'] ??
          json['cart_quantity_increment'] ??
          json['cartQuantityIncrease'] ??
          json['cartQuantityIncrement'] ??
          json['quantity_increase'] ??
          json['quantity_increment'] ??
          json['unit_increment'] ??
          json['increment_factor'] ??
          json['cart_increment'] ??
          json['cart_step'] ??
          json['step'],
    );
    return ProductModel(
      id: stringValue(json['id']),
      name: stringValue(json['productName'] ?? json['name']),
      strength: stringValue(json['quantity'] ?? json['strength']),
      form: stringValue(json['type'] ?? json['form']),
      packSize: stringValue(json['unit_in_pack'] ?? json['pack_size']),
      genericName: stringValue(json['genericName'] ?? json['generic_name']),
      manufacturer: manufacturer,
      price: offerPrice,
      mrp: retailPrice,
      isOtc: rx == false,
      requiresPrescription: rx,
      description: _plainText(stringValue(json['description'])),
      imageUrl: catalogMediaUrl(
        json['product_cover_image_path'] ?? json['image'] ?? json['coverImage'],
      ),
      category: _category(json['category_id']),
      isColdChain: boolValue(json['is_freezing']),
      cartIncrement: mappedCartIncrement,
      cartText: stringValue(
        json['cart_text'] ??
            json['cartText'] ??
            json['cart_unit'] ??
            json['unit'] ??
            json['unit_label'],
      ),
    );
  }

  int _cartIncrement(Object? value) {
    if (value is int) return ProductModel.normalizeCartIncrement(value);
    if (value is num) {
      if (!value.isFinite || value % 1 != 0) return 1;
      if (value <= 0 || value > ProductModel.maxSafeCartIncrement) return 1;
      return value.toInt();
    }
    return ProductModel.normalizeCartIncrement(
      int.tryParse(value?.toString().trim() ?? ''),
    );
  }

  ProductCategory _category(Object? categoryId) {
    switch (intValue(categoryId)) {
      case 6:
        return ProductCategory.babyCare;
      case 2:
        return ProductCategory.skinCare;
      default:
        return ProductCategory.medicine;
    }
  }

  String _plainText(String html) => html
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&gt;', '>')
      .replaceAll('&lt;', '<')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&#x27;', "'")
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
