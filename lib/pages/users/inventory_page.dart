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