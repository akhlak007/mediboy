class LocationItem {
  final String id;
  final String name;

  const LocationItem({required this.id, required this.name});
}

class AddressModel {
  final String id;
  final String fullName;
  final String contactNumber;
  final String division;
  final String district;
  final String thana;
  final String area;
  final String pickupPoint;
  final String? extraInfo;
  final bool isActive;

  const AddressModel({
    required this.id,
    required this.fullName,
    required this.contactNumber,
    required this.division,
    required this.district,
    required this.thana,
    required this.area,
    required this.pickupPoint,
    this.extraInfo,
    this.isActive = false,
  });

  String get fullAddressText =>
      '$pickupPoint, $area, $thana, $district, $division';

  AddressModel copyWith({
    String? id,
    String? fullName,
    String? contactNumber,
    String? division,
    String? district,
    String? thana,
    String? area,
    String? pickupPoint,
    String? extraInfo,
    bool? isActive,
  }) {
    return AddressModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      contactNumber: contactNumber ?? this.contactNumber,
      division: division ?? this.division,
      district: district ?? this.district,
      thana: thana ?? this.thana,
      area: area ?? this.area,
      pickupPoint: pickupPoint ?? this.pickupPoint,
      extraInfo: extraInfo ?? this.extraInfo,
      isActive: isActive ?? this.isActive,
    );
  }
}
