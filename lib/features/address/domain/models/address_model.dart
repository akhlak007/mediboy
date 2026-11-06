class LocationItem {
  final String id;
  final String name;
  final String? parentId;

  const LocationItem({required this.id, required this.name, this.parentId});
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
  final String? divisionId;
  final String? districtId;
  final String? thanaId;
  final String? areaId;
  final String? zoneId;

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
    this.divisionId,
    this.districtId,
    this.thanaId,
    this.areaId,
    this.zoneId,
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
    String? divisionId,
    String? districtId,
    String? thanaId,
    String? areaId,
    String? zoneId,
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
      divisionId: divisionId ?? this.divisionId,
      districtId: districtId ?? this.districtId,
      thanaId: thanaId ?? this.thanaId,
      areaId: areaId ?? this.areaId,
      zoneId: zoneId ?? this.zoneId,
    );
  }
}
