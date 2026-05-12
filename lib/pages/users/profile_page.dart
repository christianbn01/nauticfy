import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';
import '../../../providers/boat_provider.dart';
import '../../../core/config/theme/app_theme.dart';
import '../../providers/notification_provider.dart';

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

  final List<String> _availableLicenses = [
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

  void _showTopSnackBar(BuildContext context, String message, Color color) {
    // Verificamos antes de usar el context
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: EdgeInsets.only(
          bottom: MediaQuery.of(context).size.height - 160,
          right: 20,
          left: 20,
        ),
        duration: const Duration(seconds: 3),
      ),
    );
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

  void _showLicenseManager() {
    final authProvider = context.read<AuthProvider>();
    final license = authProvider.user?.nauticalLicense;

    final String status = (license?['document_url'] == null || license?['document_url'] == '')
        ? 'none'
        : (license?['status'] ?? 'none');

    final reason = license?['rejection_reason'] ?? '';

    Color statusColor;
    String statusLabel;
    switch (status) {
      case 'accepted': statusColor = Colors.green; statusLabel = "ACEPTADA"; break;
      case 'rejected': statusColor = Colors.red; statusLabel = "RECHAZADA"; break;
      case 'pending': statusColor = Colors.orange; statusLabel = "PENDIENTE"; break;
      default: statusColor = Colors.grey; statusLabel = "SIN SUBIR";
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(25),
        height: MediaQuery.of(context).size.height * 0.4,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Gestión de Licencia', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 25),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.description, color: Color(0xFF0D233D)),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Text(
                      _selectedAssetLicense != null ? _selectedAssetLicense!.split('/').last : "No hay archivo",
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(statusLabel, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10)),
                  ),
                ],
              ),
            ),
            if (status == 'rejected' && reason.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text("Motivo: $reason", style: const TextStyle(color: Colors.red, fontSize: 12)),
            ],
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _showLicenseAssetSelector();
                },
                icon: const Icon(Icons.upload_file),
                label: const Text("Cambiar Licencia"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D233D),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLicenseAssetSelector() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Selecciona tu licencia', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),
            ..._availableLicenses.map((path) => ListTile(
              leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
              title: Text(path.split('/').last),
              onTap: () {
                setState(() => _selectedAssetLicense = path);
                Navigator.pop(context);
              },
            )),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Mi Perfil'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Avatar Section
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 65,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    backgroundImage: (_selectedAssetImage != null && _selectedAssetImage!.isNotEmpty)
                        ? AssetImage(_selectedAssetImage!)
                        : null,
                    child: (_selectedAssetImage == null || _selectedAssetImage!.isEmpty)
                        ? Icon(Icons.person, size: 65, color: theme.colorScheme.primary)
                        : null,
                  ),
                  GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                        builder: (context) => Container(
                          padding: const EdgeInsets.all(20),
                          height: 300,
                          child: GridView.builder(
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 15, mainAxisSpacing: 15),
                            itemCount: _availableAvatars.length,
                            itemBuilder: (context, index) => GestureDetector(
                              onTap: () {
                                setState(() => _selectedAssetImage = _availableAvatars[index]);
                                Navigator.pop(context);
                              },
                              child: CircleAvatar(backgroundImage: AssetImage(_availableAvatars[index])),
                            ),
                          ),
                        ),
                      );
                    },
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: theme.colorScheme.primary,
                      child: const Icon(Icons.edit, size: 20, color: Colors.white),
                    ),
                  ),
                ],
              ),

              if (authProvider.user?.role == 'admin') ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.red, width: 1),
                  ),
                  child: const Text('ADMINISTRADOR',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.red),
                  ),
                ),
              ],

              const SizedBox(height: 30),

              CustomTextField(controller: _emailController, hintText: 'Email', prefixIcon: Icons.email_outlined, enabled: false),
              const SizedBox(height: 15),
              CustomTextField(controller: _firstNameController, hintText: 'Nombre', prefixIcon: Icons.person_outline, validator: _validateOnlyLetters),
              const SizedBox(height: 15),
              CustomTextField(controller: _lastNameController, hintText: 'Apellidos', prefixIcon: Icons.badge_outlined, validator: _validateOnlyLetters),
              const SizedBox(height: 15),
              CustomTextField(controller: _phoneController, hintText: 'Teléfono', prefixIcon: Icons.phone_android_outlined, keyboardType: TextInputType.phone, validator: _validateOnlyNumbers),

              const SizedBox(height: 30),
              const Divider(),
              const SizedBox(height: 20),
              const Align(alignment: Alignment.centerLeft, child: Text("Licencia Náutica", style: TextStyle(fontWeight: FontWeight.bold))),
              const SizedBox(height: 10),

              ListTile(
                tileColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                leading: const Icon(Icons.picture_as_pdf),
                title: Text(_selectedAssetLicense != null ? _selectedAssetLicense!.split('/').last : "Seleccionar licencia"),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: _showLicenseManager,
              ),

              const SizedBox(height: 40),

              authProvider.isLoading
                  ? const CircularProgressIndicator()
                  : PrimaryButton(
                text: 'Guardar Cambios',
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    try {
                      final auth = context.read<AuthProvider>();
                      final notificationProv = context.read<NotificationProvider>();

                      final String? oldLicense = auth.user?.nauticalLicense['document_url'];

                      await auth.updateUserData(
                        firstName: _firstNameController.text.trim(),
                        lastName: _lastNameController.text.trim(),
                        phoneNumber: _phoneController.text.trim(),
                        assetLicensePath: _selectedAssetLicense,
                        assetImagePath: _selectedAssetImage,
                      );

                      if (_selectedAssetLicense != null && _selectedAssetLicense != oldLicense) {
                        debugPrint("Detectado cambio de licencia. Enviando notificación...");

                        final currentUser = auth.user;
                        if (currentUser != null) {
                          await notificationProv.sendLicenseNotification(currentUser);
                          debugPrint("Notificación de licencia creada con éxito.");
                        } else {
                          debugPrint("Error: El usuario es nulo tras la actualización.");
                        }
                      }

                      if (!context.mounted) return;
                      _showTopSnackBar(context, 'Perfil actualizado correctamente', AppColors.secondary);
                      Navigator.pop(context);

                    } catch (e) {
                      debugPrint("Error en el proceso de guardado/notificación: $e");
                      if (!context.mounted) return;
                      _showTopSnackBar(context, 'Error: $e', Colors.red);
                    }
                  }
                },
              ),

              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final auth = context.read<AuthProvider>();
                    final boats = context.read<BoatProvider>();
                    await auth.signOut();
                    boats.clearSensitiveData();
                    await boats.fetchBoats();

                    if (!context.mounted) return;
                    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                  },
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