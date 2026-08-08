import '../domain/models/product_model.dart';
import '../domain/repositories/product_repository.dart';

class MockProductRepositoryImpl implements ProductRepository {
  final List<ProductModel> _products = const [
    ProductModel(
      id: 'prod_1',
      name: 'Sergel 20 mg',
      strength: '20 mg',
      form: 'Capsule',
      packSize: '10 capsule in a strip',
      genericName: 'Esomeprazole Magnesium Trihydrate',
      manufacturer: 'Healthcare Pharmaceuticals Ltd.',
      price: 7.00,
      mrp: 10.00,
      isOtc: true,
      description:
          'Sergel 20 mg Capsule is indicated for the treatment of gastroesophageal reflux disease (GERD), gastric and duodenal ulcers, and acid-related dyspepsia. Take 30 minutes before meal for best effect.',
      imageUrl: 'assets/images/medicine.png',
    ),
    ProductModel(
      id: 'prod_1b',
      name: 'Sergel 40 mg',
      strength: '40 mg',
      form: 'Capsule',
      packSize: '10 capsule in a strip',
      genericName: 'Esomeprazole Magnesium Trihydrate',
      manufacturer: 'Healthcare Pharmaceuticals Ltd.',
      price: 11.00,
      mrp: 14.00,
      isOtc: true,
      description:
          'Sergel 40 mg Capsule is indicated for severe acid-related disorders and severe GERD treatment under medical supervision.',
      imageUrl: 'assets/images/medicine.png',
    ),
    ProductModel(
      id: 'prod_1c',
      name: 'Sertal 100 mg',
      strength: '100 mg',
      form: 'Tablet',
      packSize: '10 tablet in a strip',
      genericName: 'Sertraline Hydrochloride',
      manufacturer: 'Drug International Ltd.',
      price: 10.00,
      mrp: 12.00,
      isOtc: false,
      description:
          'Sertal 100 mg Tablet is a selective serotonin reuptake inhibitor (SSRI) used for therapeutic mood stabilization.',
      imageUrl: 'assets/images/medicine.png',
    ),
    ProductModel(
      id: 'prod_1d',
      name: 'Sertal 25 mg',
      strength: '25 mg',
      form: 'Tablet',
      packSize: '10 tablet in a strip',
      genericName: 'Sertraline Hydrochloride',
      manufacturer: 'Drug International Ltd.',
      price: 3.05,
      mrp: 4.50,
      isOtc: false,
      description:
          'Sertal 25 mg Tablet is used for initial low-dose treatment of anxiety and depressive disorders.',
      imageUrl: 'assets/images/medicine.png',
    ),
    ProductModel(
      id: 'prod_1e',
      name: 'GoodGut 4 billion',
      strength: '4 billion CFU',
      form: 'Sachet/Capsule',
      packSize: '10 sachet in a box',
      genericName: 'Probiotic Blend',
      manufacturer: 'Healthcare Pharmaceuticals Ltd.',
      price: 25.00,
      mrp: 30.00,
      isOtc: true,
      description:
          'GoodGut 4 billion probiotics support gut microflora, aid digestion and maintain digestive health.',
      imageUrl: 'assets/images/medicine.png',
    ),
    ProductModel(
      id: 'prod_2',
      name: 'Ace XR 30 mg',
      strength: '30 mg',
      form: 'Tablet',
      packSize: '10 tablet in a strip',
      genericName: 'Paracetamol Extended Release',
      manufacturer: 'Square Pharmaceuticals Ltd.',
      price: 7.00,
      mrp: 9.00,
      isOtc: true,
      description:
          'Ace XR 30 mg Tablet provides prolonged relief from moderate to severe pain and fever. Extended release formulation allows twice daily dosing.',
      imageUrl: 'assets/images/medicine.png',
    ),
    ProductModel(
      id: 'prod_3',
      name: 'Napa Extra 500 mg',
      strength: '500 mg + 65 mg',
      form: 'Tablet',
      packSize: '10 tablet in a strip',
      genericName: 'Paracetamol + Caffeine',
      manufacturer: 'Beximco Pharmaceuticals Ltd.',
      price: 2.50,
      mrp: 3.00,
      isOtc: true,
      description:
          'Napa Extra combines Paracetamol with Caffeine for rapid and effective relief from headaches, body ache, toothache, and fever.',
      imageUrl: 'assets/images/medicine.png',
    ),
    ProductModel(
      id: 'prod_4',
      name: 'Seclo 20 mg',
      strength: '20 mg',
      form: 'Capsule',
      packSize: '14 capsule in a box',
      genericName: 'Omeprazole',
      manufacturer: 'Square Pharmaceuticals Ltd.',
      price: 6.00,
      mrp: 7.50,
      isOtc: true,
      description:
          'Seclo 20 mg reduces excess stomach acid production, treating heartburn, acid indigestion, and peptic ulcer disease.',
      imageUrl: 'assets/images/medicine.png',
    ),
    ProductModel(
      id: 'prod_5',
      name: 'Monas 10 mg',
      strength: '10 mg',
      form: 'Tablet',
      packSize: '10 tablet in a strip',
      genericName: 'Montelukast Sodium',
      manufacturer: 'Acme Laboratories Ltd.',
      price: 16.00,
      mrp: 18.00,
      isOtc: true,
      description:
          'Monas 10 mg is a leukotriene receptor antagonist used for prophylaxis and chronic treatment of asthma and allergic rhinitis symptoms.',
      imageUrl: 'assets/images/medicine.png',
    ),
    ProductModel(
      id: 'prod_6',
      name: 'Ceevit 250 mg',
      strength: '250 mg',
      form: 'Chewable Tablet',
      packSize: '10 tablet in a strip',
      genericName: 'Ascorbic Acid (Vitamin C)',
      manufacturer: 'Square Pharmaceuticals Ltd.',
      price: 1.50,
      mrp: 2.00,
      isOtc: true,
      description:
          'Ceevit chewable tablets boost immunity, prevent Vitamin C deficiency, and aid in wound healing and tissue repair.',
      imageUrl: 'assets/images/medicine.png',
    ),
  ];

  @override
  Future<List<ProductModel>> getPopularProducts() async {
    await Future.delayed(const Duration(milliseconds: 150));
    return _products;
  }

  @override
  Future<List<ProductModel>> searchProducts(String query) async {
    await Future.delayed(const Duration(milliseconds: 150));
    if (query.trim().isEmpty) return _products;
    final q = query.toLowerCase();
    return _products.where((p) {
      return p.name.toLowerCase().contains(q) ||
          p.genericName.toLowerCase().contains(q) ||
          p.manufacturer.toLowerCase().contains(q) ||
          p.form.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Future<ProductModel?> getProductById(String id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<ProductModel>> getRelatedProducts(String productId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _products.where((p) => p.id != productId).take(3).toList();
  }
}
