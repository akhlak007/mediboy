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

  Future<void> loadActiveAddress({bool throwOnError = false}) async {
    final previous = state.valueOrNull;
    try {
      final repo = ref.read(addressRepositoryProvider);
      final address = await repo.getActiveAddress();
      if (!mounted) return;
      state = AsyncValue.data(address);
    } catch (e, st) {
      if (!mounted) return;
      state = previous == null
          ? AsyncValue.error(e, st)
          : AsyncValue.data(previous);
      if (throwOnError) rethrow;
    }
  }

  Future<void> setActive(String addressId) async {
    final repo = ref.read(addressRepositoryProvider);
    await repo.setActiveAddress(addressId);
    await loadActiveAddress(throwOnError: true);
    await repo.getSavedAddresses();
    ref.invalidate(savedAddressesProvider);
    ref.read(homeDataRevisionProvider.notifier).state++;
  }

  Future<void> saveNewAddress(AddressModel address) async {
    final repo = ref.read(addressRepositoryProvider);
    await repo.saveAddress(address);
    await loadActiveAddress(throwOnError: true);
    ref.invalidate(savedAddressesProvider);
    ref.read(homeDataRevisionProvider.notifier).state++;
  }

  Future<void> deleteAddress(String addressId) async {
    final repo = ref.read(addressRepositoryProvider);
    await repo.deleteAddress(addressId);
    await loadActiveAddress(throwOnError: true);
    await repo.getSavedAddresses();
    ref.invalidate(savedAddressesProvider);
    ref.read(homeDataRevisionProvider.notifier).state++;
  }
}

enum AddressCascadeFailure { divisions, districts, thanas, areas, zone }

// Cascading Dropdown State Notifier for Add Address Sheet
class AddressCascadeState {
  final String? selectedDivision;
  final String? selectedDistrict;
  final String? selectedThana;
  final String? selectedArea;
  final String? selectedZoneId;

  final List<LocationItem> divisions;
  final List<LocationItem> districts;
  final List<LocationItem> thanas;
  final List<LocationItem> areas;

  final bool isLoadingDivisions;
  final bool isLoadingDistricts;
  final bool isLoadingThanas;
  final bool isLoadingAreas;
  final bool isCheckingZone;
  final AddressCascadeFailure? failure;

  const AddressCascadeState({
    this.selectedDivision,
    this.selectedDistrict,
    this.selectedThana,
    this.selectedArea,
    this.selectedZoneId,
    this.divisions = const [],
    this.districts = const [],
    this.thanas = const [],
    this.areas = const [],
    this.isLoadingDivisions = false,
    this.isLoadingDistricts = false,
    this.isLoadingThanas = false,
    this.isLoadingAreas = false,
    this.isCheckingZone = false,
    this.failure,
  });

