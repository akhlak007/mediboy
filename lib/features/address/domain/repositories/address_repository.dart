import '../models/address_model.dart';

abstract class AddressRepository {
  Future<List<LocationItem>> getDivisions();
  Future<List<LocationItem>> getDistricts(String divisionId);
  Future<List<LocationItem>> getThanas(String districtId);
  Future<List<LocationItem>> getAreas(String thanaId);
  Future<List<AddressModel>> getSavedAddresses();
  Future<AddressModel?> getActiveAddress();
  Future<void> saveAddress(AddressModel address);
  Future<void> setActiveAddress(String addressId);
  Future<void> deleteAddress(String addressId);
}
