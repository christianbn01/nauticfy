import 'package:flutter/material.dart';
import 'package:ocean_rent/core/config/theme/app_theme.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/custom_text_field.dart';

class ExampleScreen extends StatelessWidget {
  const ExampleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Design System Showcase', style: textTheme.displayMedium?.copyWith(color: AppColors.primary)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // TÍTULO PRINCIPAL (Montserrat Bold 32)
            Text(
              'Componentes Reutilizables',
              style: textTheme.displayLarge,
            ),
            const SizedBox(height: 30),

            // SUBTÍTULOS DE SECCIÓN
            Text(
                'CAMPOS DE TEXTO',
                style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold, letterSpacing: 1.2)
            ),
            const SizedBox(height: 15),

            CustomTextField(
              controller: TextEditingController(),
              hintText: 'Email',
              prefixIcon: Icons.email_outlined,
            ),

            // Resto de campos

            const SizedBox(height: 40),

            Text(
                'BOTONES',
                style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold, letterSpacing: 1.2)
            ),
            const SizedBox(height: 15),

            PrimaryButton(
              text: 'Iniciar Sesión',
              onPressed: () {},
            ),

            const SizedBox(height: 40),

            // PIE DE PÁGINA (Dorado Sunset Gold)
            Center(
              child: Text(
                'Los colores y bordes se aplican desde AppTheme',
                style: textTheme.bodySmall?.copyWith(
                    color: AppColors.accent,
                    fontStyle: FontStyle.italic
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}