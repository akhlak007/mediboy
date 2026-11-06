import '../../../core/network/json_utils.dart';
import '../../address/data/address_api_service.dart';
import '../../address/domain/models/address_model.dart';
import '../../address/domain/repositories/address_repository.dart';
import '../../product/data/catalog_api_service.dart';
import '../domain/models/pharmacy_model.dart';
import '../domain/repositories/pharmacy_repository.dart';

class ApiPharmacyRepositoryImpl implements PharmacyRepository {
  final CatalogApiService _api;
  final AddressRepository _addressRepository;
  final AddressApiService? _locationApi;

  const ApiPharmacyRepositoryImpl({
    required CatalogApiService api,
    required AddressRepository addressRepository,
    AddressApiService? locationApi,
  }) : _api = api,
       _addressRepository = addressRepository,
       _locationApi = locationApi;

  @override
  Future<List<PharmacyModel>> getNearestPharmacies() async {
    final address = await _addressRepository.getActiveAddress();
    var zoneId = address?.zoneId;
    if (_isLocalZone(zoneId)) zoneId = null;
    final areaId = address?.areaId;
    if ((zoneId == null || zoneId.isEmpty) && areaId != null) {
      try {
        zoneId = (await _locationApi?.zoneMap(areaId))?.zoneId;
      } catch (_) {
        // Older local addresses can contain mock IDs. Resolve their names next.
      }
      zoneId ??= await _addressRepository.getZoneIdForArea(areaId);
      if (_isLocalZone(zoneId)) zoneId = null;
    }
    if ((zoneId == null || zoneId.isEmpty) && address != null) {
      zoneId = await _resolveZoneFromNames(address);
    }
    final effectiveZoneId = (zoneId != null && zoneId.isNotEmpty) ? zoneId : '1';
    final rows = await _api.servicePharmacies(effectiveZoneId);
    return rows.map((json) => _fromJson(json, effectiveZoneId)).toList();
  }

  bool _isLocalZone(String? zoneId) =>
      zoneId != null && zoneId.toLowerCase().startsWith('mock');

  Future<String?> _resolveZoneFromNames(AddressModel address) async {
    final api = _locationApi;
    if (api == null) return null;

    final division = _matching(await api.divisions(), address.division);
    if (division == null) return null;
    final district = _matching(
      await api.districts(division.id),
      address.district,
    );
    if (district == null) return null;
    final thanas = await api.thanas(district.id);
    final thana =
        _matching(thanas, address.thana) ??
        (thanas.length == 1 ? thanas.first : null);
    if (thana == null) return null;
    final areas = await api.areas(thana.id);
    final area = _matching(areas, address.area);
    if (area != null) return (await api.zoneMap(area.id))?.zoneId;

    // The old local catalogue contains broader area names (for example
    // "BB. Road") than the beta API. When every API area under the resolved
    // thana belongs to the same service zone, that zone is unambiguous.
    final zoneIds = <String>{};
    for (final candidate in areas) {
      try {
        final candidateZone = (await api.zoneMap(candidate.id))?.zoneId;
        if (candidateZone == null || candidateZone.isEmpty) return null;
        zoneIds.add(candidateZone);
      } catch (_) {
        return null;
      }
    }
    return areas.isNotEmpty && zoneIds.length == 1 ? zoneIds.single : null;
  }

  LocationItem? _matching(List<LocationItem> items, String name) {
    final target = name.trim().toLowerCase();
    for (final item in items) {
      if (item.name.trim().toLowerCase() == target) return item;
    }
    return null;
  }

  PharmacyModel _fromJson(Map<String, dynamic> json, String zoneId) {
    final business = json['pharmacy_business'];
    final rank = business is Map
        ? doubleValue(business['rank'] ?? json['rating'])
        : doubleValue(json['rating']);
    final open = stringValue(json['openTime'] ?? json['open_time']);
    final close = stringValue(json['closeTime'] ?? json['close_time']);
    final coverImage = catalogMediaUrl(json['pharmacy_cover_image_path']);
    return PharmacyModel(
      id: stringValue(json['id']),
      name: stringValue(json['pharmacyName'] ?? json['name']),
      rating: rank > 5 ? rank / 10 : rank,
      address: stringValue(json['placeDetails'] ?? json['address']),
      hours: [open, close].where((value) => value.isNotEmpty).join(' - '),
      eta: stringValue(json['eta'], fallback: '45 min'),
      distanceKm: doubleValue(json['distance_km']),
      imageUrl: coverImage.isEmpty ? null : coverImage,
      zoneId: zoneId,
    );
  }
}
