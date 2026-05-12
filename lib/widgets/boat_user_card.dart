import 'package:flutter/material.dart';
import '../models/boat_model.dart';

class BoatUserCard extends StatefulWidget {
  final Boat boat;
  final VoidCallback onTap;
  final VoidCallback? onReserve;

  const BoatUserCard({
    super.key,
    required this.boat,
    required this.onTap,
    this.onReserve,
  });

  @override
  State<BoatUserCard> createState() => _BoatUserCardState();
}

class _BoatUserCardState extends State<BoatUserCard> {
  late PageController _pageController;
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = const Color(0xFF0D233D);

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
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // PARTE SUPERIOR: IMÁGENES Y RATING
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                  child: Container(
                    width: double.infinity,
                    height: 190,
                    color: Colors.grey[200],
                    child: widget.boat.images.isNotEmpty
                        ? PageView.builder(
                      controller: _pageController,
                      onPageChanged: (index) => setState(() => _currentImageIndex = index),
                      itemCount: widget.boat.images.length,
                      itemBuilder: (context, index) {
                        final imagePath = widget.boat.images[index];
                        return Image.asset(
                          imagePath.contains('assets/') ? imagePath : 'assets/images/boats/$imagePath',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.directions_boat, size: 50, color: Colors.grey),
                        );
                      },
                    )
                        : const Icon(Icons.directions_boat, size: 50, color: Colors.grey),
                  ),
                ),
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
                          widget.boat.ratingAvg.toString(),
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: themeColor),
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.boat.images.length > 1)
                  Positioned(
                    bottom: 12,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        widget.boat.images.length,
                            (index) => Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _currentImageIndex == index ? Colors.white : Colors.white.withOpacity(0.5),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            // PARTE INFERIOR: DETALLES, ICONOS Y BOTONES
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(widget.boat.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: themeColor)),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text("${widget.boat.pricePerDay.toInt()}€", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: themeColor)),
                          const Text("/día", style: TextStyle(color: Colors.grey, fontSize: 10)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Iconos de características (Restaurados)
                  Row(
                    children: [
                      const Icon(Icons.people_outline, size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text("${widget.boat.capacity} per", style: TextStyle(color: Colors.grey[700], fontSize: 13)),
                      const SizedBox(width: 12),
                      const Icon(Icons.badge_outlined, size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text("Licencia: ${widget.boat.requiredLicense}", style: TextStyle(color: Colors.grey[700], fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(widget.boat.portName, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // Botones (Restaurados)
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: widget.onTap,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: themeColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            elevation: 0,
                          ),
                          child: const Text('Ver detalles', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: widget.boat.isAvailable ? widget.onReserve : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: widget.boat.isAvailable ? const Color(0xFF26A69A) : const Color(0xFFEF5350).withOpacity(0.1),
                            foregroundColor: widget.boat.isAvailable ? Colors.white : const Color(0xFFEF5350),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: widget.boat.isAvailable ? BorderSide.none : const BorderSide(color: Color(0xFFEF5350)),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            widget.boat.isAvailable ? 'Reservar' : 'No disponible',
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
      ),
    );
  }
}