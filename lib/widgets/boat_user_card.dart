import 'package:flutter/material.dart';
import '../models/boat_model.dart';

class BoatUserCard extends StatelessWidget {
  final Boat boat;
  final VoidCallback? onReserve;

  const BoatUserCard({
    super.key,
    required this.boat,
    this.onReserve,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. IMAGEN GRANDE (Estilo Admin)
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
                child: Container(
                  width: double.infinity,
                  height: 190, // Altura grande como en la captura del admin
                  color: Colors.grey[200],
                  child: boat.images.isNotEmpty
                      ? Image.asset(
                    // Lógica para buscar en assets/images/boats/
                    boat.images[0].contains('assets/')
                        ? boat.images[0]
                        : 'assets/images/boats/${boat.images[0]}',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.directions_boat, size: 50, color: Colors.grey),
                  )
                      : const Icon(Icons.directions_boat, size: 50, color: Colors.grey),
                ),
              ),
              // Badge de puntuación sobre la imagen
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 16),
                      const SizedBox(width: 2),
                      Text(
                        boat.ratingAvg.toString(),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Color(0xFF0D233D),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // 2. CUERPO DE INFORMACIÓN
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      boat.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: Color(0xFF0D233D),
                      ),
                    ),
                    // Precio destacado
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          "${boat.pricePerDay.toInt()}€",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Color(0xFF0D233D),
                          ),
                        ),
                        const Text(
                          "/día",
                          style: TextStyle(color: Colors.grey, fontSize: 10),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.people_outline, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      "${boat.capacity} per",
                      style: TextStyle(color: Colors.grey[700], fontSize: 13),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.badge_outlined, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      "Licencia: ${boat.requiredLicense}",
                      style: TextStyle(color: Colors.grey[700], fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      boat.portName,
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // 3. BOTONES DE ACCIÓN
                Row(
                  children: [
                    // Botón Detalles (Azul)
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pushNamed(context, '/details', arguments: boat),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0D233D),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        child: const Text('Ver detalles', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Botón Reservar (Verde si disponible, Rojo si no)
                    Expanded(
                      child: ElevatedButton(
                        onPressed: boat.isAvailable ? onReserve : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: boat.isAvailable
                              ? const Color(0xFF26A69A)
                              : const Color(0xFFEF5350).withOpacity(0.1),
                          foregroundColor: boat.isAvailable ? Colors.white : const Color(0xFFEF5350),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: boat.isAvailable
                                ? BorderSide.none
                                : const BorderSide(color: Color(0xFFEF5350)),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          boat.isAvailable ? 'Reservar' : 'No disponible',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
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