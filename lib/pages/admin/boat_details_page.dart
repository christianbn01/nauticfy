import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/boat_model.dart';
import '../../../providers/boat_provider.dart';
import '../../providers/auth_provider.dart';

class BoatDetailsPage extends StatefulWidget {
  const BoatDetailsPage({super.key});

  @override
  State<BoatDetailsPage> createState() => _BoatDetailsPageState();
}

class _BoatDetailsPageState extends State<BoatDetailsPage> {
  int _currentPage = 0;

  Future<void> _openMap(double lat, double lng) async {
    if (lat == 0.0 && lng == 0.0) {
      debugPrint("Coordenadas inválidas (0,0). No se abre el mapa.");
      return;
    }

    final String urlString = "https://www.google.com/maps/search/?api=1&query=$lat,$lng";
    final Uri url = Uri.parse(urlString);

    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(
          url,
          mode: LaunchMode.externalApplication,
        );
      } else {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint("Error al redirigir a Google Maps: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialBoat = ModalRoute.of(context)!.settings.arguments as Boat;

    final boatProvider = context.watch<BoatProvider>();
    final boat = boatProvider.getBoatById(initialBoat.id) ?? initialBoat;
    final authProvider = context.watch<AuthProvider>();
    final bool isAdmin = authProvider.user?.role == 'admin';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(boat.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D233D),
        foregroundColor: Colors.white,
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.edit),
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
                  _infoRow(Icons.badge, "Licencia", boat.requiredLicense),

                  const Divider(height: 40),

                  _buildSectionTitle("Ubicación y Puerto"),
                  _infoRow(Icons.anchor, "Puerto base", boat.portName),

                  _infoRow(
                    Icons.location_on,
                    "Coordenadas",
                    "${boat.location.latitude.toStringAsFixed(6)}, ${boat.location.longitude.toStringAsFixed(6)}",
                    onTap: () => _openMap(boat.location.latitude, boat.location.longitude),
                  ),

                  const Divider(height: 40),

                  _buildSectionTitle("Condiciones Económicas"),
                  _infoRow(Icons.payments, "Precio/día", "${boat.pricePerDay} €", color: Colors.green),
                  _infoRow(Icons.account_balance_wallet, "Fianza", "${boat.depositAmount} €"),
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
        color: const Color(0xFF0D233D).withValues(alpha: 0.1),
        child: const Icon(Icons.directions_boat, size: 80, color: Color(0xFF0D233D)),
      );
    }

    if (boat.images.length > 1) {
      return SizedBox(
        height: 250,
        width: double.infinity,
        child: Stack(
          children: [
            PageView.builder(
              itemCount: boat.images.length,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              itemBuilder: (context, index) {
                return _buildSingleImage(boat.images[index]);
              },
            ),
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  boat.images.length,
                      (index) => Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _currentPage == index
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return _buildSingleImage(boat.images.first);
  }

  Widget _buildSingleImage(String imagePath) {
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return Image.network(
        imagePath,
        height: 250,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholderError(),
      );
    } else {
      return Image.asset(
        imagePath,
        height: 250,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholderError(),
      );
    }
  }

  Widget _buildPlaceholderError() {
    return Container(
      height: 250,
      width: double.infinity,
      color: Colors.grey[200],
      child: const Icon(Icons.broken_image, size: 50, color: Colors.grey),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, {Color? color, VoidCallback? onTap}) {
    return ListTile(
      leading: Icon(icon, color: color ?? const Color(0xFF0D233D)),
      title: Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      subtitle: Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      onTap: onTap,
      trailing: onTap != null ? const Icon(Icons.open_in_new, size: 18, color: Colors.grey) : null,
    );
  }

  Widget _buildSectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D233D))),
  );
}