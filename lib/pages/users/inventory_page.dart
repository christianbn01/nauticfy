import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/boat_provider.dart';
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
                    onReserve: () {
                      final auth = context.read<AuthProvider>();

                      if (auth.user != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Reservando ${boat.name}...'),
                            backgroundColor: Colors.green,
                          ),
                        );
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
        ],
      ),
    );
  }

  Widget _buildCategoryFilters(BoatProvider provider) {
    final categories = [
      {"name": "Todos", "icon": Icons.apps},
      {"name": "Lancha", "icon": Icons.directions_boat},
      {"name": "Yate", "icon": Icons.directions_boat_filled},
      {"name": "Velero", "icon": Icons.sailing},
      {"name": "Catamarán", "icon": Icons.sailing},
    ];

    return Center(
      child: SizedBox(
        height: 75,
        child: ListView.builder(
          shrinkWrap: true,
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final cat = categories[index];
            final isSelected = provider.selectedCategory == cat["name"];

            return GestureDetector(
              onTap: () => provider.setCategory(cat["name"] as String),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                width: 70,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF0D233D) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      cat["icon"] as IconData,
                      size: 20,
                      color: isSelected ? Colors.white : Colors.grey,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cat["name"] as String,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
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
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Consumer<AuthProvider>(
            builder: (context, authProvider, child) {
              final user = authProvider.user;

              return GestureDetector(
                onTap: () {
                  if (user != null) {
                    Navigator.pushNamed(context, '/profile');
                  } else {
                    Navigator.pushNamed(context, '/login');
                  }
                },
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: theme.colorScheme.primaryContainer,
                        border: Border.all(
                          color: theme.colorScheme.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.transparent,
                      backgroundImage: (user?.profileImageUrl != null && user!.profileImageUrl.isNotEmpty)
                          ? AssetImage(user.profileImageUrl)
                          : null,
                      child: (user?.profileImageUrl == null || user!.profileImageUrl.isEmpty)
                          ? Icon(Icons.person_outline, size: 20, color: theme.colorScheme.primary)
                          : null,
                    ),
                  ],
                ),
              );
            },
          ),
          const Text(
            "Ocean Rent",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const Icon(Icons.notifications_none, size: 30),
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
}