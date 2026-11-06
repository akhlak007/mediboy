class UserModel {
  final String id;
  final String firstName;
  final String lastName;
  final String phone;
  final double walletBalance;
  final String? bloodGroup;
  final bool willingToDonateBlood;
  final String? email;
  final String? referenceCode;

  const UserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.walletBalance = 120.00,
    this.bloodGroup = 'O+',
    this.willingToDonateBlood = true,
    this.email,
    this.referenceCode,
  });

  String get fullName => '$firstName $lastName'.trim();

  UserModel copyWith({
    String? id,
    String? firstName,
    String? lastName,
    String? phone,
    double? walletBalance,
    String? bloodGroup,
    bool? willingToDonateBlood,
    String? email,
    String? referenceCode,
  }) {
    return UserModel(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      walletBalance: walletBalance ?? this.walletBalance,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      willingToDonateBlood: willingToDonateBlood ?? this.willingToDonateBlood,
      email: email ?? this.email,
      referenceCode: referenceCode ?? this.referenceCode,
    );
  }
}
