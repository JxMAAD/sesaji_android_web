import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'providers/admin_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/impact_notification_provider.dart';
import 'providers/listing_provider.dart';
import 'providers/request_provider.dart';
import 'providers/volunteer_provider.dart';
import 'router/app_router.dart';

void main() {
  final api = ApiClient();
  final auth = AuthProvider(api);
  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(create: (_) => ListingProvider(api)),
        ChangeNotifierProvider(create: (_) => RequestProvider(api)),
        ChangeNotifierProvider(create: (_) => VolunteerProvider(api)),
        ChangeNotifierProvider(create: (_) => ImpactNotificationProvider(api)),
        ChangeNotifierProvider(create: (_) => AdminProvider(api)),
      ],
      child: SesajiApp(auth: auth),
    ),
  );
}

class SesajiApp extends StatelessWidget {
  const SesajiApp({required this.auth, super.key});
  final AuthProvider auth;

  static const _forest = Color(0xFF124B3D);
  static const _paper = Color(0xFFF7F8F2);

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'SESAJI',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: _paper,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _forest,
        primary: _forest,
        secondary: const Color(0xFFED9859),
        surface: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: _paper,
        foregroundColor: _forest,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE3E8DF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _forest, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
    ),
    routerConfig: createAppRouter(auth),
  );
}
