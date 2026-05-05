import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';
import '../../../providers/boat_provider.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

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

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      _firstNameController.text = user.firstName;
      _lastNameController.text = user.lastName;
      _phoneController.text = user.phoneNumber;
      _emailController.text = user.email;
      _selectedAssetImage = user.profileImageUrl;
      _selectedAssetLicense = user.nauticalLicense['document_url'];
    }
  }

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

  void _handleLogout() async {
    final authProvider = context.read<AuthProvider>();
    final boatProvider = context.read<BoatProvider>();
    final navigator = Navigator.of(context);

    await authProvider.signOut();
    boatProvider.clearSensitiveData();
    await boatProvider.fetchBoats();

    if (mounted) {
      navigator.pushNamedAndRemoveUntil('/', (route) => false);
    }
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("¿Cerrar sesión?"),
        content: const Text("Tendrás que volver a identificarte para realizar reservas."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar", style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _handleLogout();
            },
            child: const Text("Cerrar Sesión", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showAvatarSelector() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          height: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                  'Selecciona una foto',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
              ),
              const SizedBox(height: 20),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                  ),
                  itemCount: _availableAvatars.length,
                  itemBuilder: (context, index) {
                    final path = _availableAvatars[index];
                    return GestureDetector(
                      onTap: () {
                        setState(() => _selectedAssetImage = path);
                        Navigator.pop(context);
                      },
                      child: CircleAvatar(
                        backgroundImage: path.startsWith('assets/')
                            ? AssetImage(path) as ImageProvider
                            : NetworkImage(path),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPDFSelector() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          height: 350,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Selecciona tu licencia', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),
              Expanded(
                child: ListView.builder(
                  itemCount: _availablePDFs.length,
                  itemBuilder: (context, index) {
                    final path = _availablePDFs[index];
                    final name = path.split('/').last;
                    return ListTile(
                      leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                      title: Text(name),
                      onTap: () {
                        setState(() => _selectedAssetLicense = path);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Perfil'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 65,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    backgroundImage: _selectedAssetImage != null && _selectedAssetImage!.isNotEmpty
                        ? (_selectedAssetImage!.startsWith('assets/')
                        ? AssetImage(_selectedAssetImage!) as ImageProvider
                        : NetworkImage(_selectedAssetImage!))
                        : null,
                    child: (_selectedAssetImage == null || _selectedAssetImage!.isEmpty)
                        ? Icon(Icons.person, size: 65, color: theme.colorScheme.primary)
                        : null,
                  ),
                  GestureDetector(
                    onTap: _showAvatarSelector,
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: theme.colorScheme.primary,
                      child: const Icon(Icons.edit, size: 20, color: Colors.white),
                    ),
                  ),
                ],
              ),
// ...
              if (authProvider.user?.role == 'admin') ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.red, width: 1),
                  ),
                  child: const Text(
                    'ADMINISTRADOR',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.red),
                  ),
                ),
              ],
              const SizedBox(height: 30),
              CustomTextField(
                controller: _emailController,
                hintText: 'Email',
                prefixIcon: Icons.email_outlined,
                enabled: false,
              ),
              const SizedBox(height: 15),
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
              const SizedBox(height: 30),
              const Divider(),
              const SizedBox(height: 20),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text("Licencia Náutica", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 10),
              ListTile(
                tileColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                leading: const Icon(Icons.picture_as_pdf),
                title: Text(_selectedAssetLicense != null ? _selectedAssetLicense!.split('/').last : "Seleccionar licencia"),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: _showPDFSelector,
              ),
              const SizedBox(height: 40),
              authProvider.isLoading
                  ? const CircularProgressIndicator()
                  : PrimaryButton(
                text: 'Guardar Cambios',
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    try {
                      await authProvider.updateUserData(
                        firstName: _firstNameController.text.trim(),
                        lastName: _lastNameController.text.trim(),
                        phoneNumber: _phoneController.text.trim(),
                        assetLicensePath: _selectedAssetLicense,
                        assetImagePath: _selectedAssetImage,
                      );

                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Perfil actualizado correctamente'),
                            backgroundColor: Colors.green,
                          ),
                        );
                        Navigator.pop(context);
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                        );
                      }
                    }
                  }
                },
              ),
              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _showLogoutConfirmation(context),
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text("Cerrar Sesión", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}