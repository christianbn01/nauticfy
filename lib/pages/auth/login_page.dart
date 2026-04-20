import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';
import '../../../providers/auth_provider.dart';
import 'register_page.dart';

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
    // Usamos watch para reaccionar a los cambios de isLoading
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

            // Logo provisional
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
            CustomTextField(
              controller: _emailController,
              hintText: 'Email',
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.email_outlined, // Un toque extra de UI
            ),
            const SizedBox(height: 20),
            CustomTextField(
              controller: _passwordController,
              hintText: 'Contraseña',
              obscureText: true,
              prefixIcon: Icons.lock_outline,
            ),

            const SizedBox(height: 30),

            // Botón de Login Normal
            authProvider.isLoading
                ? CircularProgressIndicator(color: colorScheme.primary)
                : PrimaryButton(
              text: 'Iniciar Sesión',
              onPressed: () async {
                try {
                  await authProvider.signIn(_emailController.text, _passwordController.text);
                  // Aquí podrías añadir la navegación al Home si el login es exitoso
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e'), backgroundColor: colorScheme.error),
                    );
                  }
                }
              },
            ),

            const SizedBox(height: 40),

            // --- NUEVA SECCIÓN: DIVISOR Y GOOGLE ---
            Row(
              children: [
                Expanded(child: Divider(color: colorScheme.outline.withOpacity(0.5))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text('O continúa con', style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.bold,),
                  ),
                ),
                Expanded(child: Divider(color: colorScheme.outline.withOpacity(0.5))),
              ],
            ),

            const SizedBox(height: 30),

            // Botón de Google
            GestureDetector(
              onTap: authProvider.isLoading
                  ? null
                  : () async {
                try {
                  await authProvider.signInWithGoogle();
                  // Si el login es exitoso, el Provider actualizará el estado y podrías navegar
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('Error con Google: $e'),
                          backgroundColor: colorScheme.error
                      ),
                    );
                  }
                }
              },
              child: _buildSocialButton(
                assetPath: 'assets/icons/google.png', // Asegúrate de tener este asset
                theme: theme,
                isLoading: authProvider.isLoading,
              ),
            ),

            const SizedBox(height: 40),

            // Link a Registro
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
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Widget auxiliar para el botón social
  Widget _buildSocialButton({required String assetPath, required ThemeData theme, bool isLoading = false}) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(15),
        color: theme.colorScheme.surface,
      ),
      child: Image.asset(
        assetPath,
        height: 30,
        // Si no tienes el asset aún, usa un Icon provisional para que no rompa:
        errorBuilder: (context, error, stackTrace) => const Icon(Icons.account_circle, size: 30),
      ),
    );
  }
}