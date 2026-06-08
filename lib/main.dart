import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:ocean_rent/pages/admin/admin_bookings_page.dart';
import 'package:ocean_rent/pages/admin/admin_panel_page.dart';
import 'package:ocean_rent/pages/admin/admin_user_list_page.dart';
import 'package:ocean_rent/pages/admin/admin_user_licenses_page.dart';
import 'package:ocean_rent/pages/admin/notifications_page.dart';
import 'package:ocean_rent/providers/notification_provider.dart';
import 'package:ocean_rent/providers/review_provider.dart';
import 'package:ocean_rent/services/notification_service.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:ocean_rent/providers/auth_provider.dart';
import 'package:ocean_rent/providers/boat_provider.dart';
import 'package:ocean_rent/providers/category_provider.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'core/config/theme/app_theme.dart';
import 'package:ocean_rent/pages/users/profile_page.dart';
import 'package:ocean_rent/pages/users/inventory_page.dart';
import 'package:ocean_rent/pages/auth/register_page.dart';
import 'package:ocean_rent/pages/auth/login_page.dart';
import 'package:ocean_rent/pages/admin/admin_inventory_page.dart';
import 'package:ocean_rent/pages/admin/admin_boat_edit_page.dart';
import 'package:ocean_rent/pages/admin/boat_details_page.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await initializeDateFormatting('es_ES', null);
  tz.initializeTimeZones();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => BoatProvider()),
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
        ChangeNotifierProvider(create: (_) => ReviewProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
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
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Ocean Rent',
      theme: AppTheme.lightTheme,
      home: const AuthWrapper(),
      routes: {
        '/login': (context) => const LoginPage(),
        '/register': (context) => const RegisterPage(),
        '/profile': (context) => const ProfilePage(),
        '/inventory': (context) => const InventoryPage(),
        '/details': (context) => const BoatDetailsPage(),
        '/admin_panel': (context) => const AdminPanelPage(),
        '/admin_inventory': (context) => const AdminInventoryPage(),
        '/admin_users': (context) => const AdminUserListPage(),
        '/admin_licenses': (context) => const AdminUserLicensesPage(),
        '/admin_bookings': (context) {
          final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
          final selectedDate = args?['selectedDate'] as DateTime?;
          return AdminBookingsPage(selectedDate: selectedDate);
        },
        '/edit': (context) => const AdminBoatEditPage(),
        '/notifications': (context) => const NotificationsPage(),
      },
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  String? _lastUid;

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;

    if (user?.uid != _lastUid) {
      _lastUid = user?.uid;

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;

        final notificationProvider = context.read<NotificationProvider>();

        if (user != null) {
          try {
            final String collection = user.role == 'admin' ? 'admins' : 'users';
            final userRef = FirebaseFirestore.instance.collection(collection).doc(user.uid);

            notificationProvider.initialize(userRef);

            if (user.role != 'admin') {
              await NotificationService().initialize(context);

              NotificationService().onNotificationOpened = (bookingId) {
                navigatorKey.currentState?.pushNamed(
                    '/notifications',
                    arguments: {'expandedBookingId': bookingId}
                );
              };
            }
          } catch (e) {
            debugPrint("Error inicializando servicios de usuario: $e");
          }
        } else {
          notificationProvider.stopListening();
        }
      });
    }

    if (user == null) {
      return const InventoryPage();
    }

    if (user.role == 'admin') {
      return const AdminPanelPage();
    }

    return const InventoryPage();
  }
}