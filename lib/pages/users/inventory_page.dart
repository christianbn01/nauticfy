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
    // Verificamos si el usuario está logueado
    final authProvider = context.watch<AuthProvider>();
    final bool isLoggedIn = authProvider.user != null;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Icono de perfil / Login
          IconButton(
            icon: const Icon(Icons.account_circle_outlined,
                size: 32, color: Color(0xFF0D233D)),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (context) => const LoginPage())),
          ),

          // LOGO "R" - Siempre centrado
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

          // LÓGICA DE NOTIFICACIONES:
          // Si está logueado mostramos la campana, si no, un espacio vacío de 32px
          isLoggedIn
              ? IconButton(
            icon: const Icon(Icons.notifications_none,
                size: 32, color: Color(0xFF0D233D)),
            onPressed: () {
              // Acción de notificaciones
            },
          )
              : const SizedBox(width: 48), // Ajustado para compensar el padding del IconButton
        ],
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
            hintText: "Busca tu barco...",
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
              width: 80,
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
                    color: isSelected
                        ? const Color(0xFF26A69A)
                        : Colors.black45,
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