import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import 'admin_user_detail_page.dart';
import 'admin_panel_page.dart';

class AdminUserListPage extends StatefulWidget {
  const AdminUserListPage({super.key});

  @override
  State<AdminUserListPage> createState() => _AdminUserListPageState();
}

class _AdminUserListPageState extends State<AdminUserListPage> {
  String _searchQuery = '';
  bool _isFabVisible = true;
  late final ScrollController _scrollController;
  final Color customBlue = const Color(0xFF0A2342);

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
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
    _scrollController.dispose();
    super.dispose();
  }

  ImageProvider? _getUserImage(String? path) {
    if (path == null || path.isEmpty) return null;
    return path.startsWith('assets/')
        ? AssetImage(path) as ImageProvider
        : NetworkImage(path) as ImageProvider;
  }

  String _translateRole(String role) {
    return role.toLowerCase() == 'admin' ? 'Administrador' : 'Cliente';
  }

  Color _getRoleColor(String role) {
    return role.toLowerCase() == 'admin' ? Colors.red.shade700 : Colors.blue.shade700;
  }

  Stream<List<DocumentSnapshot>> _getUsersStream(String myUid) {
    final usersStream = FirebaseFirestore.instance.collection('users').snapshots();
    return usersStream.asyncMap((userSnap) async {
      final adminSnap = await FirebaseFirestore.instance.collection('admins').get();
      List<DocumentSnapshot> allDocs = [...userSnap.docs, ...adminSnap.docs];
      return allDocs.where((doc) => doc.id != myUid).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final String myUid = authProvider.user?.uid ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Gestión de Usuarios', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16.0),
            color: Colors.white,
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.grey.shade100,
                hintText: 'Buscar por nombre o email...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<List<DocumentSnapshot>>(
              stream: _getUsersStream(myUid),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text('Error al cargar datos'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final docs = snapshot.data!.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = "${data['firstname'] ?? ''} ${data['lastname'] ?? ''}".toLowerCase();
                  final email = (data['email'] ?? '').toString().toLowerCase();
                  return name.contains(_searchQuery) || email.contains(_searchQuery);
                }).toList();

                if (docs.isEmpty) return const Center(child: Text('No hay usuarios registrados.'));

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final uid = docs[index].id;
                    final String roleRaw = data['role'] ?? 'customer';
                    final String roleTranslated = _translateRole(roleRaw);
                    final Color roleColor = _getRoleColor(roleRaw);
                    final String? imageUrl = data['profile_image_url'];

                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AdminUserDetailPage(uid: uid, userData: data),
                        ),
                      ),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: roleColor.withValues(alpha: 0.2), width: 2),
                              ),
                              child: CircleAvatar(
                                radius: 30,
                                backgroundColor: roleColor.withValues(alpha: 0.1),
                                backgroundImage: _getUserImage(imageUrl),
                                child: (imageUrl == null || imageUrl.isEmpty)
                                    ? Icon(Icons.person, color: roleColor, size: 30)
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 15),
                            // Información del usuario
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "${data['firstname'] ?? ''} ${data['lastname'] ?? ''}",
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2D3436),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    data['email'] ?? '',
                                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                                  ),
                                  const SizedBox(height: 8),
                                  // Badge de Rol Estilizado
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: roleColor.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      roleTranslated.toUpperCase(),
                                      style: TextStyle(
                                        color: roleColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right, color: Colors.grey.shade400),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: AnimatedSlide(
        duration: const Duration(milliseconds: 300),
        offset: _isFabVisible ? Offset.zero : const Offset(0, 2),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: _isFabVisible ? 1.0 : 0.0,
          child: GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AdminPanelPage()),
            ),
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
              child: Icon(Icons.home_filled, color: customBlue, size: 30),
            ),
          ),
        ),
      ),
    );
  }
}