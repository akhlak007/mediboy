import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/json_utils.dart';
import '../../../core/network/token_store.dart';
import '../domain/models/address_model.dart';
import '../domain/repositories/address_repository.dart';
import 'address_api_service.dart';

class ApiAddressRepositoryImpl implements AddressRepository {
  static const _guestAddressesKey = 'saved_addresses';

  final AddressApiService _api;
  final TokenStore _tokenStore;

  const ApiAddressRepositoryImpl({
    required AddressApiService api,
    required TokenStore tokenStore,
  }) : _api = api,
       _tokenStore = tokenStore;

  @override
  Future<List<LocationItem>> getDivisions() => _api.divisions();

  @override
  Future<List<LocationItem>> getDistricts(String divisionId) =>
      _api.districts(divisionId);

  @override
  Future<List<LocationItem>> getThanas(String districtId) =>
      _api.thanas(districtId);

  @override
  Future<List<LocationItem>> getAreas(String thanaId) => _api.areas(thanaId);

  @override
  Future<String?> getZoneIdForArea(String areaId) async =>
      (await _api.zoneMap(areaId))?.zoneId;

  @override
  Future<List<AddressModel>> getSavedAddresses() async {
    if (!await _isAuthenticated) return _loadGuestAddresses();
    final rows = await _api.savedAddresses();
    return rows.map(_addressFromApi).toList();
  }

  @override
  Future<AddressModel?> getActiveAddress() async {
    if (!await _isAuthenticated) {
      final addresses = await _loadGuestAddresses();
      for (final address in addresses) {
        if (address.isActive) return address;
      }
      return addresses.isEmpty ? null : addresses.first;
    }
    final row = await _api.activeAddress();
    if (row == null) return null;
    final addressId = stringValue(
      row['delivery_address_id'] ?? row['address_id'] ?? row['id'],
    );
    var zoneId = stringValue(row['zone_id'], fallback: '').nullIfEmpty;
    final addresses = (await _api.savedAddresses()).map(_addressFromApi);
    AddressModel? matched;
    for (final address in addresses) {
      if (address.id == addressId) {
        matched = address;
        break;
      }
    }
    final target = matched ?? _addressFromApi(row);
    if ((zoneId == null || zoneId.isEmpty) && target.areaId != null) {
      try {
        zoneId = await getZoneIdForArea(target.areaId!);
      } catch (_) {}
    }
    return target.copyWith(isActive: true, zoneId: zoneId ?? target.zoneId ?? '1');
  }

  @override
  Future<void> saveAddress(AddressModel address) async {
    if (!await _isAuthenticated) {
      final addresses = await _loadGuestAddresses();
      final normalized = await _resolveIds(address);
      final updated = <AddressModel>[
        for (final item in addresses)
          if (item.id != address.id)
            item.copyWith(
              isActive: normalized.isActive ? false : item.isActive,
            ),
        normalized,
      ];
      await _saveGuestAddresses(updated.take(3).toList());
      return;
    }

    final resolved = await _resolveIds(address);
    final payload = _addressPayload(resolved);
    if (int.tryParse(address.id) != null) {
      await _api.updateAddress(address.id, payload);
    } else {
      await _api.addAddress(payload);
    }
  }

  @override
  Future<void> setActiveAddress(String addressId) async {
    if (await _isAuthenticated) {
      await _api.setActiveAddress(addressId);
      return;
    }
    final addresses = await _loadGuestAddresses();
    await _saveGuestAddresses([
      for (final address in addresses)
        address.copyWith(isActive: address.id == addressId),
    ]);
  }

  @override
  Future<void> deleteAddress(String addressId) async {
    if (await _isAuthenticated) {
      await _api.deleteAddress(addressId);
      return;
    }
    final addresses = await _loadGuestAddresses();
    final remaining = addresses.where((item) => item.id != addressId).toList();
    if (remaining.isNotEmpty && !remaining.any((item) => item.isActive)) {
      remaining[0] = remaining[0].copyWith(isActive: true);
    }
    await _saveGuestAddresses(remaining);
  }

  @override
  Future<void> syncGuestAddress({
    required String defaultName,
    required String defaultPhone,
  }) async {
    final addresses = await _loadGuestAddresses();
    if (addresses.isEmpty) return;
    final guest = await _resolveIds(
      addresses.firstWhere(
        (item) => item.isActive,
        orElse: () => addresses.first,
      ),
    );
    if (guest.divisionId == null ||
        guest.districtId == null ||
        guest.thanaId == null ||
        guest.areaId == null) {
      throw const ApiException(
        'The guest address could not be matched to the server.',
      );
    }
    await _api.saveGuestAddress({
      ..._addressPayload(guest),
      'fullName': guest.fullName.trim().isEmpty ? defaultName : guest.fullName,
      'contactNumber': guest.contactNumber.trim().isEmpty
          ? defaultPhone
          : guest.contactNumber,
    });
    await _saveGuestAddresses(const []);
  }

  Future<bool> get _isAuthenticated async =>
      (await _tokenStore.read())?.isNotEmpty ?? false;

