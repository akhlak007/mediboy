import '../models/pharmacy_model.dart';

abstract class PharmacyRepository {
  Future<List<PharmacyModel>> getNearestPharmacies();
}
