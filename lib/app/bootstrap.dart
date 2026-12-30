import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/providers/database_provider.dart';
import 'app.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Open the local database eagerly so schema creation errors surface at startup.
  final container = ProviderContainer();
  try {
    await SharedPreferences.getInstance();
    await container.read(databaseProvider).customStatement('SELECT 1');
  } finally {
    container.dispose();
  }

  runApp(const ProviderScope(child: LifeLogApp()));
}
