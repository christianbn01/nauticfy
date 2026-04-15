import 'package:flutter/material.dart';
import '../../../../core/config/widgets/primary_button.dart';
import '../../../../core/config/widgets/custom_text_field.dart';

class ExampleScreen extends StatelessWidget {
  const ExampleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Usamos el color de fondo definido en tu AppTheme
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Design System Showcase'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Componentes Reutilizables',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 30),

            // --- SECCIÓN DE INPUTS ---
            const Text('CAMPOS DE TEXTO', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 15),
            const CustomTextField(
              hintText: 'Email',
              prefixIcon: Icons.email_outlined,
            ),
            const SizedBox(height: 15),
            const CustomTextField(
              hintText: 'Contraseña',
              isPassword: true,
              prefixIcon: Icons.lock_outline,
            ),
            const SizedBox(height: 15),
            const CustomTextField(
              hintText: 'Campo con Error',
              errorText: 'Este campo es obligatorio',
              prefixIcon: Icons.error_outline,
            ),

            const SizedBox(height: 40),

            // --- SECCIÓN DE BOTONES ---
            const Text('BOTONES', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 15),
            PrimaryButton(
              text: 'Iniciar Sesión',
              onPressed: () {
                print('Botón presionado');
              },
            ),
            const SizedBox(height: 15),
            PrimaryButton(
              text: 'Cargando...',
              isLoading: true,
              onPressed: () {},
            ),

            const SizedBox(height: 40),

            // --- PIE DE PÁGINA ---
            const Center(
              child: Text(
                'Los colores y bordes se aplican desde AppTheme',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ),
          ],
        ),
      ),
    );
  }
}