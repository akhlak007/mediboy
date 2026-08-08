import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../domain/models/address_model.dart';

final savedAddressesProvider = FutureProvider<List<AddressModel>>((ref) async {
  final repo = ref.watch(addressRepositoryProvider);
  return repo.getSavedAddresses();
});

final activeAddressProvider =
    StateNotifierProvider<ActiveAddressNotifier, AsyncValue<AddressModel?>>((
      ref,
    ) {
      return ActiveAddressNotifier(ref);
    });

class ActiveAddressNotifier extends StateNotifier<AsyncValue<AddressModel?>> {
  final Ref ref;

  ActiveAddressNotifier(this.ref) : super(const AsyncValue.loading()) {
    loadActiveAddress();
  }

  Future<void> loadActiveAddress() async {
    try {
      final repo = ref.read(addressRepositoryProvider);
      final address = await repo.getActiveAddress();
      state = AsyncValue.data(address);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> setActive(String addressId) async {
    final repo = ref.read(addressRepositoryProvider);
    await repo.setActiveAddress(addressId);
    await loadActiveAddress();
    ref.invalidate(savedAddressesProvider);
  }

  Future<void> saveNewAddress(AddressModel address) async {
    final repo = ref.read(addressRepositoryProvider);
    await repo.saveAddress(address);
    await loadActiveAddress();
    ref.invalidate(savedAddressesProvider);
  }

  Future<void> deleteAddress(String addressId) async {
    final repo = ref.read(addressRepositoryProvider);
    await repo.deleteAddress(addressId);
    await loadActiveAddress();
    ref.invalidate(savedAddressesProvider);
  }
}

// Cascading Dropdown State Notifier for Add Address Sheet
class AddressCascadeState {
  final String? selectedDivision;
  final String? selectedDistrict;
  final String? selectedThana;
  final String? selectedArea;

  final List<LocationItem> divisions;
  final List<LocationItem> districts;
  final List<LocationItem> thanas;
  final List<LocationItem> areas;

  final bool isLoadingDivisions;
  final bool isLoadingDistricts;
  final bool isLoadingThanas;
  final bool isLoadingAreas;

  const AddressCascadeState({
    this.selectedDivision,
    this.selectedDistrict,
    this.selectedThana,
    this.selectedArea,
    this.divisions = const [],
    this.districts = const [],
    this.thanas = const [],
    this.areas = const [],
    this.isLoadingDivisions = false,
    this.isLoadingDistricts = false,
    this.isLoadingThanas = false,
    this.isLoadingAreas = false,
  });

  AddressCascadeState copyWith({
    String? selectedDivision,
    String? selectedDistrict,
    String? selectedThana,
    String? selectedArea,
    List<LocationItem>? divisions,
    List<LocationItem>? districts,
    List<LocationItem>? thanas,
    List<LocationItem>? areas,
    bool? isLoadingDivisions,
    bool? isLoadingDistricts,
    bool? isLoadingThanas,
    bool? isLoadingAreas,
    bool resetDivision = false,
    bool resetDistrict = false,
    bool resetThana = false,
    bool resetArea = false,
  }) {
    return AddressCascadeState(
      selectedDivision: resetDivision
          ? null
          : (selectedDivision ?? this.selectedDivision),
      selectedDistrict: resetDistrict
          ? null
          : (selectedDistrict ?? this.selectedDistrict),
      selectedThana: resetThana ? null : (selectedThana ?? this.selectedThana),
      selectedArea: resetArea ? null : (selectedArea ?? this.selectedArea),
      divisions: divisions ?? this.divisions,
      districts: districts ?? this.districts,
      thanas: thanas ?? this.thanas,
      areas: areas ?? this.areas,
      isLoadingDivisions: isLoadingDivisions ?? this.isLoadingDivisions,
      isLoadingDistricts: isLoadingDistricts ?? this.isLoadingDistricts,
      isLoadingThanas: isLoadingThanas ?? this.isLoadingThanas,
      isLoadingAreas: isLoadingAreas ?? this.isLoadingAreas,
    );
  }
}

final addressCascadeProvider =
    StateNotifierProvider.autoDispose<
      AddressCascadeNotifier,
      AddressCascadeState
    >((ref) {
      return AddressCascadeNotifier(ref);
    });

class AddressCascadeNotifier extends StateNotifier<AddressCascadeState> {
  final Ref ref;

  AddressCascadeNotifier(this.ref) : super(const AddressCascadeState()) {
    loadDivisions();
  }

  Future<void> loadDivisions() async {
    state = state.copyWith(isLoadingDivisions: true);
    final repo = ref.read(addressRepositoryProvider);
    final divs = await repo.getDivisions();
    state = state.copyWith(divisions: divs, isLoadingDivisions: false);
  }

  Future<void> selectDivision(String? divisionId) async {
    if (divisionId == state.selectedDivision) return;
    state = state.copyWith(
      selectedDivision: divisionId,
      resetDistrict: true,
      resetThana: true,
      resetArea: true,
      districts: const [],
      thanas: const [],
      areas: const [],
      isLoadingDistricts: divisionId != null,
    );

    if (divisionId != null) {
      final repo = ref.read(addressRepositoryProvider);
      final dists = await repo.getDistricts(divisionId);
      state = state.copyWith(districts: dists, isLoadingDistricts: false);
    }
  }

  Future<void> selectDistrict(String? districtId) async {
    if (districtId == state.selectedDistrict) return;
    state = state.copyWith(
      selectedDistrict: districtId,
      resetThana: true,
      resetArea: true,
      thanas: const [],
      areas: const [],
      isLoadingThanas: districtId != null,
    );

    if (districtId != null) {
      final repo = ref.read(addressRepositoryProvider);
      final ths = await repo.getThanas(districtId);
      state = state.copyWith(thanas: ths, isLoadingThanas: false);
    }
  }

  Future<void> selectThana(String? thanaId) async {
    if (thanaId == state.selectedThana) return;
    state = state.copyWith(
      selectedThana: thanaId,
      resetArea: true,
      areas: const [],
      isLoadingAreas: thanaId != null,
    );

    if (thanaId != null) {
      final repo = ref.read(addressRepositoryProvider);
      final ars = await repo.getAreas(thanaId);
      state = state.copyWith(areas: ars, isLoadingAreas: false);
    }
  }

  void selectArea(String? areaId) {
    state = state.copyWith(selectedArea: areaId);
  }
}
