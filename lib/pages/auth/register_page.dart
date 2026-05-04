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
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  String? _selectedAssetLicense;
  String? _selectedAssetImage;

  final List<String> _availableAvatars = [
    'assets/images/profile/hombre.jpg',
    'assets/images/profile/mujer.jpg',
  ];

  final List<String> _availablePDFs = [
    'assets/licenses/PER.pdf',
    'assets/licenses/titulin.pdf',
  ];

  String? _validateOnlyLetters(String? value) {
    if (value == null || value.trim().isEmpty) return 'Campo obligatorio';
    final nameRegExp = RegExp(r"^[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]+$");
    if (!nameRegExp.hasMatch(value)) return 'Solo se admiten letras';
    return null;
  }

  String? _validateOnlyNumbers(String? value) {
    if (value == null || value.trim().isEmpty) return 'Campo obligatorio';
    final phoneRegExp = RegExp(r"^[0-9]+$");
    if (!phoneRegExp.hasMatch(value)) return 'Solo se admiten números';
    return null;
  }

  void _showAvatarSelector() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        height: 250,
        child: Column(
          children: [
            const Text('Selecciona un Avatar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _availableAvatars.map((path) => GestureDetector(
                onTap: () {
                  setState(() => _selectedAssetImage = path);
                  Navigator.pop(context);
                },
                child: CircleAvatar(radius: 40, backgroundImage: AssetImage(path),
                    child: _selectedAssetImage == path ? const Icon(Icons.check, color: Colors.white) : null),
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _showPDFSelector() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        height: 300,
        child: ListView.builder(
          itemCount: _availablePDFs.length,
          itemBuilder: (context, index) {
            final path = _availablePDFs[index];
            return ListTile(
              leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
              title: Text(path.split('/').last),
              onTap: () {
                setState(() => _selectedAssetLicense = path);
                Navigator.pop(context);
              },
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Registro')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              GestureDetector(
                onTap: _showAvatarSelector,
                child: CircleAvatar(
                  radius: 50,
                  backgroundImage: _selectedAssetImage != null ? AssetImage(_selectedAssetImage!) : null,
                  child: _selectedAssetImage == null ? const Icon(Icons.add_a_photo, size: 30) : null,
                ),
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: _firstNameController,
                hintText: 'Nombre',
                prefixIcon: Icons.person_outline,
                validator: _validateOnlyLetters,
              ),
              const SizedBox(height: 15),
              CustomTextField(
                controller: _lastNameController,
                hintText: 'Apellidos',
                prefixIcon: Icons.badge_outlined,
                validator: _validateOnlyLetters,
              ),
              const SizedBox(height: 15),
              CustomTextField(
                controller: _phoneController,
                hintText: 'Teléfono',
                prefixIcon: Icons.phone_android_outlined,
                keyboardType: TextInputType.phone,
                validator: _validateOnlyNumbers,
              ),
              const SizedBox(height: 15),
              CustomTextField(
                controller: _emailController,
                hintText: 'Email',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 15),
              CustomTextField(
                controller: _passwordController,
                hintText: 'Contraseña',
                prefixIcon: Icons.lock_outline,
                obscureText: true,
              ),
              const SizedBox(height: 15),
              CustomTextField(
                controller: _confirmController,
                hintText: 'Confirmar Contraseña',
                prefixIcon: Icons.lock_reset_outlined,
                obscureText: true,
              ),
              const SizedBox(height: 25),
              ListTile(
                tileColor: theme.colorScheme.surfaceVariant.withOpacity(0.4),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: const Icon(Icons.file_upload),
                title: Text(_selectedAssetLicense != null ? _selectedAssetLicense!.split('/').last : "Subir Licencia (PDF)"),
                onTap: _showPDFSelector,
              ),
              const SizedBox(height: 30),
              authProvider.isLoading
                  ? const CircularProgressIndicator()
                  : PrimaryButton(
                text: 'Finalizar Registro',
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    if (_passwordController.text != _confirmController.text) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Las contraseñas no coinciden')));
                      return;
                    }
                    try {
                      await authProvider.signUp(
                        email: _emailController.text.trim(),
                        password: _passwordController.text.trim(),
                        firstName: _firstNameController.text.trim(),
                        lastName: _lastNameController.text.trim(),
                        phoneNumber: _phoneController.text.trim(),
                      );

                      // Si el usuario seleccionó licencia o foto, actualizamos justo después del registro
                      if (_selectedAssetImage != null || _selectedAssetLicense != null) {
                        await authProvider.updateUserData(
                          firstName: _firstNameController.text.trim(),
                          lastName: _lastNameController.text.trim(),
                          phoneNumber: _phoneController.text.trim(),
                          assetImagePath: _selectedAssetImage,
                          assetLicensePath: _selectedAssetLicense,
                        );
                      }

                      if (mounted) {
                        Navigator.pushNamedAndRemoveUntil(context, '/inventory', (route) => false);
                      }
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}