  AddressCascadeState copyWith({
    String? selectedDivision,
    String? selectedDistrict,
    String? selectedThana,
    String? selectedArea,
    String? selectedZoneId,
    List<LocationItem>? divisions,
    List<LocationItem>? districts,
    List<LocationItem>? thanas,
    List<LocationItem>? areas,
    bool? isLoadingDivisions,
    bool? isLoadingDistricts,
    bool? isLoadingThanas,
    bool? isLoadingAreas,
    bool? isCheckingZone,
    AddressCascadeFailure? failure,
    bool resetDivision = false,
    bool resetDistrict = false,
    bool resetThana = false,
    bool resetArea = false,
    bool resetZone = false,
    bool resetFailure = false,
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
      selectedZoneId: resetZone
          ? null
          : (selectedZoneId ?? this.selectedZoneId),
      divisions: divisions ?? this.divisions,
      districts: districts ?? this.districts,
      thanas: thanas ?? this.thanas,
      areas: areas ?? this.areas,
      isLoadingDivisions: isLoadingDivisions ?? this.isLoadingDivisions,
      isLoadingDistricts: isLoadingDistricts ?? this.isLoadingDistricts,
      isLoadingThanas: isLoadingThanas ?? this.isLoadingThanas,
      isLoadingAreas: isLoadingAreas ?? this.isLoadingAreas,
      isCheckingZone: isCheckingZone ?? this.isCheckingZone,
      failure: resetFailure ? null : (failure ?? this.failure),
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
  int _divisionsRequest = 0;
  int _districtsRequest = 0;
  int _thanasRequest = 0;
  int _areasRequest = 0;
  int _zoneRequest = 0;

  AddressCascadeNotifier(this.ref) : super(const AddressCascadeState()) {
    loadDivisions();
  }

  Future<void> loadDivisions() async {
    final request = ++_divisionsRequest;
    state = state.copyWith(isLoadingDivisions: true, resetFailure: true);
    try {
      final api = ref.read(publicAddressApiServiceProvider);
      final divs = await api.divisions();
      if (!mounted || request != _divisionsRequest) return;
      state = state.copyWith(divisions: divs, isLoadingDivisions: false);
    } catch (_) {
      if (!mounted || request != _divisionsRequest) return;
      state = state.copyWith(
        divisions: const [],
        isLoadingDivisions: false,
        failure: AddressCascadeFailure.divisions,
      );
    }
  }

  Future<void> selectDivision(String? divisionId) async {
    if (divisionId == state.selectedDivision) return;
    _districtsRequest++;
    _thanasRequest++;
    _areasRequest++;
    _zoneRequest++;
    state = state.copyWith(
      selectedDivision: divisionId,
      resetDistrict: true,
      resetThana: true,
      resetArea: true,
      resetZone: true,
      districts: const [],
      thanas: const [],
      areas: const [],
      isLoadingDistricts: divisionId != null,
      resetFailure: true,
    );

    if (divisionId != null) await _loadDistricts(divisionId);
  }

  Future<void> _loadDistricts(String divisionId) async {
    final request = ++_districtsRequest;
    try {
      final api = ref.read(publicAddressApiServiceProvider);
      final districts = await api.districts(divisionId);
      if (!mounted ||
          request != _districtsRequest ||
          state.selectedDivision != divisionId) {
        return;
      }
      state = state.copyWith(districts: districts, isLoadingDistricts: false);
    } catch (_) {
      if (!mounted ||
          request != _districtsRequest ||
          state.selectedDivision != divisionId) {
        return;
      }
      state = state.copyWith(
        districts: const [],
        isLoadingDistricts: false,
        failure: AddressCascadeFailure.districts,
      );
    }
  }

  Future<void> selectDistrict(String? districtId) async {
    if (districtId == state.selectedDistrict) return;
    _thanasRequest++;
    _areasRequest++;
    _zoneRequest++;
    state = state.copyWith(
      selectedDistrict: districtId,
      resetThana: true,
      resetArea: true,
      resetZone: true,
      thanas: const [],
      areas: const [],
      isLoadingThanas: districtId != null,
      resetFailure: true,
    );

    if (districtId != null) await _loadThanas(districtId);
  }

  Future<void> _loadThanas(String districtId) async {
    final request = ++_thanasRequest;
    try {
      final api = ref.read(publicAddressApiServiceProvider);
      final thanas = await api.thanas(districtId);
      if (!mounted ||
          request != _thanasRequest ||
          state.selectedDistrict != districtId) {
        return;
      }
      state = state.copyWith(thanas: thanas, isLoadingThanas: false);
    } catch (_) {
      if (!mounted ||
          request != _thanasRequest ||
          state.selectedDistrict != districtId) {
        return;
      }
      state = state.copyWith(
        thanas: const [],
        isLoadingThanas: false,
        failure: AddressCascadeFailure.thanas,
      );
    }
  }

  Future<void> selectThana(String? thanaId) async {
    if (thanaId == state.selectedThana) return;
    _areasRequest++;
    _zoneRequest++;
    state = state.copyWith(
      selectedThana: thanaId,
      resetArea: true,
      resetZone: true,
      areas: const [],
      isLoadingAreas: thanaId != null,
      resetFailure: true,
    );

    if (thanaId != null) await _loadAreas(thanaId);
  }

  Future<void> _loadAreas(String thanaId) async {
    final request = ++_areasRequest;
    try {
      final api = ref.read(publicAddressApiServiceProvider);
      final areas = await api.areas(thanaId);
      if (!mounted ||
          request != _areasRequest ||
          state.selectedThana != thanaId) {
        return;
      }
      state = state.copyWith(areas: areas, isLoadingAreas: false);
    } catch (_) {
      if (!mounted ||
          request != _areasRequest ||
          state.selectedThana != thanaId) {
        return;
      }
      state = state.copyWith(
        areas: const [],
        isLoadingAreas: false,
        failure: AddressCascadeFailure.areas,
      );
    }
  }

  Future<void> selectArea(String? areaId) async {
    _zoneRequest++;
    state = state.copyWith(
      selectedArea: areaId,
      resetZone: true,
      isCheckingZone: areaId != null,
      resetFailure: true,
    );
    if (areaId == null) return;
    final request = ++_zoneRequest;
    try {
      final zoneId =
          (await ref.read(publicAddressApiServiceProvider).zoneMap(areaId))
              ?.zoneId;
      if (mounted && request == _zoneRequest && state.selectedArea == areaId) {
        state = state.copyWith(
          selectedZoneId: zoneId,
          isCheckingZone: false,
          resetZone: zoneId == null,
        );
      }
    } catch (_) {
      if (mounted && request == _zoneRequest && state.selectedArea == areaId) {
        state = state.copyWith(
          isCheckingZone: false,
          resetZone: true,
          failure: AddressCascadeFailure.zone,
        );
      }
    }
  }

  Future<void> retry() async {
    if (!mounted) return;
    switch (state.failure) {
      case AddressCascadeFailure.divisions:
        await loadDivisions();
      case AddressCascadeFailure.districts:
        final divisionId = state.selectedDivision;
        if (divisionId != null) {
          state = state.copyWith(isLoadingDistricts: true, resetFailure: true);
          await _loadDistricts(divisionId);
        }
      case AddressCascadeFailure.thanas:
        final districtId = state.selectedDistrict;
        if (districtId != null) {
          state = state.copyWith(isLoadingThanas: true, resetFailure: true);
          await _loadThanas(districtId);
        }
      case AddressCascadeFailure.areas:
        final thanaId = state.selectedThana;
        if (thanaId != null) {
          state = state.copyWith(isLoadingAreas: true, resetFailure: true);
          await _loadAreas(thanaId);
        }
      case AddressCascadeFailure.zone:
        await selectArea(state.selectedArea);
      case null:
        return;
    }
  }
}
