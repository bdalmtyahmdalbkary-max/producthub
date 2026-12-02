import 'package:flutter/material.dart';

import 'app.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  // Required before using plugins (SharedPreferences) in main().
  WidgetsFlutterBinding.ensureInitialized();

  final storage = await StorageService.create();

  runApp(ProductHubApp(storage: storage));
}