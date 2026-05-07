import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:ocean_rent/pages/admin/admin_panel_page.dart';
import 'package:ocean_rent/pages/admin/admin_user_list_page.dart';
import 'package:ocean_rent/providers/review_provider.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:ocean_rent/providers/auth_provider.dart';
import 'package:ocean_rent/providers/boat_provider.dart';
import 'package:ocean_rent/providers/category_provider.dart';

import 'core/config/theme/app_theme.dart';
import 'package:ocean_rent/pages/users/profile_page.dart';
import 'package:ocean_rent/pages/users/inventory_page.dart';
import 'package:ocean_rent/pages/auth/register_page.dart';
import 'package:ocean_rent/pages/auth/login_page.dart';
import 'package:ocean_rent/pages/admin/admin_inventory_page.dart';
import 'package:ocean_rent/pages/admin/admin_boat_edit_page.dart';
import 'package:ocean_rent/pages/admin/boat_details_page.dart';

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
        ChangeNotifierProvider(create: (_) => ReviewProvider()),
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
      home: const AuthWrapper(),
      routes: {
        '/login': (context) => const LoginPage(),
        '/register': (context) => const RegisterPage(),
        '/inventory': (context) => const InventoryPage(),
        '/admin_inventory': (context) => const AdminInventoryPage(),
        '/admin_users': (context) => const AdminUsersManagementPage(), // Cambio aquí
        '/profile': (context) => const ProfilePage(),
        '/details': (context) => const BoatDetailsPage(),
        '/edit': (context) => const AdminBoatEditPage(),
        '/admin_panel' : (context) => const AdminPanelPage(),
      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (authProvider.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (authProvider.user == null) {
      return const InventoryPage();
    }

    if (authProvider.user!.role == 'admin') {
      return const AdminPanelPage();
    }

    return const InventoryPage();
  }
}