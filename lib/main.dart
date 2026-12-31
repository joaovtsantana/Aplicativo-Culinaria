import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'core/config/app_config.dart';
import 'database/local_database.dart';
import 'features/auth/presentation/pages/auth_page.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalDatabase.instance.database;
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabasePublishableKey,
  );
  runApp(const RecipeApp());
}

class RecipeApp extends StatelessWidget {
  const RecipeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Recipe Finder',
      theme: AppTheme.light(),
      home: const AuthPage(),
    );
  }
}
