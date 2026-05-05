import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminUserLicensesPage extends StatefulWidget {
  const AdminUserLicensesPage({super.key});

  @override
  State<AdminUserLicensesPage> createState() => _AdminUserLicensesPageState();
}

class _AdminUserLicensesPageState extends State<AdminUserLicensesPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Validación de Licencias"),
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
    );
  }

  Widget _buildLicenseList({required bool isPending}) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('users')
          .where('nauticalLicense.status', isEqualTo: isPending ? 'pending' : null)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text("Error al cargar datos"));
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs.where((doc) {
          final status = (doc.data() as Map<String, dynamic>)['nauticalLicense']['status'];
          return isPending ? status == 'pending' : (status == 'accepted' || status == 'rejected');
        }).toList();

        if (docs.isEmpty) {
          return Center(child: Text(isPending ? "No hay licencias pendientes" : "No hay licencias revisadas"));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(10),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final userData = docs[index].data() as Map<String, dynamic>;
            final userId = docs[index].id;
            return _buildLicenseCard(userId, userData);
          },
        );
      },
    );
  }

  Widget _buildLicenseCard(String userId, Map<String, dynamic> userData) {
    final license = userData['nauticalLicense'];
    final String docPath = license['document_url'] ?? '';
    final String status = license['status'];

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundImage: AssetImage(userData['profileImageUrl'] ?? 'assets/images/profile/hombre.jpg'),
            ),
            title: Text("${userData['firstName']} ${userData['lastName']}"),
            subtitle: Text(userData['email']),
            trailing: _buildStatusBadge(status),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => _showFullScreenImage(context, docPath),
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                      image: DecorationImage(
                        image: AssetImage(docPath), // Usando AssetImage basado en tu profile_page
                        fit: BoxFit.cover,
                      ),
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
          if (status == 'pending')
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _updateLicenseStatus(userId, 'accepted'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                      child: const Text("Aceptar", style: TextStyle(color: Colors.white)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _showRejectDialog(userId),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      child: const Text("Rechazar", style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
              ),
            )
          else if (status == 'rejected')
            ListTile(
              title: const Text("Motivo de rechazo:", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              subtitle: Text("${license['rejection_reason']} ${license['rejection_description'] ?? ''}"),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color = Colors.orange;
    String text = "PENDIENTE";
    if (status == 'accepted') { color = Colors.green; text = "ACEPTADA"; }
    if (status == 'rejected') { color = Colors.red; text = "RECHAZADA"; }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 10)),
    );
  }

  void _showFullScreenImage(BuildContext context, String path) {
    Navigator.push(context, MaterialPageRoute(builder: (context) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white)),
        body: Center(child: InteractiveViewer(child: Image.asset(path))),
      );
    }));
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
                  items: ["Foto borrosa", "Documento caducado", "Archivo no relacionado", "Otro motivo"]
                      .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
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
                    padding: const EdgeInsets.only(top: 10),
                    child: TextField(
                      controller: otherReasonController,
                      maxLength: 120,
                      maxLines: 3,
                      decoration: const InputDecoration(hintText: "Describe el motivo...", border: OutlineInputBorder()),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
            ElevatedButton(
              onPressed: selectedReason == null ? null : () {
                _updateLicenseStatus(
                    userId,
                    'rejected',
                    reason: selectedReason,
                    description: showOtherField ? otherReasonController.text : null
                );
                Navigator.pop(context);
              },
              child: const Text("Confirmar Rechazo"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateLicenseStatus(String userId, String status, {String? reason, String? description}) async {
    await _firestore.collection('users').doc(userId).update({
      'nauticalLicense.status': status,
      'nauticalLicense.rejection_reason': reason,
      'nauticalLicense.rejection_description': description,
    });

    _sendNotificationToUser(userId, status, reason);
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