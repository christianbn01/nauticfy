import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/boat_provider.dart';
import '../../../providers/auth_provider.dart';
import '../auth/login_page.dart';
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
            _buildHeader(context),
            _buildSearch(context),
            _buildCategoryFilters(boatProvider),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Barcos Recomendados',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0D233D)),
                ),
              ),
            ),
            Expanded(
              child: boatProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                itemCount: filteredBoats.length,
                padding: const EdgeInsets.only(bottom: 20),
                itemBuilder: (context, index) => BoatUserCard(
                  boat: filteredBoats[index],
                  onReserve: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(
                              'Reservando ${filteredBoats[index].name}...')),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final bool isLoggedIn = authProvider.user != null;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined,
                size: 32, color: Color(0xFF0D233D)),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (context) => const LoginPage())),
          ),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF0D233D),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(
              child: Text(
                'R',
                style: TextStyle(
                    color: Color(0xFF26A69A),
                    fontWeight: FontWeight.bold,
                    fontSize: 26),
              ),
            ),
          ),

          // --- MENÚ DE NOTIFICACIONES ---
          isLoggedIn
              ? MenuAnchor(
            builder: (context, controller, child) {
              return IconButton(
                icon: const Icon(Icons.notifications_none,
                    size: 32, color: Color(0xFF0D233D)),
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
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFF0D233D)),
                ),
              ),
              const Divider(height: 1),
              _buildNotificationItem(
                title: "Reserva confirmada",
                subtitle: "Tu alquiler del Sea ha sido aceptado.",
                time: "Hace 5 min",
                isRead: false,
              ),
              _buildNotificationItem(
                title: "Pago recibido",
                subtitle: "Se ha procesado la fianza correctamente.",
                time: "Ayer",
                isRead: true,
              ),
              _buildNotificationItem(
                title: "Bienvenido a bordo",
                subtitle: "Gracias por confiar en nuestra flota.",
                time: "2 días",
                isRead: true,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: TextButton(
                  onPressed: () { /* Navegar a página completa */ },
                  child: const Center(child: Text("Ver todas las notificaciones")),
                ),
              )
            ],
          )
              : const SizedBox(width: 48),
        ],
      ),
    );
  }

  // WIDGET AUXILIAR PARA CADA FILA DE NOTIFICACIÓN
  Widget _buildNotificationItem({
    required String title,
    required String subtitle,
    required String time,
    required bool isRead,
  }) {
    return MenuItemButton(
      onPressed: () {},
      child: Container(
        width: 280, // Ancho del pop-up
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Indicador de "Nuevo"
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
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  const SizedBox(height: 4),
                  Text(time,
                      style: const TextStyle(fontSize: 10, color: Colors.grey)),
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
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF26A69A), width: 1.5),
        ),
        child: TextField(
          onChanged: (value) =>
              context.read<BoatProvider>().setSearchQuery(value),
          decoration: const InputDecoration(
            hintText: "Busca por nombre, categoría o matrícula...",
            prefixIcon: Icon(Icons.search, color: Colors.black54),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 15),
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
          final isSelected =
              provider.selectedCategory == categories[index]["name"];
          return GestureDetector(
            onTap: () =>
                provider.setCategory(categories[index]["name"] as String),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              width: 85,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF0D233D) : Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.05), blurRadius: 5)
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    categories[index]["icon"] as IconData,
                    color: isSelected ? const Color(0xFF26A69A) : Colors.black45,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    categories[index]["name"] as String,
                    style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontSize: 12),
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