import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/boat_provider.dart';
import 'widgets/boat_admin_card.dart';

class AdminInventoryPage extends StatefulWidget {
  const AdminInventoryPage({super.key});

  @override
  State<AdminInventoryPage> createState() => _AdminInventoryPageState();
}

class _AdminInventoryPageState extends State<AdminInventoryPage> {
  String searchQuery = "";

  @override
  Widget build(BuildContext context) {
    final boatProvider = context.watch<BoatProvider>();
    final filteredBoats = boatProvider.boats.where((boat) {
      return boat.name.toLowerCase().contains(searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/edit'),
        backgroundColor: const Color(0xFF0D233D),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearch(),
            const SizedBox(height: 10),
            Expanded(
              child: boatProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                itemCount: filteredBoats.length,
                padding: const EdgeInsets.only(top: 10, bottom: 80), // Añadimos padding abajo para que el FAB no tape la última card
                itemBuilder: (context, index) {
                  final boat = filteredBoats[index];
                  return BoatAdminCard(
                    boat: boat,
                    onDelete: () => _showDeleteDialog(context, boatProvider, boat.id),
                    onStatusChange: (status) => boatProvider.updateBoatStatus(boat.id, status),
                    onTap: () => Navigator.pushNamed(context, '/details', arguments: boat),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, BoatProvider provider, String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("¿Borrar barco?"),
        content: const Text("Esta acción no se puede deshacer."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
          TextButton(
            onPressed: () {
              provider.deleteBoat(id);
              Navigator.pop(context);
            },
            child: const Text("Borrar", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return const Padding(
      padding: EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(Icons.account_circle_outlined, size: 30),
          Text("Inventario Admin", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Icon(Icons.notifications_none, size: 30),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: TextField(
        onChanged: (value) => setState(() => searchQuery = value),
        decoration: InputDecoration(
          hintText: "Busca tu barco...",
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
    );
  }
}