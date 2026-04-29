import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';
import '../../../providers/auth_provider.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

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
            Text('Crear Cuenta', style: theme.textTheme.displayLarge),
            const SizedBox(height: 40),
            Container(
              width: 120, height: 120,
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text('R', style: theme.textTheme.displayLarge?.copyWith(
                    color: colorScheme.secondary, fontSize: 60)),
              ),
            ),
            const SizedBox(height: 40),
            CustomTextField(controller: _emailController, hintText: 'Email', keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 20),
            CustomTextField(controller: _passwordController, hintText: 'Contraseña', obscureText: true),
            const SizedBox(height: 20),
            CustomTextField(controller: _confirmController, hintText: 'Confirmar Contraseña', obscureText: true),
            const SizedBox(height: 30),
            authProvider.isLoading
                ? CircularProgressIndicator(color: colorScheme.primary)
                : PrimaryButton(
              text: 'Registrarse',
              onPressed: () async {
                if (_passwordController.text != _confirmController.text) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Las contraseñas no coinciden')),
                  );
                  return;
                }
                try {
                  await authProvider.signUp(_emailController.text, _passwordController.text);
                  if (mounted) {
                    Navigator.pushReplacementNamed(context, '/profile');
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: colorScheme.error),
                  );
                }
              },
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('¿Ya tienes cuenta? ', style: theme.textTheme.bodyMedium),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Text(
                    'Inicia Sesión',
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