import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/config/theme/app_theme.dart';
import 'pages/example_screen/example_screen.dart';
import 'services/firebase_auth_service.dart';

void main() async {

  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  runApp(const MyApp());

}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Ocean Rent',
      theme: AppTheme.lightTheme,
      home: const ExampleScreen(),
    );
  }
}
