class PharmacyModel {
  final String id;
  final String name;
  final double rating;
  final String address;
  final String hours;
  final String eta;
  final double distanceKm;
  final String? imageUrl;
  final String? zoneId;
  final double? offerTotal;

  const PharmacyModel({
    required this.id,
    required this.name,
    required this.rating,
    required this.address,
    required this.hours,
    required this.eta,
    required this.distanceKm,
    this.imageUrl,
    this.zoneId,
    this.offerTotal,
  });
}
