import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';

class AdminUserDetailPage extends StatefulWidget {
  final String uid;
  final Map<String, dynamic> userData;

  const AdminUserDetailPage({super.key, required this.uid, required this.userData});

  @override
  State<AdminUserDetailPage> createState() => _AdminUserDetailPageState();
}

class _AdminUserDetailPageState extends State<AdminUserDetailPage> {
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  late String _selectedRole;
  bool _isLoading = false;

  final Map<String, String> _roleTranslations = {
    'customer': 'CLIENTE',
    'admin': 'ADMINISTRADOR',
  };

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController(text: widget.userData['firstname'] ?? '');
    _lastNameController = TextEditingController(text: widget.userData['lastname'] ?? '');
    _emailController = TextEditingController(text: widget.userData['email'] ?? '');
    _phoneController = TextEditingController(text: widget.userData['phoneNumber'] ?? '');
    _selectedRole = widget.userData['role'] ?? 'customer';
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String _translateLicenseStatus(String status) {
    final Map<String, String> translations = {
      'pending': 'PENDIENTE',
      'accepted': 'ACEPTADA',
      'rejected': 'RECHAZADA',
      'none': 'SIN DATOS',
      'verified': 'VERIFICADA',
    };
    return translations[status.toLowerCase()] ?? status.toUpperCase();
  }

  ImageProvider? _getUserImage(String? path) {
    if (path == null || path.isEmpty) return null;
    return path.startsWith('assets/') ? AssetImage(path) : NetworkImage(path) as ImageProvider;
  }

  Future<void> _updateUserRole() async {
    setState(() => _isLoading = true);
    try {
      final DocumentReference userDoc = FirebaseFirestore.instance.collection('users').doc(widget.uid);
      final DocumentReference adminDoc = FirebaseFirestore.instance.collection('admins').doc(widget.uid);

      final Map<String, dynamic> cleanData = {
        'firstname': _firstNameController.text.trim(),
        'lastname': _lastNameController.text.trim(),
        'email': _emailController.text.trim(),
        'phoneNumber': _phoneController.text.trim(),
        'role': _selectedRole,
        'profile_image_url': widget.userData['profile_image_url'] ?? '',
        'nautical_license': widget.userData['nautical_license'] ?? {
          'document_url': '',
          'rejection_reason': '',
          'status': 'none',
          'type': 'none',
        },
        'created_at': widget.userData['created_at'] ?? FieldValue.serverTimestamp(),
      };

      WriteBatch batch = FirebaseFirestore.instance.batch();

      if (_selectedRole == 'admin') {
        batch.set(adminDoc, cleanData);
        batch.delete(userDoc);
      } else {
        batch.set(userDoc, cleanData);
        batch.delete(adminDoc);
      }

      await batch.commit();
      if (mounted) Navigator.pop(context);

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? imageUrl = widget.userData['profile_image_url'];
    final licenseData = widget.userData['nautical_license'] ?? {};
    final String licenseStatus = licenseData['status'] ?? 'none';
    final Color roleColor = _selectedRole == 'admin' ? Colors.red : Colors.blue;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Editar rol', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            CircleAvatar(
              radius: 55,
              backgroundColor: roleColor.withValues(alpha: 0.1),
              backgroundImage: _getUserImage(imageUrl),
              child: (imageUrl == null || imageUrl.isEmpty) ? Icon(Icons.person, size: 55, color: roleColor) : null,
            ),
            const SizedBox(height: 30),

            AbsorbPointer(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: _cardDecoration(),
                child: Column(
                  children: [
                    CustomTextField(controller: _firstNameController, hintText: 'Nombre', prefixIcon: Icons.person_outline),
                    const SizedBox(height: 15),
                    CustomTextField(controller: _lastNameController, hintText: 'Apellidos', prefixIcon: Icons.badge_outlined),
                    const SizedBox(height: 15),
                    CustomTextField(controller: _emailController, hintText: 'Email', prefixIcon: Icons.email_outlined),
                    const SizedBox(height: 15),
                    CustomTextField(controller: _phoneController, hintText: 'Teléfono', prefixIcon: Icons.phone_android_outlined),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(20),
              decoration: _cardDecoration(),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text("Estado Licencia", style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      _badge(
                          _translateLicenseStatus(licenseStatus),
                          (licenseStatus == 'verified' || licenseStatus == 'accepted') ? Colors.green : Colors.orange
                      ),
                    ],
                  ),
                  const Divider(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text("Asignar Rol", style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      // Wrap previene el overflow permitiendo que los chips bajen de fila si es necesario
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.end,
                        children: ['customer', 'admin'].map((roleKey) {
                          return ChoiceChip(
                            label: Text(
                                _roleTranslations[roleKey]!,
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)
                            ),
                            selected: _selectedRole == roleKey,
                            selectedColor: roleKey == 'admin' ? Colors.red.shade100 : Colors.blue.shade100,
                            onSelected: (val) {
                              if (val) setState(() => _selectedRole = roleKey);
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            _isLoading
                ? const CircularProgressIndicator()
                : SizedBox(
                width: 220,
                child: PrimaryButton(text: 'GUARDAR CAMBIOS', onPressed: _updateUserRole)
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11)),
    );
  }
}