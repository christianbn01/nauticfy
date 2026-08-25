import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';
import '../../../providers/boat_provider.dart';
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

  bool _uploadingLicense = false;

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

  // --- UI HELPERS ---

  void _showTopSnackBar(BuildContext context, String message, Color color) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: EdgeInsets.only(bottom: MediaQuery.of(context).size.height - 160, right: 20, left: 20),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // --- VALIDACIONES ---

  String? _validateOnlyLetters(String? value) {
    if (value == null || value.trim().isEmpty) return 'Campo obligatorio';
    if (!RegExp(r"^[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]+$").hasMatch(value)) return 'Solo letras';
    return null;
  }

  String? _validateOnlyNumbers(String? value) {
    if (value == null || value.trim().isEmpty) return 'Campo obligatorio';
    if (!RegExp(r"^[0-9]+$").hasMatch(value)) return 'Solo números';
    return null;
  }

  // --- GESTIÓN DE LICENCIA ---

  String _licenseFileName(String? urlOrPath) {
    if (urlOrPath == null || urlOrPath.isEmpty) return "No hay archivo";
    final withoutQuery = urlOrPath.split('?').first;
    final decoded = Uri.decodeComponent(withoutQuery);
    return decoded.split('/').last;
  }

  void _showLicenseManager() {
    final authProvider = context.read<AuthProvider>();
    final license = authProvider.user?.nauticalLicense;
    final String status = (license?['document_url'] == null || license?['document_url'] == '') ? 'none' : (license?['status'] ?? 'none');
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
            _buildLicenseStatusCard(statusLabel, statusColor, status, reason),
            const Spacer(),
            _buildChangeLicenseButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildLicenseStatusCard(String label, Color color, String status, String reason) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.grey.withValues(alpha:0.1), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.description, color: Color(0xFF0D233D)),
              const SizedBox(width: 15),
              Expanded(child: Text(_licenseFileName(_selectedAssetLicense), style: const TextStyle(fontWeight: FontWeight.w500))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: color.withValues(alpha:0.2), borderRadius: BorderRadius.circular(8)),
                child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 10)),
              ),
            ],
          ),
          if (status == 'rejected' && reason.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text("Motivo: $reason", style: const TextStyle(color: Colors.red, fontSize: 12)),
          ],
        ],
      ),
    );
  }

  Widget _buildChangeLicenseButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () { Navigator.pop(context); _pickAndUploadLicense(); },
        icon: const Icon(Icons.upload_file),
        label: const Text("Cambiar Licencia"),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0D233D),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  // Sube el PDF de la licencia náutica del usuario a Firebase Storage
  // (antes solo se podía "elegir" entre dos PDFs de ejemplo bundleados en la
  // app, sin subir ningún documento real).
  Future<void> _pickAndUploadLicense() async {
    final authProvider = context.read<AuthProvider>();
    final uid = authProvider.user?.uid;
    if (uid == null) return;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.single;
    const maxSizeBytes = 10 * 1024 * 1024; // 10 MB
    if (file.size > maxSizeBytes) {
      if (!mounted) return;
      _showTopSnackBar(context, 'El archivo supera el tamaño máximo (10 MB).', Colors.red);
      return;
    }

    final bytes = file.bytes;
    if (bytes == null) {
      if (!mounted) return;
      _showTopSnackBar(context, 'No se pudo leer el archivo seleccionado.', Colors.red);
      return;
    }

    setState(() => _uploadingLicense = true);
    try {
      final ref = FirebaseStorage.instance
          .ref('licenses/$uid/${DateTime.now().millisecondsSinceEpoch}_${file.name}');
      await ref.putData(bytes, SettableMetadata(contentType: 'application/pdf'));
      final url = await ref.getDownloadURL();
      if (!mounted) return;
      setState(() => _selectedAssetLicense = url);
    } catch (e) {
      if (!mounted) return;
      _showTopSnackBar(context, 'Error al subir el documento: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _uploadingLicense = false);
    }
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
              _buildAvatarSection(theme),
              if (authProvider.user?.role == 'admin') _buildAdminBadge(),
              const SizedBox(height: 30),
              CustomTextField(controller: _emailController, hintText: 'Email', prefixIcon: Icons.email_outlined, enabled: false),
              const SizedBox(height: 15),
              CustomTextField(controller: _firstNameController, hintText: 'Nombre', prefixIcon: Icons.person_outline, validator: _validateOnlyLetters),
              const SizedBox(height: 15),
              CustomTextField(controller: _lastNameController, hintText: 'Apellidos', prefixIcon: Icons.badge_outlined, validator: _validateOnlyLetters),
              const SizedBox(height: 15),
              CustomTextField(controller: _phoneController, hintText: 'Teléfono', prefixIcon: Icons.phone_android_outlined, keyboardType: TextInputType.phone, validator: _validateOnlyNumbers),
              const SizedBox(height: 30),
              _buildLicenseTile(theme),
              const SizedBox(height: 40),
              _buildActionButtons(authProvider),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarSection(ThemeData theme) {
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        CircleAvatar(
          radius: 65,
          backgroundColor: theme.colorScheme.primaryContainer,
          backgroundImage: (_selectedAssetImage != null && _selectedAssetImage!.isNotEmpty) ? AssetImage(_selectedAssetImage!) : null,
          child: (_selectedAssetImage == null || _selectedAssetImage!.isEmpty) ? Icon(Icons.person, size: 65, color: theme.colorScheme.primary) : null,
        ),
        GestureDetector(
          onTap: _showAvatarPicker,
          child: CircleAvatar(radius: 20, backgroundColor: theme.colorScheme.primary, child: const Icon(Icons.edit, size: 20, color: Colors.white)),
        ),
      ],
    );
  }

  void _showAvatarPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        height: 250,
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 15, mainAxisSpacing: 15),
          itemCount: _availableAvatars.length,
          itemBuilder: (context, index) => GestureDetector(
            onTap: () { setState(() => _selectedAssetImage = _availableAvatars[index]); Navigator.pop(context); },
            child: CircleAvatar(backgroundImage: AssetImage(_availableAvatars[index])),
          ),
        ),
      ),
    );
  }

  Widget _buildAdminBadge() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(color: Colors.red.withValues(alpha:0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.red)),
      child: const Text('ADMINISTRADOR', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.red)),
    );
  }

  Widget _buildLicenseTile(ThemeData theme) {
    return ListTile(
      tileColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha:0.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      leading: _uploadingLicense
          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.picture_as_pdf),
      title: Text(_selectedAssetLicense == null ? "Seleccionar licencia" : _licenseFileName(_selectedAssetLicense)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: _uploadingLicense ? null : _showLicenseManager,
    );
  }

  Widget _buildActionButtons(AuthProvider authProvider) {
    return Column(
      children: [
        authProvider.isLoading
            ? const CircularProgressIndicator()
            : PrimaryButton(
          text: 'Guardar Cambios',
          onPressed: _handleSaveProfile,
        ),

        const SizedBox(height: 15),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _handleSignOut,
            icon: const Icon(Icons.logout, color: Colors.red),
            label: const Text(
              "Cerrar Sesión",
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      ],
    );
  }


  Future<void> _handleSaveProfile() async {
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
          final currentUser = auth.user;
          if (currentUser != null) {
            await notificationProv.sendLicenseNotification(currentUser);
          }
        }

        if (!mounted) return;
        _showTopSnackBar(context, 'Perfil actualizado correctamente', const Color(0xFF26A69A));
        Navigator.pop(context);
      } catch (e) {
        if (!mounted) return;
        _showTopSnackBar(context, 'Error al actualizar: $e', Colors.red);
      }
    }

  }

  Future<void> _handleSignOut() async {
    // 1. Mostramos el diálogo de confirmación y esperamos la respuesta
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: const Text('Cerrar Sesión'),
          content: const Text('¿Estás seguro de que quieres salir de tu cuenta?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Cerrar Sesión',
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      try {
        final auth = context.read<AuthProvider>();
        final boats = context.read<BoatProvider>();

        await auth.signOut();

        boats.clearSensitiveData();
        await boats.fetchBoats();

        if (!mounted) return;

        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      } catch (e) {
        if (!mounted) return;
        _showTopSnackBar(context, 'Error al cerrar sesión: $e', Colors.red);
      }
    }
  }
}