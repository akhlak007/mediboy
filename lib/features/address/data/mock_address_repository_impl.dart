import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models/address_model.dart';
import '../domain/repositories/address_repository.dart';

class MockAddressRepositoryImpl implements AddressRepository {
  static const _addressesKey = 'saved_addresses';
  static const _divisionKey = 'guest_division';
  static const _districtKey = 'guest_district';
  static const _thanaKey = 'guest_thana';
  static const _areaKey = 'guest_area';
  static const _pickupPointKey = 'guest_pickup_point';

  final List<AddressModel> _addresses = [];
  bool _loaded = false;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    final preferences = await SharedPreferences.getInstance();
    final storedAddresses = preferences.getString(_addressesKey);

    if (storedAddresses != null) {
      final decoded = jsonDecode(storedAddresses) as List<dynamic>;
      _addresses
        ..clear()
        ..addAll(
          decoded.map((item) => _addressFromJson(item as Map<String, dynamic>)),
        );
    } else {
      final division = preferences.getString(_divisionKey);
      final district = preferences.getString(_districtKey);
      final thana = preferences.getString(_thanaKey);
      final area = preferences.getString(_areaKey);
      final pickupPoint = preferences.getString(_pickupPointKey);
      if ([
        division,
        district,
        thana,
        area,
        pickupPoint,
      ].every((value) => value != null && value.trim().isNotEmpty)) {
        _addresses.add(
          AddressModel(
            id: 'guest_saved',
            fullName: '',
            contactNumber: '',
            division: division!,
            district: district!,
            thana: thana!,
            area: area!,
            pickupPoint: pickupPoint!,
            isActive: true,
          ),
        );
      }
    }
    _loaded = true;
  }

  Future<void> _persist() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _addressesKey,
      jsonEncode(_addresses.map(_addressToJson).toList()),
    );

    final activeAddress = _activeAddress;
    if (activeAddress == null) {
      await Future.wait([
        preferences.remove(_divisionKey),
        preferences.remove(_districtKey),
        preferences.remove(_thanaKey),
        preferences.remove(_areaKey),
        preferences.remove(_pickupPointKey),
      ]);
      return;
    }

    await Future.wait([
      preferences.setString(_divisionKey, activeAddress.division),
      preferences.setString(_districtKey, activeAddress.district),
      preferences.setString(_thanaKey, activeAddress.thana),
      preferences.setString(_areaKey, activeAddress.area),
      preferences.setString(_pickupPointKey, activeAddress.pickupPoint),
    ]);
  }

  AddressModel? get _activeAddress {
    for (final address in _addresses) {
      if (address.isActive) return address;
    }
    return _addresses.isEmpty ? null : _addresses.first;
  }

  Map<String, dynamic> _addressToJson(AddressModel address) => {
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

  AddressModel _addressFromJson(Map<String, dynamic> json) => AddressModel(
    id: json['id'] as String,
    fullName: json['fullName'] as String? ?? '',
    contactNumber: json['contactNumber'] as String? ?? '',
    division: json['division'] as String,
    district: json['district'] as String,
    thana: json['thana'] as String,
    area: json['area'] as String,
    pickupPoint: json['pickupPoint'] as String,
    extraInfo: json['extraInfo'] as String?,
    isActive: json['isActive'] as bool? ?? false,
    divisionId: json['divisionId'] as String?,
    districtId: json['districtId'] as String?,
    thanaId: json['thanaId'] as String?,
    areaId: json['areaId'] as String?,
    zoneId: json['zoneId'] as String?,
  );

  @override
  Future<List<LocationItem>> getDivisions() async {
    await Future.delayed(const Duration(milliseconds: 150));
    return const [
      LocationItem(id: 'div_dhaka', name: 'Dhaka'),
      LocationItem(id: 'div_ctg', name: 'Chittagong'),
      LocationItem(id: 'div_raj', name: 'Rajshahi'),
      LocationItem(id: 'div_syl', name: 'Sylhet'),
    ];
  }

  @override
  Future<List<LocationItem>> getDistricts(String divisionId) async {
    await Future.delayed(const Duration(milliseconds: 150));
    if (divisionId == 'div_dhaka') {
      return const [
        LocationItem(id: 'dist_nanganj', name: 'Narayanganj'),
        LocationItem(id: 'dist_dhaka_city', name: 'Dhaka City'),
        LocationItem(id: 'dist_gazipur', name: 'Gazipur'),
      ];
    }
    return const [LocationItem(id: 'dist_generic', name: 'Central District')];
  }

  @override
  Future<List<LocationItem>> getThanas(String districtId) async {
    await Future.delayed(const Duration(milliseconds: 150));
    if (districtId == 'dist_nanganj') {
      return const [
        LocationItem(id: 'thana_ngj_sadar', name: 'Narayanganj Sadar'),
        LocationItem(id: 'thana_bandar', name: 'Bandar'),
        LocationItem(id: 'thana_fatullah', name: 'Fatullah'),
      ];
    } else if (districtId == 'dist_dhaka_city') {
      return const [
        LocationItem(id: 'thana_dhanmondi', name: 'Dhanmondi'),
        LocationItem(id: 'thana_gulshan', name: 'Gulshan'),
      ];
    }
    return const [LocationItem(id: 'thana_generic', name: 'Sadar Thana')];
  }

  @override
  Future<List<LocationItem>> getAreas(String thanaId) async {
    await Future.delayed(const Duration(milliseconds: 150));
    if (thanaId == 'thana_ngj_sadar') {
      return const [
        LocationItem(id: 'area_bb_road', name: 'BB. Road'),
        LocationItem(id: 'area_chashara', name: 'Chashara'),
        LocationItem(id: 'area_link_road', name: 'Link Road'),
      ];
    } else if (thanaId == 'thana_dhanmondi') {
      return const [
        LocationItem(id: 'area_road_27', name: 'Road 27'),
        LocationItem(id: 'area_sobhahanbag', name: 'Sobhanbag'),
      ];
    }
    return const [LocationItem(id: 'area_generic', name: 'Main Area')];
  }

  @override
  Future<String?> getZoneIdForArea(String areaId) async => 'mock_zone';

  @override
  Future<List<AddressModel>> getSavedAddresses() async {
    await _ensureLoaded();
    await Future.delayed(const Duration(milliseconds: 100));
    return List.from(_addresses);
  }

  @override
  Future<AddressModel?> getActiveAddress() async {
    await _ensureLoaded();
    await Future.delayed(const Duration(milliseconds: 50));
    return _activeAddress;
  }

  @override
  Future<void> saveAddress(AddressModel address) async {
    await _ensureLoaded();
    await Future.delayed(const Duration(milliseconds: 200));
    final index = _addresses.indexWhere((a) => a.id == address.id);
    if (index >= 0) {
      _addresses[index] = address;
    } else {
      // If new address is marked active, deactivate others
      if (address.isActive) {
        for (var i = 0; i < _addresses.length; i++) {
          _addresses[i] = _addresses[i].copyWith(isActive: false);
        }
      }
      _addresses.add(address);
    }
    if (_addresses.length > 3) {
      final removableIndex = _addresses.indexWhere((item) => !item.isActive);
      _addresses.removeAt(removableIndex >= 0 ? removableIndex : 0);
    }
    await _persist();
  }

  @override
  Future<void> setActiveAddress(String addressId) async {
    await _ensureLoaded();
    await Future.delayed(const Duration(milliseconds: 100));
    for (var i = 0; i < _addresses.length; i++) {
      _addresses[i] = _addresses[i].copyWith(
        isActive: _addresses[i].id == addressId,
      );
    }
    await _persist();
  }

  @override
  Future<void> deleteAddress(String addressId) async {
    await _ensureLoaded();
    await Future.delayed(const Duration(milliseconds: 100));
    _addresses.removeWhere((a) => a.id == addressId);
    if (_addresses.isNotEmpty && !_addresses.any((a) => a.isActive)) {
      _addresses[0] = _addresses[0].copyWith(isActive: true);
    }
    await _persist();
  }

  @override
  Future<void> syncGuestAddress({
    required String defaultName,
    required String defaultPhone,
  }) async {}
}
