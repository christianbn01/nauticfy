import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/boat_provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/boat_user_card.dart';
import '../../widgets/notification_icon_button.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<BoatProvider>().fetchBoats();
      }
    });
  }

  void _showLoginRequiredDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Inicio de sesión necesario",
          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0D233D)),
        ),
        content: const Text(
          "Para poder reservar un barco y gestionar tus solicitudes, necesitas acceder a tu cuenta.",
          style: TextStyle(fontSize: 14),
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text("Iniciar sesión", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final boatProvider = context.watch<BoatProvider>();
    final authProv = context.read<AuthProvider>();
    final notificationProv = context.read<NotificationProvider>();

    // FILTRADO GLOBAL: Excluimos los barcos que el admin ocultó en el Provider
    final filteredBoats = boatProvider.filteredBoats.where((boat) {
      return !boatProvider.hiddenBoatIds.contains(boat.id);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearch(context),
            _buildCategoryFilters(boatProvider),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Nuestra Flota",
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blueGrey,
                      fontSize: 12,
                      letterSpacing: 1.1),
                ),
              ),
            ),
            Expanded(
              child: boatProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                itemCount: filteredBoats.length,
                padding: const EdgeInsets.only(top: 0, bottom: 20),
                itemBuilder: (context, index) {
                  final boat = filteredBoats[index];
                  return BoatUserCard(
                    boat: boat,
                    onTap: () {
                      Navigator.pushNamed(context, '/details', arguments: boat);
                    },
                    onReserve: () async {
                      final user = authProv.user;

                      if (user == null) {
                        _showLoginRequiredDialog(context);
                        return;
                      }

                      try {
                        await notificationProv.sendBookingNotification(user, boat);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text("Solicitud enviada para ${boat.name}"),
                              backgroundColor: const Color(0xFF26A69A),
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Error al procesar la reserva")),
                          );
                        }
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
            onTap: () => Navigator.pushNamed(context, isLoggedIn ? '/profile' : '/login'),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isLoggedIn ? const Color(0xFF26A69A) : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                CircleAvatar(
                  radius: 19,
                  backgroundColor: isLoggedIn
                      ? const Color(0xFF0D233D).withOpacity(0.1)
                      : Colors.grey.shade200,
                  backgroundImage: (isLoggedIn && user.profileImageUrl.isNotEmpty)
                      ? (user.profileImageUrl.startsWith('http')
                      ? NetworkImage(user.profileImageUrl)
                      : AssetImage(user.profileImageUrl)) as ImageProvider
                      : null,
                  child: (!isLoggedIn || user.profileImageUrl.isEmpty)
                      ? Icon(isLoggedIn ? Icons.person : Icons.person_outline,
                      color: const Color(0xFF26A69A), size: 20)
                      : null,
                ),
              ],
            ),
          ),
          const Text(
            "Ocean Rent",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0D233D)),
          ),
          isLoggedIn ? const NotificationIconButton() : const SizedBox(width: 44),
        ],
      ),
    );
  }

  Widget _buildSearch(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: TextField(
        onChanged: (value) => context.read<BoatProvider>().setSearchQuery(value),
        decoration: InputDecoration(
          hintText: "Busca tu próximo destino...",
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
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
      {"name": "Moto de agua", "icon": Icons.motorcycle_outlined},
    ];

    return Container(
      height: 90,
      margin: const EdgeInsets.symmetric(vertical: 8),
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
              margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              width: 80,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF0D233D) : Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    cat["icon"] as IconData,
                    color: isSelected ? const Color(0xFF26A69A) : Colors.black45,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    cat["name"] as String,
                    style: TextStyle(
                      fontSize: 10,
                      color: isSelected ? Colors.white : Colors.black87,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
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