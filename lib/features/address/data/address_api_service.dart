import '../../../core/network/api_client.dart';
import '../../../core/network/json_utils.dart';
import '../domain/models/address_model.dart';

class ZoneMapResult {
  final String areaId;
  final String zoneId;

  const ZoneMapResult({required this.areaId, required this.zoneId});
}

class AddressApiService {
  final ApiClient _client;

  const AddressApiService(this._client);

  Future<List<LocationItem>> divisions() =>
      _locations('/user/divisions', responseKey: 'divisions');

  Future<List<LocationItem>> districts(String divisionId) => _locations(
    '/user/districts/$divisionId',
    responseKey: 'districts',
    parentKey: 'division_id',
  );

  Future<List<LocationItem>> thanas(String districtId) => _locations(
    '/user/thanas/$districtId',
    responseKey: 'thanas',
    parentKey: 'district_id',
  );

  Future<List<LocationItem>> areas(String thanaId) => _locations(
    '/user/areas/$thanaId',
    responseKey: 'areas',
    parentKey: 'thana_id',
  );

  Future<ZoneMapResult?> zoneMap(String areaId) async {
    final response = await _client.get('/user/zone_map/$areaId');
    final body = asJsonMap(response.data, context: 'zone map');
    final raw = body['zone_map'] ?? body['data'];
    if (raw == null || (raw is List && raw.isEmpty)) return null;
    final map = raw is List
        ? asJsonMap(raw.first, context: 'zone map')
        : asJsonMap(raw, context: 'zone map');
    final zoneId = stringValue(map['zone_id']);
    if (zoneId.isEmpty) return null;
    return ZoneMapResult(
      areaId: stringValue(map['area_id'], fallback: areaId),
      zoneId: zoneId,
    );
  }

  Future<List<Map<String, dynamic>>> savedAddresses() async {
    final response = await _client.get('/user/get_addresses');
    return _mapList(response.data, keys: const ['addresses', 'data']);
  }

  Future<Map<String, dynamic>?> activeAddress() async {
    final response = await _client.get('/get_active_delivery_address');
    final body = response.data;
    if (body == null) return null;
    final raw = body is Map
        ? body['active_delivery_address'] ??
              body['active_address'] ??
              body['address'] ??
              body['data'] ??
              body
        : body;
    if (raw == null || (raw is List && raw.isEmpty)) return null;
    return asJsonMap(raw is List ? raw.first : raw, context: 'active address');
  }

  Future<Map<String, dynamic>> addAddress(Map<String, dynamic> payload) async {
    final response = await _client.post(
      '/user/add_delivery_address',
      data: payload,
    );
    return asJsonMap(response.data, context: 'add address');
  }

  Future<Map<String, dynamic>> updateAddress(
    String addressId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _client.post(
      '/user/update_delivery_address/$addressId',
      data: payload,
    );
    return asJsonMap(response.data, context: 'update address');
  }

  Future<void> deleteAddress(String addressId) async {
    await _client.delete('/user/remove_address/$addressId');
  }

  Future<Map<String, dynamic>> setActiveAddress(String addressId) async {
    final response = await _client.post(
      '/set_active_delivery_address',
      data: {'delivery_address_id': addressId, 'address_id': addressId},
    );
    return asJsonMap(response.data, context: 'active address');
  }

  Future<void> saveGuestAddress(Map<String, dynamic> payload) async {
    await _client.post('/user/save_guest_user_active_address', data: payload);
  }

  Future<List<LocationItem>> _locations(
    String path, {
    required String responseKey,
    String? parentKey,
  }) async {
    final response = await _client.get(path);
    final body = asJsonMap(response.data, context: responseKey);
    final list = asJsonList(
      body[responseKey] ?? body['data'],
      context: responseKey,
    );
    return list
        .map((item) {
          final map = asJsonMap(item, context: responseKey);
          return LocationItem(
            id: stringValue(map['id']),
            name: stringValue(map['name']),
            parentId: parentKey == null ? null : stringValue(map[parentKey]),
          );
        })
        .where((item) => item.id.isNotEmpty && item.name.isNotEmpty)
        .toList();
  }

  List<Map<String, dynamic>> _mapList(
    Object? body, {
    required List<String> keys,
  }) {
    Object? raw = body;
    if (body is Map) {
      for (final key in keys) {
        if (body[key] != null) {
          raw = body[key];
          break;
        }
      }
    }
    return asJsonList(
      raw,
      context: 'addresses',
    ).map((item) => asJsonMap(item, context: 'address')).toList();
  }
}
