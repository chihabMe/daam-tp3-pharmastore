import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers/auth_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/client/client_dashboard.dart';
import 'screens/pharmacist/pharmacist_dashboard.dart';
import 'services/ssl_http_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureSslCertificate();
  runApp(const ProviderScope(child: PharmaStoreApp()));
}

class PharmaStoreApp extends ConsumerWidget {
  const PharmaStoreApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final settings = ref.watch(settingsProvider);

    return MaterialApp(
      title: 'PharmaStore',
      debugShowCheckedModeBanner: false,
      themeMode: settings.themeMode,
      locale: Locale(settings.languageCode),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0D9488),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF14B8A6),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: user == null
          ? const LoginScreen()
          : user.isPharmacist
          ? const PharmacistDashboardScreen()
          : const ClientDashboardScreen(),
    );
  }
}
