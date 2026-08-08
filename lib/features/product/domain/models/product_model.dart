class ProductModel {
  final String id;
  final String name;
  final String strength;
  final String form;
  final String packSize;
  final String genericName;
  final String manufacturer;
  final double price;
  final double mrp;
  final bool isOtc;
  final String description;
  final String? imageUrl;

  const ProductModel({
    required this.id,
    required this.name,
    required this.strength,
    required this.form,
    required this.packSize,
    required this.genericName,
    required this.manufacturer,
    required this.price,
    required this.mrp,
    this.isOtc = true,
    required this.description,
    this.imageUrl,
  });
}
