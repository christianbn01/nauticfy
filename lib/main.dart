import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:ocean_rent/providers/category_provider.dart';
import 'package:provider/provider.dart';
import 'package:ocean_rent/providers/auth_provider.dart';
import 'package:ocean_rent/providers/boat_provider.dart';
import 'core/config/theme/app_theme.dart';
import 'package:ocean_rent/pages/users/inventory_page.dart';
import 'package:ocean_rent/pages/auth/login_page.dart';
import 'package:ocean_rent/pages/admin/admin_inventory_page.dart';
import 'package:ocean_rent/pages/admin/admin_boat_edit_page.dart';
import 'package:ocean_rent/pages/admin/boat_details_page.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await initializeDateFormatting('es_ES', null);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => BoatProvider()),
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Ocean Rent',
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      routes: {
        '/': (context) => const InventoryPage(),
        '/login': (context) => const LoginPage(),
        '/admin_inventory': (context) => const AdminInventoryPage(),
        '/details': (context) => const BoatDetailsPage(),
        '/edit': (context) => const AdminBoatEditPage(),
      },
    );
  }
}