  Future<AddressModel> _resolveIds(AddressModel address) async {
    var divisionId = address.divisionId;
    var districtId = address.districtId;
    var thanaId = address.thanaId;
    var areaId = address.areaId;

    divisionId ??= _findId(await getDivisions(), address.division);
    if (divisionId != null) {
      districtId ??= _findId(await getDistricts(divisionId), address.district);
    }
    if (districtId != null) {
      thanaId ??= _findId(await getThanas(districtId), address.thana);
    }
    if (thanaId != null) {
      areaId ??= _findId(await getAreas(thanaId), address.area);
    }
    final zoneId = areaId == null
        ? address.zoneId
        : address.zoneId ?? await getZoneIdForArea(areaId);
    return address.copyWith(
      divisionId: divisionId,
      districtId: districtId,
      thanaId: thanaId,
      areaId: areaId,
      zoneId: zoneId,
    );
  }

  String? _findId(List<LocationItem> items, String name) {
    final normalized = name.trim().toLowerCase();
    for (final item in items) {
      if (item.name.trim().toLowerCase() == normalized) return item.id;
    }
    return null;
  }

  Map<String, dynamic> _addressPayload(AddressModel address) {
    if (address.divisionId == null ||
        address.districtId == null ||
        address.thanaId == null ||
        address.areaId == null) {
      throw const ApiException('Complete the delivery location before saving.');
    }
    return {
      'fullName': address.fullName,
      'contactNumber': address.contactNumber,
      'division_id': int.tryParse(address.divisionId!) ?? address.divisionId,
      'district_id': int.tryParse(address.districtId!) ?? address.districtId,
      'thana_id': int.tryParse(address.thanaId!) ?? address.thanaId,
      'area_id': int.tryParse(address.areaId!) ?? address.areaId,
      'pickupPoint': address.pickupPoint,
      if (address.extraInfo?.trim().isNotEmpty ?? false)
        'extraInfo': address.extraInfo,
    };
  }

  AddressModel _addressFromApi(Map<String, dynamic> json) {
    final division = _relation(json, 'division');
    final district = _relation(json, 'district');
    final thana = _relation(json, 'thana');
    final area = _relation(json, 'area');
    return AddressModel(
      id: stringValue(json['id'] ?? json['delivery_address_id']),
      fullName: stringValue(json['fullName'] ?? json['full_name']),
      contactNumber: stringValue(
        json['contactNumber'] ?? json['contact_number'] ?? json['phone'],
      ),
      division: division.$2,
      district: district.$2,
      thana: thana.$2,
      area: area.$2,
      pickupPoint: stringValue(
        json['pickupPoint'] ?? json['pickup_point'] ?? json['address'],
      ),
      extraInfo: (json['extraInfo'] ?? json['extra_info'])?.toString(),
      isActive:
          json['active_address'] != null ||
          boolValue(json['isActive'] ?? json['is_active'] ?? json['active']),
      divisionId: division.$1,
      districtId: district.$1,
      thanaId: thana.$1,
      areaId: area.$1,
      zoneId: stringValue(
        json['zone_id'] ??
            json['zoneId'] ??
            (json['active_address'] is Map
                ? (json['active_address'] as Map)['zone_id']
                : null),
        fallback: '',
      ).nullIfEmpty,
    );
  }

  (String?, String) _relation(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is Map) {
      return (
        stringValue(value['id'], fallback: '').nullIfEmpty,
        stringValue(value['name']),
      );
    }
    return (
      stringValue(json['${key}_id'], fallback: '').nullIfEmpty,
      stringValue(json['${key}_name'] ?? value),
    );
  }

  Future<List<AddressModel>> _loadGuestAddresses() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_guestAddressesKey);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded.map((item) => _addressFromLocal(asJsonMap(item))).toList();
  }

  Future<void> _saveGuestAddresses(List<AddressModel> addresses) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _guestAddressesKey,
      jsonEncode(addresses.map(_addressToLocal).toList()),
    );
  }

  Map<String, dynamic> _addressToLocal(AddressModel address) => {
    'id': address.id,
    'fullName': address.fullName,
    'contactNumber': address.contactNumber,
    'division': address.division,
    'district': address.district,
    'thana': address.thana,
    'area': address.area,
    'pickupPoint': address.pickupPoint,
    'extraInfo': address.extraInfo,
    'isActive': address.isActive,
    'divisionId': address.divisionId,
    'districtId': address.districtId,
    'thanaId': address.thanaId,
    'areaId': address.areaId,
    'zoneId': address.zoneId,
  };

  AddressModel _addressFromLocal(Map<String, dynamic> json) => AddressModel(
    id: stringValue(json['id']),
    fullName: stringValue(json['fullName']),
    contactNumber: stringValue(json['contactNumber']),
    division: stringValue(json['division']),
    district: stringValue(json['district']),
    thana: stringValue(json['thana']),
    area: stringValue(json['area']),
    pickupPoint: stringValue(json['pickupPoint']),
    extraInfo: json['extraInfo']?.toString(),
    isActive: boolValue(json['isActive']),
    divisionId: json['divisionId']?.toString(),
    districtId: json['districtId']?.toString(),
    thanaId: json['thanaId']?.toString(),
    areaId: json['areaId']?.toString(),
    zoneId: (json['zoneId']?.toString().nullIfEmpty) ?? '1',
  );
}

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}
