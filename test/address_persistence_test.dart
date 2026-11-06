import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/features/address/data/mock_address_repository_impl.dart';
import 'package:mediboy/features/address/domain/models/address_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('guest address survives repository recreation', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = MockAddressRepositoryImpl();
    const address = AddressModel(
      id: 'guest_test',
      fullName: 'Guest User',
      contactNumber: '01700000000',
      division: 'Dhaka',
      district: 'Dhaka City',
      thana: 'Dhanmondi',
      area: 'Road 27',
      pickupPoint: 'House 12',
      extraInfo: 'Call at the gate',
      isActive: true,
    );

    await repository.saveAddress(address);

    final restored = await MockAddressRepositoryImpl().getActiveAddress();
    final preferences = await SharedPreferences.getInstance();
    expect(restored?.fullAddressText, address.fullAddressText);
    expect(restored?.fullName, 'Guest User');
    expect(restored?.contactNumber, '01700000000');
    expect(restored?.extraInfo, 'Call at the gate');
    expect(preferences.getString('guest_division'), 'Dhaka');
    expect(preferences.getString('guest_district'), 'Dhaka City');
    expect(preferences.getString('guest_thana'), 'Dhanmondi');
    expect(preferences.getString('guest_area'), 'Road 27');
    expect(preferences.getString('guest_pickup_point'), 'House 12');
  });
}
