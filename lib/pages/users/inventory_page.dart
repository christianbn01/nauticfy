import 'package:flutter/material.dart';
import '../auth/login_page.dart';

class InventoryPage extends StatelessWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        // --- 1. ACCESO AL LOGIN ---
        leading: IconButton(
          icon: const Icon(Icons.account_circle_outlined, color: Colors.black, size: 30),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const LoginPage()),
            );
          },
        ),
        centerTitle: true,
        title: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colorScheme.primary,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text('R',
                style: TextStyle(
                    color: colorScheme.secondary,
                    fontWeight: FontWeight.bold,
                    fontSize: 24)),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.black, size: 30),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            // --- 2. BUSCADOR ESTILO UI (BORDE VERDE) ---
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF26A69A), // El verde esmeralda de tu captura
                  width: 1.5,
                ),
              ),
              child: const TextField(
                decoration: InputDecoration(
                  icon: Icon(Icons.search, color: Colors.black54),
                  hintText: 'Busca tu barco...',
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 25),
            // Categorías
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildCategoryItem(Icons.directions_boat_filled_outlined, 'Veleros', false, theme),
                _buildCategoryItem(Icons.directions_boat, 'Barcos', true, theme),
                _buildCategoryItem(Icons.kayaking_outlined, 'Canóas', false, theme),
              ],
            ),
            const SizedBox(height: 30),
            Text('Barcos Recomendados',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            // Lista de Barcos
            _buildBoatCard(
              name: 'El Azur',
              specs: '12 per | 5 cab | Cap: Profesional',
              rating: '4.9',
              image: 'assets/images/boats/uno.jpg',
              isAvailable: true,
              theme: theme,
            ),
            _buildBoatCard(
              name: 'El Sueño',
              specs: '5 per | 3 cab | Cap: Sin Licencia',
              rating: '4.5',
              image: 'assets/images/boats/dos.jpg',
              isAvailable: false,
              theme: theme,
            ),
            _buildBoatCard(
              name: 'La Lanza',
              specs: '4 per | 2 cab | Cap: Novato',
              rating: '4.5',
              image: 'assets/images/boats/uno.jpg',
              isAvailable: false,
              theme: theme,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryItem(IconData icon, String label, bool isSelected, ThemeData theme) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: isSelected ? theme.colorScheme.primary : Colors.grey[100],
            borderRadius: BorderRadius.circular(20), // Un poco más redondeado como la imagen
          ),
          child: Icon(icon,
              color: isSelected ? theme.colorScheme.secondary : Colors.black,
              size: 35),
        ),
        const SizedBox(height: 8),
        Text(label,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
      ],
    );
  }

  Widget _buildBoatCard({
    required String name,
    required String specs,
    required String rating,
    required String image,
    required bool isAvailable,
    required ThemeData theme,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5), // Gris muy suave
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 110,
              height: 100,
              color: Colors.grey[300],
              child: Image.asset(
                image,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                const Icon(Icons.image, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 17)),
                    Row(
                      children: [
                        const Icon(Icons.star_border, size: 18),
                        Text(rating,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
                Text(specs,
                    style: const TextStyle(color: Colors.black54, fontSize: 13)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('Ver detalles',
                          style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: isAvailable
                            ? const Color(0xFF26A69A)
                            : const Color(0xFFEF5350),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isAvailable ? 'Disponible' : 'No disponible',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}