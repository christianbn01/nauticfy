import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/boat_model.dart';
import '../../../providers/auth_provider.dart';

class BoatDetailsPage extends StatelessWidget {
  const BoatDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final boat = ModalRoute.of(context)!.settings.arguments as Boat;

    // --- LÓGICA DE PERMISOS ---
    // Escuchamos al AuthProvider para saber quién está logueado
    final authProvider = context.watch<AuthProvider>();
    final bool isAdmin = authProvider.user?.role == 'admin';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(boat.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D233D),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Solo mostramos el botón de edición si el usuario es administrador
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.edit_note),
              tooltip: 'Editar barco',
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  '/edit',
                  arguments: boat,
                );
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImageHeader(boat),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle("Especificaciones"),
                  _infoRow(Icons.category, "Categoría", boat.category),
                  _infoRow(Icons.person, "Capacidad", "${boat.capacity} personas"),
                  _infoRow(Icons.badge, "Licencia requerida", boat.requiredLicense),
                  const Divider(height: 40),
                  _buildSectionTitle("Ubicación y Puerto"),
                  _infoRow(Icons.anchor, "Puerto base", boat.portName),
                  _infoRow(Icons.location_on, "Coordenadas",
                      "${boat.location.latitude}, ${boat.location.longitude}"),
                  const Divider(height: 40),
                  _buildSectionTitle("Condiciones Económicas"),
                  _infoRow(Icons.payments, "Precio por día", "${boat.pricePerDay} €",
                      color: const Color(0xFF36A98C)),
                  _infoRow(Icons.account_balance_wallet, "Fianza",
                      "${boat.depositAmount} €"),
                  const Divider(height: 40),
                  _buildSectionTitle("Estado del Barco"),
                  _infoRow(
                    boat.isAvailable ? Icons.check_circle : Icons.cancel,
                    "Disponibilidad",
                    boat.isAvailable
                        ? "Activo en catálogo"
                        : "Retirado temporalmente",
                    color: boat.isAvailable
                        ? const Color(0xFF36A98C)
                        : const Color(0xFFEB4E3D),
                  ),
                  _infoRow(Icons.star, "Puntuación media",
                      boat.ratingAvg.toString(),
                      color: Colors.amber),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageHeader(Boat boat) {
    if (boat.images.isEmpty) {
      return Container(
        height: 250,
        width: double.infinity,
        color: Colors.grey[200],
        child: const Icon(Icons.directions_boat, size: 80, color: Colors.grey),
      );
    }

    return SizedBox(
      height: 250,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: boat.images.length,
            itemBuilder: (context, index) {
              final String path = boat.images[index];
              return path.contains('assets/')
                  ? Image.asset(path, fit: BoxFit.cover)
                  : Image.network(
                path,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => _imageError(),
              );
            },
          ),
          if (boat.images.length > 1)
            Positioned(
              bottom: 15,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  boat.images.length,
                      (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.8),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _imageError() {
    return Container(
      color: Colors.grey[200],
      child: const Icon(Icons.broken_image, size: 80, color: Colors.grey),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF0D233D),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (color ?? const Color(0xFF0D233D)).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 20, color: color ?? const Color(0xFF0D233D)),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: color ?? Colors.black87,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}