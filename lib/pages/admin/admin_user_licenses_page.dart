import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/rendering.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:provider/provider.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';
import '../../../providers/auth_provider.dart';
import '../../core/config/license_hierarchy.dart';

class AdminUserLicensesPage extends StatefulWidget {
  const AdminUserLicensesPage({super.key});

  @override
  State<AdminUserLicensesPage> createState() => _AdminUserLicensesPageState();
}

class _AdminUserLicensesPageState extends State<AdminUserLicensesPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ScrollController _scrollController = ScrollController();
  final Color customBlue = const Color(0xFF0A2342);
  bool _isFabVisible = true;

  final List<String> _licenseTypes = LicenseHierarchy.allLicenses;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _scrollController.addListener(() {
      if (_scrollController.position.userScrollDirection == ScrollDirection.reverse) {
        if (_isFabVisible) setState(() => _isFabVisible = false);
      } else if (_scrollController.position.userScrollDirection == ScrollDirection.forward) {
        if (!_isFabVisible) setState(() => _isFabVisible = true);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _updateLicenseStatus(String userId, String status, {String? reason, String? description, String? licenseType}) async {
    try {
      final Map<String, dynamic> updates = {
        'nautical_license.status': status,
        'nautical_license.rejection_reason': status == 'pending' ? FieldValue.delete() : reason,
        'nautical_license.rejection_description': status == 'pending' ? FieldValue.delete() : description,
      };

      if (status == 'accepted' && licenseType != null) {
        updates['nautical_license.type'] = licenseType;
      } else if (status == 'pending') {
        updates['nautical_license.type'] = FieldValue.delete();
      }

      await _firestore.collection('users').doc(userId).update(updates);

      if (status != 'pending') {
        _sendNotificationToUser(userId, status, reason);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Estado actualizado: $status"), backgroundColor: customBlue),
        );
      }
    } catch (e) {
      debugPrint("Error actualizando licencia: $e");
    }
  }

  void _sendNotificationToUser(String userId, String status, String? reason) {
    final auth = context.read<AuthProvider>();

    final userRef = _firestore.collection('users').doc(userId);
    final adminRef = _firestore.collection('admins').doc(auth.user?.uid);

    String message = status == 'accepted'
        ? "Tu licencia náutica ha sido aceptada. ¡Ya puedes reservar!"
        : "Tu licencia ha sido rechazada. Motivo: $reason";

    _firestore.collection('notifications').add({
      'title': status == 'accepted' ? 'Licencia Aprobada' : 'Licencia Rechazada',
      'body': message,
      'category': 'system',
      'sender_id': adminRef,
      'recipients_id': [userRef],
      'readBy': [],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text("Validación de Licencias"),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: "Pendientes"), Tab(text: "Revisadas")],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLicenseList(isPending: true),
          _buildLicenseList(isPending: false),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _buildHomeFab(),
    );
  }

  Widget _buildLicenseList({required bool isPending}) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('users')
          .where('nautical_license.status', whereIn: isPending ? ['pending'] : ['accepted', 'rejected'])
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text("Error al cargar datos"));
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return Center(child: Text(isPending ? "No hay licencias pendientes" : "No hay licencias revisadas"));
        }

        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 80),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final userData = docs[index].data() as Map<String, dynamic>;
            final userId = docs[index].id;
            return _buildLicenseCard(userId, userData, isPending);
          },
        );
      },
    );
  }

  Widget _buildLicenseCard(String userId, Map<String, dynamic> userData, bool isPendingTab) {
    final license = userData['nautical_license'] as Map<String, dynamic>;
    final String docPath = license['document_url'] ?? '';
    final String status = license['status'] ?? 'none';
    final String? imageUrl = userData['profile_image_url'];

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundImage: _getUserImage(imageUrl),
              child: (imageUrl == null || imageUrl.isEmpty) ? const Icon(Icons.person) : null,
            ),
            title: Text("${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}"),
            subtitle: Text(userData['email'] ?? ''),
            trailing: _buildStatusBadge(status),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                GestureDetector(
                  onTap: docPath.isNotEmpty ? () => _showFullScreenImage(context, docPath) : null,
                  child: Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                      color: Colors.grey.shade100,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: _buildThumbnail(docPath),
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                const Expanded(child: Text("Haz clic en la miniatura para revisar el documento.")),
              ],
            ),
          ),
          _buildActionButtons(userId, status, isPendingTab, license),
        ],
      ),
    );
  }

  Widget _buildActionButtons(String userId, String status, bool isPendingTab, Map license) {
    if (isPendingTab) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Theme(
                data: Theme.of(context).copyWith(
                  colorScheme: Theme.of(context).colorScheme.copyWith(primary: Colors.green),
                ),
                child: PrimaryButton(
                  text: "Aceptar",
                  onPressed: () => _showAcceptClassificationDialog(userId),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Theme(
                data: Theme.of(context).copyWith(
                  colorScheme: Theme.of(context).colorScheme.copyWith(primary: Colors.red),
                ),
                child: PrimaryButton(
                  text: "Rechazar",
                  onPressed: () => _showRejectDialog(userId),
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (status == 'accepted' && license['type'] != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  "Clasificación: ${license['type']}",
                  style: TextStyle(fontSize: 12, color: customBlue, fontWeight: FontWeight.bold),
                ),
              ),
            if (status == 'rejected')
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  "Motivo: ${license['rejection_reason'] ?? ''}",
                  style: const TextStyle(fontSize: 12, color: Colors.redAccent, fontWeight: FontWeight.bold),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.history),
                label: const Text("Devolver a revisión"),
                onPressed: () => _showReturnDialog(userId),
                style: OutlinedButton.styleFrom(foregroundColor: customBlue),
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildHomeFab() {
    return AnimatedSlide(
      duration: const Duration(milliseconds: 300),
      offset: _isFabVisible ? Offset.zero : const Offset(0, 2),
      child: FloatingActionButton(
        backgroundColor: Colors.white,
        onPressed: () => Navigator.pop(context),
        child: Icon(Icons.home_filled, color: customBlue),
      ),
    );
  }

  ImageProvider? _getUserImage(String? path) {
    if (path == null || path.isEmpty) return null;
    return path.startsWith('assets/') ? AssetImage(path) : NetworkImage(path) as ImageProvider;
  }

  Widget _buildThumbnail(String path) {
    if (path.isEmpty) return const Icon(Icons.no_photography);
    if (path.toLowerCase().endsWith('.pdf')) {
      return const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [Icon(Icons.picture_as_pdf, color: Colors.red), Text("PDF", style: TextStyle(fontSize: 10))],
      );
    }
    final image = _getUserImage(path);
    if (image == null) return const Icon(Icons.broken_image);
    return Image(image: image, fit: BoxFit.cover, errorBuilder: (c, e, s) => const Icon(Icons.broken_image));
  }

  Widget _buildStatusBadge(String status) {
    Color color = status == 'accepted' ? Colors.green : (status == 'rejected' ? Colors.red : Colors.orange);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(status.toUpperCase(), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 10)),
    );
  }

  void _showFullScreenImage(BuildContext context, String path) {
    Navigator.push(context, MaterialPageRoute(builder: (context) {
      final isPdf = path.toLowerCase().endsWith('.pdf');
      final isLocalAsset = path.startsWith('assets/');
      return Scaffold(
        appBar: AppBar(title: Text(isPdf ? "Documento PDF" : "Vista Previa")),
        body: isPdf
            ? (isLocalAsset ? SfPdfViewer.asset(path) : SfPdfViewer.network(path))
            : Center(child: InteractiveViewer(child: Image(image: _getUserImage(path)!))),
      );
    }));
  }

  void _showAcceptClassificationDialog(String userId) {
    String? selectedType;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Clasificar Licencia"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Selecciona el tipo de rango que aplica para esta licencia:"),
              const SizedBox(height: 15),
              DropdownButtonFormField<String>(
                isExpanded: true,
                items: _licenseTypes
                    .map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 13)))).toList(),
                onChanged: (val) => setDialogState(() => selectedType = val),
                hint: const Text("Selecciona un tipo"),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
            ElevatedButton(
              onPressed: selectedType == null ? null : () {
                _updateLicenseStatus(userId, 'accepted', licenseType: selectedType);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
              child: const Text("Confirmar y Aceptar"),
            ),
          ],
        ),
      ),
    );
  }

  void _showRejectDialog(String userId) {
    String? selectedReason;
    final TextEditingController otherController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Rechazar Licencia"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                items: ["Foto borrosa", "Documento caducado", "Otro motivo"]
                    .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (val) => setDialogState(() => selectedReason = val),
                hint: const Text("Selecciona un motivo"),
              ),
              if (selectedReason == "Otro motivo")
                CustomTextField(controller: otherController, hintText: "Especifique el motivo"),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
            ElevatedButton(
              onPressed: selectedReason == null ? null : () {
                _updateLicenseStatus(userId, 'rejected',
                    reason: selectedReason == "Otro motivo" ? otherController.text : selectedReason);
                Navigator.pop(context);
              },
              child: const Text("Confirmar Rechazo"),
            ),
          ],
        ),
      ),
    );
  }

  void _showReturnDialog(String userId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Revertir Estado"),
        content: const Text("¿Devolver esta licencia a la lista de pendientes?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("No")),
          ElevatedButton(onPressed: () {
            _updateLicenseStatus(userId, 'pending');
            Navigator.pop(context);
          }, child: const Text("Sí, devolver")),
        ],
      ),
    );
  }
}