import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import '../local/isar_service.dart';
import '../models/service_record.dart';
import '../models/asset.dart';

class ServiceRepository {
  final _uuid = const Uuid();

  Future<List<ServiceRecord>> getAll() async {
    final isar = IsarService.db;
    return await isar.serviceRecords.where().sortByNextDueDate().findAll();
  }

  Future<List<ServiceRecord>> getByAsset(int assetId) async {
    final isar = IsarService.db;
    return await isar.serviceRecords
        .filter()
        .assetIdEqualTo(assetId)
        .sortByNextDueDate()
        .findAll();
  }

  Future<List<ServiceRecord>> getUpcoming(int days) async {
    final isar = IsarService.db;
    final now = DateTime.now();
    final future = now.add(Duration(days: days));

    return await isar.serviceRecords
        .filter()
        .nextDueDateBetween(now, future)
        .sortByNextDueDate()
        .findAll();
  }

  Future<ServiceRecord?> getById(int id) async {
    final isar = IsarService.db;
    return await isar.serviceRecords.get(id);
  }

  Future<void> create(ServiceRecord service) async {
    final isar = IsarService.db;
    service.uid = _uuid.v4();
    service.createdAt = DateTime.now();
    service.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.serviceRecords.put(service);
    });
  }

  Future<void> update(ServiceRecord service) async {
    final isar = IsarService.db;
    service.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.serviceRecords.put(service);
    });
  }

  Future<void> delete(int id) async {
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.serviceRecords.delete(id);
    });
  }
}

// Asset Repository
class AssetRepository {
  final _uuid = const Uuid();

  Future<List<Asset>> getAll() async {
    final isar = IsarService.db;
    return await isar.assets.where().sortByName().findAll();
  }

  Future<List<Asset>> getByGroup(AssetGroup group) async {
    final isar = IsarService.db;
    return await isar.assets
        .filter()
        .groupEqualTo(group)
        .sortByName()
        .findAll();
  }

  Future<Asset?> getById(int id) async {
    final isar = IsarService.db;
    return await isar.assets.get(id);
  }

  Future<void> create(Asset asset) async {
    final isar = IsarService.db;
    asset.uid = _uuid.v4();
    asset.createdAt = DateTime.now();
    asset.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.assets.put(asset);
    });
  }

  Future<void> update(Asset asset) async {
    final isar = IsarService.db;
    asset.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.assets.put(asset);
    });
  }

  Future<void> delete(int id) async {
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.assets.delete(id);
    });
  }
}
