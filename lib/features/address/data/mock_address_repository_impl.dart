import '../domain/models/address_model.dart';
import '../domain/repositories/address_repository.dart';

class MockAddressRepositoryImpl implements AddressRepository {
  // A fresh app session intentionally starts without an address. The startup
  // gate will not expose Home until the customer creates one.
  final List<AddressModel> _addresses = [];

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
  Future<List<AddressModel>> getSavedAddresses() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return List.from(_addresses);
  }

  @override
  Future<AddressModel?> getActiveAddress() async {
    await Future.delayed(const Duration(milliseconds: 50));
    try {
      return _addresses.firstWhere((a) => a.isActive);
    } catch (_) {
      return _addresses.isNotEmpty ? _addresses.first : null;
    }
  }

  @override
  Future<void> saveAddress(AddressModel address) async {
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
  }

  @override
  Future<void> setActiveAddress(String addressId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    for (var i = 0; i < _addresses.length; i++) {
      _addresses[i] = _addresses[i].copyWith(
        isActive: _addresses[i].id == addressId,
      );
    }
  }

  @override
  Future<void> deleteAddress(String addressId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _addresses.removeWhere((a) => a.id == addressId);
    if (_addresses.isNotEmpty && !_addresses.any((a) => a.isActive)) {
      _addresses[0] = _addresses[0].copyWith(isActive: true);
    }
  }
}
