import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/boat_provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/boat_user_card.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  @override
  Widget build(BuildContext context) {
    final boatProvider = context.watch<BoatProvider>();
    final filteredBoats = boatProvider.filteredBoats;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearch(context),
            _buildCategoryFilters(boatProvider),
            Expanded(
              child: boatProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                itemCount: filteredBoats.length,
                padding: const EdgeInsets.only(bottom: 20),
                itemBuilder: (context, index) {
                  final boat = filteredBoats[index];
                  return BoatUserCard(
                    boat: boat,
                    onTap: () {
                      Navigator.pushNamed(context, '/details', arguments: boat);
                    },
                    onReserve: () async {
                      final auth = context.read<AuthProvider>();
                      final nav = Navigator.of(context);

                      if (auth.user != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Enviando solicitud...'))
                        );

                        try {
                          await context.read<NotificationProvider>().sendBookingNotification(
                              auth.user!,
                              boat
                          );

                          debugPrint("Notificación enviada correctamente");
                        } catch (e) {
                          debugPrint("Error fatal al enviar: $e");
                        }
                      } else {
                        _showLoginRequiredDialog(context);
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLoginRequiredDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.lock_outline, color: Color(0xFF0D233D)),
            SizedBox(width: 10),
            Text("Inicio de sesión"),
          ],
        ),
        content: const Text(
          "Para poder reservar es necesario que estés identificado.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0D233D),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text("Iniciar Sesión", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;
    final bool isLoggedIn = user != null;


    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () {
              isLoggedIn ? Navigator.pushNamed(context, '/profile') : Navigator.pushNamed(context, '/login');
            },
            child: Stack(
              alignment: Alignment.center,
              children: [

                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isLoggedIn ? const Color(0xFF26A69A) : const Color(0xFF0D233D).withValues(alpha: 0.2),
                      width: 2,
                    ),
                  ),
                ),
                CircleAvatar(
                  radius: 17,
                  backgroundColor: isLoggedIn && (user.profileImageUrl.isEmpty)
                      ? const Color(0xFF26A69A).withValues(alpha: 0.1)
                      : Colors.transparent,
                  backgroundImage: (user?.profileImageUrl != null && user!.profileImageUrl.isNotEmpty)
                      ? (user.profileImageUrl.startsWith('http')
                      ? NetworkImage(user.profileImageUrl)
                      : AssetImage(user.profileImageUrl)) as ImageProvider
                      : null,
                  child: (user?.profileImageUrl == null || user!.profileImageUrl.isEmpty)
                      ? Icon(

                    isLoggedIn ? Icons.person : Icons.person_outline,
                    size: 20,
                    color: isLoggedIn ? const Color(0xFF26A69A) : const Color(0xFF0D233D),
                  )
                      : null,
                ),
              ],
            ),
          ),
          const Text(
            "Ocean Rent",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0D233D)),
          ),
          isLoggedIn
              ? MenuAnchor(
            builder: (context, controller, child) {
              return IconButton(
                icon: const Icon(Icons.notifications_none, size: 32, color: Color(0xFF0D233D)),
                onPressed: () {
                  if (controller.isOpen) {
                    controller.close();
                  } else {
                    controller.open();
                  }
                },
              );
            },
            menuChildren: [
              const Padding(
                padding: EdgeInsets.all(12.0),
                child: Text(
                  "Notificaciones",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0D233D)),
                ),
              ),
              const Divider(height: 1),
              _buildNotificationItem(
                title: "Reserva confirmada",
                subtitle: "Tu alquiler ha sido aceptado.",
                time: "Hace 5 min",
                isRead: false,
              ),
              _buildNotificationItem(
                title: "Bienvenido",
                subtitle: "Gracias por confiar en nuestra flota.",
                time: "2 días",
                isRead: true,
              ),
            ],
          )
              : const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildNotificationItem({
    required String title,
    required String subtitle,
    required String time,
    required bool isRead,
  }) {
    return MenuItemButton(
      onPressed: () {},
      child: Container(
        width: 280,
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 6, right: 10),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: isRead ? Colors.transparent : const Color(0xFF26A69A),
                shape: BoxShape.circle,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  const SizedBox(height: 4),
                  Text(time, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearch(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: TextField(
        onChanged: (value) => context.read<BoatProvider>().setSearchQuery(value),
        decoration: InputDecoration(
          hintText: "Busca tu barco ideal...",
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryFilters(BoatProvider provider) {
    final categories = [
      {"name": "Todos", "icon": Icons.apps},
      {"name": "Lancha", "icon": Icons.directions_boat},
      {"name": "Yate", "icon": Icons.directions_boat_filled},
      {"name": "Velero", "icon": Icons.sailing},
      {"name": "Catamarán", "icon": Icons.sailing_outlined},
    ];

    return Container(
      height: 90,
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = provider.selectedCategory == cat["name"];
          return GestureDetector(
            onTap: () => provider.setCategory(cat["name"] as String),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              width: 85,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF0D233D) : Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 5)
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    cat["icon"] as IconData,
                    color: isSelected ? const Color(0xFF26A69A) : Colors.black45,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    cat["name"] as String,
                    style: TextStyle(
                      fontSize: 10,
                      color: isSelected ? Colors.white : Colors.black87,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}