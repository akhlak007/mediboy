class PharmacyModel {
  final String id;
  final String name;
  final double rating;
  final String address;
  final String hours;
  final String eta;
  final String? imageUrl;

  const PharmacyModel({
    required this.id,
    required this.name,
    required this.rating,
    required this.address,
    required this.hours,
    required this.eta,
    this.imageUrl,
  });
}
