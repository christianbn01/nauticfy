import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';
import '../../../providers/auth_provider.dart';
import 'register_page.dart'; // Importante importar la nueva página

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
            Text('Inicie Sesión', style: theme.textTheme.displayLarge),
            const SizedBox(height: 40),
            Container(
              width: 150, height: 150,
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text('R', style: theme.textTheme.displayLarge?.copyWith(
                    color: colorScheme.secondary, fontSize: 80)),
              ),
            ),
            const SizedBox(height: 50),
            CustomTextField(controller: _emailController, hintText: 'Email', keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 20),
            CustomTextField(controller: _passwordController, hintText: 'Contraseña', obscureText: true),
            const SizedBox(height: 30),
            authProvider.isLoading
                ? CircularProgressIndicator(color: colorScheme.primary)
                : PrimaryButton(
              text: 'Iniciar Sesión',
              onPressed: () async {
                try {
                  await authProvider.signIn(_emailController.text, _passwordController.text);
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: colorScheme.error),
                  );
                }
              },
            ),
            const SizedBox(height: 40),
            // ... (Divisores y Social Buttons)
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('¿No tienes una cuenta? ', style: theme.textTheme.bodyMedium),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const RegisterPage()),
                  ),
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
}