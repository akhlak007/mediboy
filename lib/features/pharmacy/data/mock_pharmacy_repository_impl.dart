import '../domain/models/pharmacy_model.dart';
import '../domain/repositories/pharmacy_repository.dart';

class MockPharmacyRepositoryImpl implements PharmacyRepository {
  final List<PharmacyModel> _pharmacies = const [
    PharmacyModel(
      id: 'pharma_1',
      name: 'Life Pharmacy',
      rating: 4.8,
      address: 'BB. Road Dhaka Narayanganj Link Road',
      hours: '10 AM - 12 PM',
      eta: '25 min',
      distanceKm: 0.8,
      imageUrl: 'assets/images/dummy_pharmacy.png',
    ),
    PharmacyModel(
      id: 'pharma_2',
      name: 'MediPlus Pharmacy',
      rating: 4.5,
      address: 'Chashara Model Town, Narayanganj',
      hours: '24 Hours',
      eta: '30 min',
      distanceKm: 1.4,
      imageUrl: 'assets/images/dummy_pharmacy.png',
    ),
    PharmacyModel(
      id: 'pharma_3',
      name: 'Lazz Pharma (Narayanganj)',
      rating: 4.7,
      address: 'BB. Road, Chashara, Narayanganj',
      hours: '08 AM - 11 PM',
      eta: '35 min',
      distanceKm: 2.1,
      imageUrl: 'assets/images/dummy_pharmacy.png',
    ),
  ];

  @override
  Future<List<PharmacyModel>> getNearestPharmacies() async {
    await Future.delayed(const Duration(milliseconds: 150));
    return _pharmacies;
  }
}
