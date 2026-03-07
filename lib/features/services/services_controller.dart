import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/service_repository.dart';
import '../../data/models/asset.dart';
import '../../data/models/service_record.dart';

class ServicesState {
  final List<Asset> assets;
  final List<ServiceRecord> services;
  final bool isLoading;
  final String? error;

  ServicesState({
    this.assets = const [],
    this.services = const [],
    this.isLoading = false,
    this.error,
  });

  ServicesState copyWith({
    List<Asset>? assets,
    List<ServiceRecord>? services,
    bool? isLoading,
    String? error,
  }) {
    return ServicesState(
      assets: assets ?? this.assets,
      services: services ?? this.services,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  List<ServiceRecord> servicesForAsset(int assetId) {
    return services.where((s) => s.assetId == assetId).toList()
      ..sort((a, b) => b.lastServiceDate.compareTo(a.lastServiceDate));
  }

  //Filter out one-time services (nextDueDate == null)
  List<ServiceRecord> get upcomingServices {
    final now = DateTime.now();
    return services
        .where(
          (s) =>
              s.nextDueDate != null && //Only recurring services
              s.nextDueDate!.isAfter(now),
        )
        .toList()
      ..sort((a, b) => a.nextDueDate!.compareTo(b.nextDueDate!));
  }

  //Filter out one-time services (nextDueDate == null)
  List<ServiceRecord> get overdueServices {
    final now = DateTime.now();
    return services
        .where(
          (s) =>
              s.nextDueDate != null && //Only recurring services
              s.nextDueDate!.isBefore(now),
        )
        .toList()
      ..sort((a, b) => a.nextDueDate!.compareTo(b.nextDueDate!));
  }

  Map<AssetGroup, List<Asset>> get assetsByGroup {
    final grouped = <AssetGroup, List<Asset>>{};
    for (var asset in assets) {
      if (!grouped.containsKey(asset.group)) {
        grouped[asset.group] = [];
      }
      grouped[asset.group]!.add(asset);
    }
    return grouped;
  }
}

class ServicesController extends StateNotifier<ServicesState> {
  ServicesController() : super(ServicesState());

  final _assetRepo = AssetRepository();
  final _serviceRepo = ServiceRepository();

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final assets = await _assetRepo.getAll();
      final services = await _serviceRepo.getAll();

      state = state.copyWith(
        assets: assets,
        services: services,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> updateService(ServiceRecord service) async {
    try {
      final repo = ServiceRepository();
      await repo.update(service);
      await loadData(); // Reload all data
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteAsset(int id) async {
    try {
      // Delete all services for this asset first
      final services = state.services.where((s) => s.assetId == id).toList();
      for (var service in services) {
        await _serviceRepo.delete(service.id);
      }

      // Then delete the asset
      await _assetRepo.delete(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteService(int id) async {
    try {
      await _serviceRepo.delete(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final servicesProvider =
    StateNotifierProvider<ServicesController, ServicesState>(
      (ref) => ServicesController(),
    );
