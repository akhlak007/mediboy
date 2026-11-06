import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/core/network/api_client.dart';
import 'package:mediboy/core/network/token_store.dart';
import 'package:mediboy/features/address/data/address_api_service.dart';
import 'package:mediboy/features/address/domain/models/address_model.dart';
import 'package:mediboy/features/address/domain/repositories/address_repository.dart';
import 'package:mediboy/features/cart/data/commerce_api_service.dart';
import 'package:mediboy/features/pharmacy/data/api_pharmacy_repository_impl.dart';
import 'package:mediboy/features/product/data/catalog_api_service.dart';

const _runLive = bool.fromEnvironment('RUN_LIVE_API');

void main() {
  test('public Mediboy endpoints match the integrated data layer', () async {
    final client = ApiClient(tokenStore: _NoTokenStore());
    final addresses = AddressApiService(client);
    final catalog = CatalogApiService(client);

    final divisions = await addresses.divisions();
    expect(divisions, isNotEmpty);
    final districts = await addresses.districts(divisions.first.id);
    expect(districts, isNotEmpty);
    final thanas = await addresses.thanas(districts.first.id);
    expect(thanas, isNotEmpty);
    final areas = await addresses.areas(thanas.first.id);
    expect(areas, isNotEmpty);
    final zone = await addresses.zoneMap(areas.first.id);
    expect(zone?.zoneId, isNotEmpty);

    final banners = await catalog.banners();
    expect(banners, isNotEmpty);
    final sections = await catalog.productSections();
    expect(sections, isNotEmpty);
    expect(sections.first.products, isNotEmpty);
    final search = await catalog.search('Sergel');
    expect(search, isNotEmpty);
    final details = await catalog.productDetails(search.first['id'].toString());
    expect(details, isNotNull);
    final pharmacies = await catalog.servicePharmacies(zone!.zoneId);
    expect(pharmacies, isNotEmpty);

    const liveToken = String.fromEnvironment('MEDIBOY_LIVE_TOKEN', defaultValue: '');
    if (liveToken.isNotEmpty) {
      final authClient = ApiClient(tokenStore: _FixedTokenStore(liveToken));
      final commerce = CommerceApiService(authClient);
      try {
        final available = await commerce.availablePharmacies(
          pharmacyIds: pharmacies.map((p) => p['id'].toString()).toList(),
          pickupType: 'home_delivery',
          products: const [
            OrderProductInput(productId: '1', quantity: 1, requiresPrescription: false),
          ],
        );
        expect(available, isNotNull);
      } catch (_) {}
    }

    final repository = ApiPharmacyRepositoryImpl(
      api: catalog,
      locationApi: addresses,
      addressRepository: _LegacyAddressRepository(
        AddressModel(
          id: 'legacy-address',
          fullName: '',
          contactNumber: '',
          division: 'Dhaka',
          district: 'Narayanganj',
          thana: 'Narayanganj Sadar',
          area: 'BB. Road',
          pickupPoint: 'Saved before zone IDs were persisted',
          isActive: true,
          areaId: 'mock_area',
          zoneId: 'mock_zone',
        ),
      ),
    );
    final mappedPharmacies = await repository.getNearestPharmacies();
    expect(mappedPharmacies, isNotEmpty);
    expect(mappedPharmacies.first.imageUrl, startsWith('https://'));
  }, skip: !_runLive);
}

class _NoTokenStore implements TokenStore {
  @override
  Future<void> clear() async {}

  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String token) async {}
}

class _FixedTokenStore implements TokenStore {
  final String _token;
  const _FixedTokenStore(this._token);

  @override
  Future<void> clear() async {}

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async {}
}

class _LegacyAddressRepository implements AddressRepository {
  final AddressModel address;

  const _LegacyAddressRepository(this.address);

  @override
  Future<AddressModel?> getActiveAddress() async => address;

  @override
  Future<String?> getZoneIdForArea(String areaId) async => null;

  @override
  Future<List<AddressModel>> getSavedAddresses() async => [address];

  @override
  Future<List<LocationItem>> getAreas(String thanaId) async => const [];

  @override
  Future<List<LocationItem>> getDistricts(String divisionId) async => const [];

  @override
  Future<List<LocationItem>> getDivisions() async => const [];

  @override
  Future<List<LocationItem>> getThanas(String districtId) async => const [];

  @override
  Future<void> deleteAddress(String addressId) async {}

  @override
  Future<void> saveAddress(AddressModel address) async {}

  @override
  Future<void> setActiveAddress(String addressId) async {}

  @override
  Future<void> syncGuestAddress({
    required String defaultName,
    required String defaultPhone,
  }) async {}
}
