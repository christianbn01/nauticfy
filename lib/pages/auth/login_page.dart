import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';
import '../../../providers/auth_provider.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          children: [
            SizedBox(height: size.height * 0.1),

            Text(
              'Inicie Sesión',
              style: theme.textTheme.displayLarge,
            ),

            const SizedBox(height: 40),

            // Logo central con colores del tema
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  'R',
                  style: theme.textTheme.displayLarge?.copyWith(
                    color: colorScheme.secondary,
                    fontSize: 80,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 50),

            CustomTextField(
              controller: _emailController,
              hintText: 'Email',
              keyboardType: TextInputType.emailAddress,
            ),

            const SizedBox(height: 20),

            CustomTextField(
              controller: _passwordController,
              hintText: 'Contraseña',
              obscureText: true,
            ),

            const SizedBox(height: 30),

            authProvider.isLoading
                ? CircularProgressIndicator(color: colorScheme.primary)
                : PrimaryButton(
              text: 'Iniciar Sesión',
              onPressed: () async {
                try {
                  await authProvider.signIn(
                    _emailController.text,
                    _passwordController.text,
                  );
                  // La lógica de navegación irá aquí
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: colorScheme.error,
                    ),
                  );
                }
              },
            ),

            const SizedBox(height: 40),

            Row(
              children: [
                Expanded(child: Divider(color: colorScheme.outline)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'Inicia Sesión con',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                Expanded(child: Divider(color: colorScheme.outline)),
              ],
            ),

            const SizedBox(height: 25),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _socialButton('assets/icons/google.png', theme),
              ],
            ),

            const SizedBox(height: 40),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('¿No tienes una cuenta? ', style: theme.textTheme.bodyMedium),
                GestureDetector(
                  onTap: () {},
                  child: Text(
                    'Regístrate',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.secondary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _socialButton(String assetPath, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.cardColor,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
          )
        ],
      ),
      child: Image.asset(assetPath, width: 30, height: 30),
    );
  }
}