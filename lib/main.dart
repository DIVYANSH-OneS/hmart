import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_config.dart';
import 'repositories/local_mart_repository.dart';
import 'repositories/mart_repository.dart';
import 'repositories/supabase_mart_repository.dart';
import 'state/mart_store.dart';
import 'ui/customer/storefront_screen.dart';
import 'ui/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  MartRepository repository;

  if (AppConfig.isSupabaseConfigured) {
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        anonKey: AppConfig.supabaseAnonKey,
      );
      repository = SupabaseMartRepository(Supabase.instance.client);
    } catch (_) {
      repository = LocalMartRepository(prefs: prefs);
    }
  } else {
    repository = LocalMartRepository(prefs: prefs);
  }

  final store = MartStore(repository: repository, prefs: prefs);
  runApp(PetPoojaApp(store: store));
}

class PetPoojaApp extends StatefulWidget {
  const PetPoojaApp({
    super.key,
    required this.store,
  });

  final MartStore store;

  @override
  State<PetPoojaApp> createState() => _PetPoojaAppState();
}

class _PetPoojaAppState extends State<PetPoojaApp> {
  @override
  void dispose() {
    widget.store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: StorefrontScreen(store: widget.store),
    );
  }
}
