import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';
import 'admin_panel_page.dart';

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

  ImageProvider? _getUserImage(String? path) {
    if (path == null || path.isEmpty) return null;
    return path.startsWith('assets/')
        ? AssetImage(path) as ImageProvider
        : NetworkImage(path) as ImageProvider;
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
          tabs: const [
            Tab(text: "Pendientes"),
            Tab(text: "Revisadas"),
          ],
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
      floatingActionButton: AnimatedSlide(
        duration: const Duration(milliseconds: 300),
        offset: _isFabVisible ? Offset.zero : const Offset(0, 2),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: _isFabVisible ? 1.0 : 0.0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AdminPanelPage()),
                    );
                  },
                  child: Container(
                    width: 55,
                    height: 55,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.home_filled,
                      color: customBlue,
                      size: 30,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLicenseList({required bool isPending}) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text("Error al cargar datos"));
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final license = data['nautical_license'];

          if (license == null || license is! Map) {
            return false;
          }

          final status = license['status'];
          return isPending ? status == 'pending' : (status == 'accepted' || status == 'rejected');
        }).toList();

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

  Widget _buildThumbnail(String path) {
    if (path.isEmpty) return const Icon(Icons.no_photography);

    if (path.toLowerCase().endsWith('.pdf')) {
      return const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.picture_as_pdf, color: Colors.red, size: 30),
          Text("PDF", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      );
    }

    return Image.asset(
      path,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image),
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
              child: (imageUrl == null || imageUrl.isEmpty)
                  ? const Icon(Icons.person)
                  : null,
            ),
            title: Text("${userData['firstname'] ?? ''} ${userData['lastname'] ?? ''}"),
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
                    width: 80,
                    height: 80,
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
                const Expanded(
                  child: Text("Haz clic en la miniatura para ampliar el documento."),
                ),
              ],
            ),
          ),
          if (isPendingTab)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Theme(
                      data: Theme.of(context).copyWith(colorScheme: Theme.of(context).colorScheme.copyWith(primary: Colors.green)),
                      child: PrimaryButton(
                        text: "Aceptar",
                        onPressed: () => _updateLicenseStatus(userId, 'accepted'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Theme(
                      data: Theme.of(context).copyWith(colorScheme: Theme.of(context).colorScheme.copyWith(primary: Colors.red)),
                      child: PrimaryButton(
                        text: "Rechazar",
                        onPressed: () => _showRejectDialog(userId),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (status == 'rejected')
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        "Motivo: ${license['rejection_reason'] ?? ''} ${license['rejection_description'] ?? ''}",
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: Theme.of(context).colorScheme.copyWith(primary: customBlue),
                      ),
                      child: PrimaryButton(
                        text: "Devolver a revisión",
                        onPressed: () => _showReturnDialog(userId),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color = Colors.orange;
    String text = "PENDIENTE";
    if (status == 'accepted') {
      color = Colors.green;
      text = "ACEPTADA";
    }
    if (status == 'rejected') {
      color = Colors.red;
      text = "RECHAZADA";
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 10),
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String path) {
    Navigator.push(context, MaterialPageRoute(builder: (context) {
      final isPdf = path.toLowerCase().endsWith('.pdf');
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          centerTitle: true,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Text(isPdf ? "Documento PDF" : "Vista de Imagen", style: const TextStyle(color: Colors.white, fontSize: 16)),
        ),
        body: Center(
          child: isPdf
              ? SfPdfViewer.asset(path)
              : InteractiveViewer(child: Image.asset(path)),
        ),
      );
    }));
  }

  void _showReturnDialog(String userId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Devolver a revisión"),
        content: const Text("¿Estás seguro de devolver a revisión esta licencia?"),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              "No, cancelar",
              style: TextStyle(fontSize: 13),
            ),
          ),
          SizedBox(
            width: 110,
            height: 40,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: customBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: EdgeInsets.zero,
              ),
              onPressed: () {
                _updateLicenseStatus(userId, 'pending');
                Navigator.pop(context);
              },
              child: const Text(
                "Sí, devolver",
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(String userId) {
    String? selectedReason;
    final TextEditingController otherReasonController = TextEditingController();
    bool showOtherField = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text("Rechazar Licencia"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: const ["Foto borrosa", "Documento caducado", "Archivo no relacionado", "Otro motivo"]
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (val) {
                    setState(() {
                      selectedReason = val;
                      showOtherField = val == "Otro motivo";
                    });
                  },
                  hint: const Text("Selecciona un motivo"),
                ),
                if (showOtherField)
                  Padding(
                    padding: const EdgeInsets.only(top: 15),
                    child: CustomTextField(
                      controller: otherReasonController,
                      hintText: "Describe el motivo...",
                      labelText: "Detalle del rechazo",
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
            SizedBox(
              width: 150,
              child: Theme(
                data: Theme.of(context).copyWith(colorScheme: Theme.of(context).colorScheme.copyWith(primary: Colors.red)),
                child: PrimaryButton(
                  text: "Confirmar",
                  onPressed: selectedReason == null
                      ? () {}
                      : () {
                    _updateLicenseStatus(userId, 'rejected',
                        reason: selectedReason,
                        description: showOtherField ? otherReasonController.text : null);
                    Navigator.pop(context);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateLicenseStatus(String userId, String status, {String? reason, String? description}) async {
    await _firestore.collection('users').doc(userId).update({
      'nautical_license.status': status,
      'nautical_license.rejection_reason': status == 'pending' ? FieldValue.delete() : reason,
      'nautical_license.rejection_description': status == 'pending' ? FieldValue.delete() : description,
    });

    if (status != 'pending') {
      _sendNotificationToUser(userId, status, reason);
    }
  }

  void _sendNotificationToUser(String userId, String status, String? reason) {
    String message = status == 'accepted'
        ? "Tu licencia náutica ha sido aceptada. ¡Ya puedes reservar!"
        : "Tu licencia ha sido rechazada: $reason";

    _firestore.collection('users').doc(userId).collection('notifications').add({
      'title': status == 'accepted' ? 'Licencia Aprobada' : 'Licencia Rechazada',
      'message': message,
      'date': FieldValue.serverTimestamp(),
      'isRead': false,
    });
  }
}