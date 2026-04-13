import 'package:flutter/material.dart';
import 'core/config/theme/app_theme.dart';
import 'core/common/pages/example_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RentBoat App',
      // Tu tema global
      theme: AppTheme.lightTheme,
      // Ahora sí llamamos a tu pantalla de ejemplo
      home: const ExampleScreen(),
    );
  }
}