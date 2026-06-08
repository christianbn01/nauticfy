import 'package:flutter/material.dart';
import 'package:ocean_rent/pages/admin/admin_panel_page.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/boat_provider.dart';
import '../../services/notification_service.dart';
import 'register_page.dart';
import '../users/inventory_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  String? _errorMessage;

  void _handleNavigation(BuildContext context, AuthProvider authProvider) {
    final user = authProvider.user;
    if (user == null) return;

    context.read<BoatProvider>().fetchBoats();

    if (user.role == 'admin') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const AdminPanelPage()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const InventoryPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Text('Inicie Sesión', style: theme.textTheme.displayLarge),
            const SizedBox(height: 40),
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image.asset(
                    'assets/images/splash/logo_bg.png',
                    width: 150,
                    height: 150,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.directions_boat, size: 80, color: Colors.white),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 50),
            CustomTextField(
              controller: _emailController,
              hintText: 'Email',
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.email_outlined,
            ),
            const SizedBox(height: 20),
            CustomTextField(
              controller: _passwordController,
              hintText: 'Contraseña',
              obscureText: true,
              prefixIcon: Icons.lock_outline,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: colorScheme.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.error.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: colorScheme.error, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: colorScheme.error,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 30),
            authProvider.isLoading
                ? CircularProgressIndicator(color: colorScheme.primary)
                : PrimaryButton(
              text: 'Iniciar Sesión',
              onPressed: () async {
                setState(() => _errorMessage = null);

                final email = _emailController.text.trim();
                final password = _passwordController.text.trim();

                if (email.isEmpty) {
                  setState(() => _errorMessage = 'El correo no es válido');
                  return;
                }

                final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                if (!emailRegex.hasMatch(email)) {
                  setState(() => _errorMessage = 'El correo no es válido');
                  return;
                }

                if (password.isEmpty) {
                  setState(() => _errorMessage = 'La contraseña es incorrecta');
                  return;
                }

                try {
                  await authProvider.signIn(email, password);
                  if (context.mounted) {
                    NotificationService().initialize(context);
                    _handleNavigation(context, authProvider);
                  }
                } on fb.FirebaseAuthException catch (e) {
                  if (e.code == 'user-not-found' || e.code == 'invalid-email') {
                    setState(() => _errorMessage = 'El correo no es válido');
                  } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
                    setState(() => _errorMessage = 'La contraseña es incorrecta');
                  } else {
                    setState(() => _errorMessage = 'El correo no es válido');
                  }
                } catch (e) {
                  final errorString = e.toString().toLowerCase();
                  if (errorString.contains('user-not-found') || errorString.contains('invalid-email')) {
                    setState(() => _errorMessage = 'El correo no es válido');
                  } else {
                    setState(() => _errorMessage = 'La contraseña es incorrecta');
                  }
                }
              },
            ),
            const SizedBox(height: 40),
            Row(
              children: [
                Expanded(child: Divider(color: colorScheme.outline.withValues(alpha: 0.5))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'O continúa con',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: colorScheme.outline.withValues(alpha: 0.5))),
              ],
            ),
            const SizedBox(height: 30),
            GestureDetector(
              onTap: authProvider.isLoading
                  ? null
                  : () async {
                setState(() => _errorMessage = null);
                try {
                  await authProvider.signInWithGoogle();
                  if (!context.mounted || authProvider.user == null) return;

                  NotificationService().initialize(context);

                  _handleNavigation(context, authProvider);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error con Google: $e'), backgroundColor: colorScheme.error),
                    );
                  }
                }
              },
              child: _buildSocialButton(
                assetPath: 'assets/icons/google.png',
                theme: theme,
                isLoading: authProvider.isLoading,
              ),
            ),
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
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialButton(
      {required String assetPath, required ThemeData theme, bool isLoading = false}) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(15),
        color: theme.colorScheme.surface,
      ),
      child: Image.asset(
        assetPath,
        height: 30,
        errorBuilder: (context, error, stackTrace) =>
        const Icon(Icons.account_circle, size: 30),
      ),
    );
  }
}