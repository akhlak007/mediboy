enum ProductCategory { medicine, babyCare, skinCare }

class ProductModel {
  static const int maxSafeCartIncrement = 90071992547409;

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
  final ProductCategory category;
  final bool isColdChain;
  final Map<String, String> clinicalSections;
  final int cartIncrement;
  final String cartText;

  final bool? requiresPrescription;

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
    this.category = ProductCategory.medicine,
    this.requiresPrescription = false,
    this.isColdChain = false,
    this.clinicalSections = const {},
    this.cartIncrement = 1,
    this.cartText = '',
  });

  String get dosageForm => form;

  String get brandName {
    final normalizedName = name.trim();
    final normalizedStrength = strength.trim();
    if (normalizedStrength.isEmpty) return normalizedName;
    if (normalizedName.toLowerCase().endsWith(
      normalizedStrength.toLowerCase(),
    )) {
      return normalizedName
          .substring(0, normalizedName.length - normalizedStrength.length)
          .trim();
    }
    return normalizedName;
  }

  String get brandAndStrength =>
      [brandName, strength.trim()].where((value) => value.isNotEmpty).join(' ');

  String get catalogTitle => [
    brandAndStrength,
    form.trim(),
  ].where((value) => value.isNotEmpty).join(' ');

  double? get offerPrice => price < mrp ? price : null;

  static int normalizeCartIncrement(int? value) {
    if (value == null || value <= 0 || value > maxSafeCartIncrement) return 1;
    return value;
  }

  int get effectiveCartIncrement => normalizeCartIncrement(cartIncrement);

  String get cartUnitLabel {
    final configured = cartText.trim();
    if (configured.isNotEmpty) {
      final stripped = configured.replaceFirst(RegExp(r'^\d+\s*'), '');
      if (stripped.isNotEmpty) return stripped;
      return form.trim();
    }
    return form.trim();
  }

  List<int> get cartQuantityOptions {
    final increment = effectiveCartIncrement;
    return List<int>.generate(
      100,
      (index) => (index + 1) * increment,
      growable: false,
    );
  }

  String cartQuantityLabel(int quantity) =>
      cartUnitLabel.isEmpty ? '$quantity' : '$quantity $cartUnitLabel';
}
