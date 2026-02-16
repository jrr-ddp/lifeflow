import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:lifeflow/core/utils/encryption_service.dart';
import '../data/local/isar_service.dart';
import '../data/repositories/category_repository.dart';

Future<void> bootstrap(FutureOr<Widget> Function() builder) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Open DB once here before building the app
  await IsarService.open();

  await EncryptionService.instance.initialize();

  // Seed default categories on first run
  await CategoryRepository().seedDefaultCategories();

  // Now build and run the app
  runApp(await builder());
}
