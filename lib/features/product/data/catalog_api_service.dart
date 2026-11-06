import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/json_utils.dart';

String catalogMediaUrl(Object? raw) {
  final value = raw?.toString().trim() ?? '';
  if (value.isEmpty || value.startsWith('assets/')) return value;
  final parsed = Uri.tryParse(value);
  if (parsed != null && parsed.hasScheme) return value;
  final apiUri = Uri.parse(ApiConfig.baseUrl);
  final origin = Uri(
    scheme: apiUri.scheme,
    host: apiUri.host,
    port: apiUri.hasPort ? apiUri.port : null,
  );
  return origin.resolve(value.startsWith('/') ? value : '/$value').toString();
}

class BannerData {
  final String id;
  final String title;
  final String imageUrl;
  final String? linkType;
  final String? linkValue;

  const BannerData({
    required this.id,
    required this.title,
    required this.imageUrl,
    this.linkType,
    this.linkValue,
  });
}

class ProductSectionData {
  final String id;
  final String title;
  final List<Map<String, dynamic>> products;

  const ProductSectionData({
    required this.id,
    required this.title,
    required this.products,
  });
}

class CatalogApiService {
  final ApiClient _client;

  const CatalogApiService(this._client);

  Future<List<BannerData>> banners({
    String placement = 'home_top',
    String platform = 'mobile_app',
  }) async {
    final response = await _client.get(
      '/users/banners',
      queryParameters: {'placement': placement, 'platform': platform},
    );
    final list = asJsonList(unwrapData(response.data), context: 'banners');
    return list.map((item) {
      final map = asJsonMap(item, context: 'banner');
      return BannerData(
        id: stringValue(map['id']),
        title: stringValue(map['title']),
        imageUrl: catalogMediaUrl(
          map['image'] ??
              map['image_url'] ??
              map['banner_image'] ??
              map['bannerImage'],
        ),
        linkType: map['link_type']?.toString(),
        linkValue: map['link_value']?.toString(),
      );
    }).toList();
  }

  Future<List<ProductSectionData>> productSections() async {
    final response = await _client.get(
      '/user/get_product_sections_with_product',
    );
    final list = asJsonList(
      unwrapData(response.data),
      context: 'product sections',
    );
    return list.map((item) {
      final map = asJsonMap(item, context: 'product section');
      final products = asJsonList(
        map['products'],
        context: 'products',
      ).map((product) => asJsonMap(product, context: 'product')).toList();
      return ProductSectionData(
        id: stringValue(map['id']),
        title: stringValue(map['title']),
        products: products,
      );
    }).toList();
  }

  Future<List<Map<String, dynamic>>> search(String query) async {
    final response = await _client.get(
      '/product/search',
      queryParameters: {'productName': query},
    );
    final raw = unwrapData(response.data);
    return asJsonList(
      raw,
      context: 'product search',
    ).map((item) => asJsonMap(item, context: 'product')).toList();
  }

  Future<Map<String, dynamic>?> productDetails(String productId) async {
    final response = await _client.get('/user/product_details/$productId');
    final data = response.data;
    if (data is Map && data['success'] == false) {
      throw ApiException(
        stringValue(data['message'], fallback: 'Failed to load product details.'),
      );
    }
    Object? raw = unwrapData(data);
    if (raw == null) return null;
    if (raw is Map) {
      if (raw['product'] is Map) {
        raw = raw['product'];
      } else if (raw['product_details'] is Map) {
        raw = raw['product_details'];
      } else if (raw['details'] is Map) {
        raw = raw['details'];
      } else if (raw['item'] is Map) {
        raw = raw['item'];
      } else if (raw['data'] is Map) {
        raw = raw['data'];
      }
    }
    final map = asJsonMap(raw, context: 'product details');
    if (stringValue(map['id']).isEmpty &&
        stringValue(map['productName']).isEmpty &&
        stringValue(map['name']).isEmpty) {
      return null;
    }
    return map;
  }

  Future<List<Map<String, dynamic>>> servicePharmacies(String zoneId) async {
    final response = await _client.post(
      '/user/service_pharmacies',
      data: {'zone_id': zoneId},
    );
    Object? raw = unwrapData(response.data);
    if (raw is Map) {
      raw = raw['pharmacies'] ?? raw['data'];
    }
    if (raw == null) return const [];
    return asJsonList(
      raw,
      context: 'service pharmacies',
    ).map((item) => asJsonMap(item, context: 'pharmacy')).toList();
  }
}
