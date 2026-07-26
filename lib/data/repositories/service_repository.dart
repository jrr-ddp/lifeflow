import 'package:isar_community/isar.dart';
import 'package:uuid/uuid.dart';
import '../local/isar_service.dart';
import '../models/service_record.dart';
import '../models/asset.dart';
import '../../services/notifications/notification_service.dart';

class ServiceRepository {
  final _uuid = const Uuid();

  Future<List<ServiceRecord>> getAll() async {
    final isar = IsarService.db;
    return await isar.serviceRecords.where().sortByLastServiceDate().findAll();
  }

  Future<List<ServiceRecord>> getByAsset(int assetId) async {
    final isar = IsarService.db;
    return await isar.serviceRecords
        .filter()
        .assetIdEqualTo(assetId)
        .sortByLastServiceDate()
        .findAll();
  }

  Future<List<ServiceRecord>> getUpcoming(int days) async {
    final isar = IsarService.db;
    final now = DateTime.now();
    final future = now.add(Duration(days: days));

    // ✅ Get all services and filter manually (can't use .between() on nullable field)
    final allServices = await isar.serviceRecords.where().findAll();

    return allServices
        .where(
          (service) =>
              service.nextDueDate != null &&
              service.nextDueDate!.isAfter(now) &&
              service.nextDueDate!.isBefore(future),
        )
        .toList()
      ..sort((a, b) => a.nextDueDate!.compareTo(b.nextDueDate!));
  }

  Future<ServiceRecord?> getById(int id) async {
    final isar = IsarService.db;
    return await isar.serviceRecords.get(id);
  }

  Future<ServiceRecord> create(ServiceRecord service) async {
    final isar = IsarService.db;
    service.uid = _uuid.v4();
    service.createdAt = DateTime.now();
    service.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.serviceRecords.put(service);
    });

    // ✅ Schedule notification only for recurring services
    if (service.nextDueDate != null &&
        service.nextDueDate!.isAfter(DateTime.now())) {
      await NotificationService.instance.scheduleServiceReminder(service);
    }

    return service;
  }

  Future<ServiceRecord> update(ServiceRecord service) async {
    final isar = IsarService.db;
    service.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.serviceRecords.put(service);
    });

    // Reschedule notifications (cancel both 7-day and due date notifications)
    await NotificationService.instance.cancelNotification(service.id + 30000);
    await NotificationService.instance.cancelNotification(service.id + 40000);

    // ✅ Only schedule if recurring service with future due date
    if (service.nextDueDate != null &&
        service.nextDueDate!.isAfter(DateTime.now())) {
      await NotificationService.instance.scheduleServiceReminder(service);
    }

    return service;
  }

  Future<void> delete(int id) async {
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.serviceRecords.delete(id);
    });

    // Cancel notifications (both 7-day and due date)
    await NotificationService.instance.cancelNotification(id + 30000);
    await NotificationService.instance.cancelNotification(id + 40000);
  }
}

// Asset Repository (unchanged)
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

  Future<Asset> create(Asset asset) async {
    final isar = IsarService.db;
    asset.uid = _uuid.v4();
    asset.createdAt = DateTime.now();
    asset.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.assets.put(asset);
    });

    return asset;
  }

  Future<Asset> update(Asset asset) async {
    final isar = IsarService.db;
    asset.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.assets.put(asset);
    });

    return asset;
  }

  Future<void> delete(int id) async {
    final isar = IsarService.db;

    // Delete all service records associated with this asset
    final services = await isar.serviceRecords
        .filter()
        .assetIdEqualTo(id)
        .findAll();

    await isar.writeTxn(() async {
      // Delete the asset
      await isar.assets.delete(id);

      // Delete all related service records
      for (final service in services) {
        await isar.serviceRecords.delete(service.id);
        // Cancel notifications for deleted services
        await NotificationService.instance.cancelNotification(
          service.id + 30000,
        );
        await NotificationService.instance.cancelNotification(
          service.id + 40000,
        );
      }
    });
  }
}
