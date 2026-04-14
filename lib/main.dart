import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'core/config/theme/app_theme.dart';
import 'pages/example_screen/example_screen.dart';
import 'core/config/widgets/custom_text_field.dart';
import 'core/config/widgets/primary_button.dart';
import 'models/boat_model.dart';
import 'pages/home/home_page.dart';
import 'pages/home/widgets/home_card.dart';
import 'pages/home/widgets/home_header.dart';
import 'providers/auth_provider.dart';
import 'repository/user_repository.dart';
import 'services/firebase_auth_service.dart';
import 'widgets/AppButton.dart';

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
      // Tu tema global
      theme: AppTheme.lightTheme,
      // Ahora sí llamamos a tu pantalla de ejemplo
      home: const ExampleScreen(),
    );
  }
}