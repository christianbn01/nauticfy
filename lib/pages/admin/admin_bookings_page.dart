import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../providers/boat_provider.dart';
import '../../models/booking_model.dart';

class AdminBookingsPage extends StatefulWidget {
  final DateTime? selectedDate;

  const AdminBookingsPage({super.key, this.selectedDate});

  @override
  State<AdminBookingsPage> createState() => _AdminBookingsPageState();
}

class _AdminBookingsPageState extends State<AdminBookingsPage> {
  String _filterStatus = 'pending'; // 'all', 'pending', 'confirmed'

  @override
  Widget build(BuildContext context) {
    final boatProvider = context.watch<BoatProvider>();

    // 1. Obtener todas las reservas no rechazadas
    List<Booking> allBookings = boatProvider.bookings.where((b) => b.status != 'rejected').toList();

    // 2. Filtrar por día si venimos del calendario
    if (widget.selectedDate != null) {
      final start = DateTime(widget.selectedDate!.year, widget.selectedDate!.month, widget.selectedDate!.day);
      final end = start.add(const Duration(days: 1));
      allBookings = allBookings.where((b) =>
      b.pickupDate.isBefore(end) && b.returnDate.isAfter(start)
      ).toList();
    } else {
      // Si es vista global, ordenar por fecha
      allBookings.sort((a, b) => a.pickupDate.compareTo(b.pickupDate));
    }

    // 3. Aplicar filtro de pestaña
    if (_filterStatus == 'pending') {
      allBookings = allBookings.where((b) => b.status == 'pending').toList();
    } else if (_filterStatus == 'confirmed') {
      allBookings = allBookings.where((b) => b.status == 'confirmed').toList();
    }

    // 4. Agrupar por fecha para los encabezados
    Map<String, List<Booking>> grouped = {};
    for (var b in allBookings) {
      String key = DateFormat('yyyy-MM-dd').format(b.pickupDate);
      if (!grouped.containsKey(key)) grouped[key] = [];
      grouped[key]!.add(b);
    }
    List<String> sortedDates = grouped.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.selectedDate != null ? "Reservas del Día" : "Gestión Global"),
            if (widget.selectedDate != null)
              Text(_formatDateLong(widget.selectedDate!), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: Colors.white70))
          ],
        ),
        backgroundColor: const Color(0xFF0D233D),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // PESTAÑAS DE FILTRO
          Container(
            color: Colors.white,
            child: Row(
              children: [
                _buildTab('Pendientes', 'pending'),
                _buildTab('Confirmadas', 'confirmed'),
                _buildTab('Todas', 'all'),
              ],
            ),
          ),

          Expanded(
            child: allBookings.isEmpty
                ? Center(child: Text("No hay reservas ${_filterStatus == 'pending' ? 'pendientes' : ''}."))
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: sortedDates.length,
              itemBuilder: (context, index) {
                String dateKey = sortedDates[index];
                List<Booking> dayList = grouped[dateKey]!;

                DateTime date = DateFormat('yyyy-MM-dd').parse(dateKey);
                String header = DateFormat('EEEE, d MMMM', 'es_ES').format(date);
                header = header[0].toUpperCase() + header.substring(1);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12.0),
                      child: Text(header, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0D233D))),
                    ),
                    ...dayList.map((booking) => _buildDetailedCard(context, boatProvider, booking)),
                    const SizedBox(height: 10),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String label, String value) {
    final isSelected = _filterStatus == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filterStatus = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: isSelected ? const Color(0xFF0D233D) : Colors.transparent, width: 3)),
          ),
          child: Center(child: Text(label, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? const Color(0xFF0D233D) : Colors.grey))),
        ),
      ),
    );
  }

  // ✅ TARJETA QUE MUESTRA DATOS GUARDADOS (SIN CÁLCULOS)
  Widget _buildDetailedCard(BuildContext context, BoatProvider provider, Booking booking) {
    final isPending = booking.status == 'pending';
    final boat = provider.getBoatById(booking.boatId.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: isPending ? const Color(0xFFFFF3E0) : const Color(0xFFE8F0FE),
      child: ExpansionTile(
        initiallyExpanded: isPending,
        title: Row(
          children: [
            Icon(isPending ? Icons.hourglass_empty : Icons.check_circle, color: isPending ? Colors.orange : const Color(0xFF0D233D)),
            const SizedBox(width: 10),
            Expanded(child: Text(boat?.name ?? "Barco", style: const TextStyle(fontWeight: FontWeight.bold))),
            if (isPending) const Chip(label: Text("PENDIENTE", style: TextStyle(fontSize: 9, color: Colors.white)), backgroundColor: Colors.orange, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap)
          ],
        ),
        subtitle: Text("${_formatTime(booking.pickupDate)} ➔ ${_formatTime(booking.returnDate)}"),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- 1. DATOS DEL CLIENTE ---
                const Text("👤 Datos del Cliente:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance.collection('users').doc(booking.userId.id).get(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || !snapshot.data!.exists) return const CircularProgressIndicator();
                    final data = snapshot.data!.data() as Map<String, dynamic>;

                    final licenseData = data['nautical_license'] as Map<String, dynamic>?;
                    final String lStatus = licenseData?['status'] ?? 'pending';

                    Color badgeColor = Colors.orange;
                    String badgeText = "Licencia Pendiente";
                    IconData badgeIcon = Icons.hourglass_empty;
                    bool canClickToReview = false;

                    if (lStatus == 'accepted') {
                      badgeColor = Colors.green;
                      badgeText = "Licencia Aprobada";
                      badgeIcon = Icons.check_circle;
                    } else if (lStatus == 'rejected') {
                      badgeColor = Colors.red;
                      badgeText = "Licencia Denegada";
                      badgeIcon = Icons.cancel;
                    } else {
                      canClickToReview = true;
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoRow("Nombre completo:", "${data['firstname'] ?? ''} ${data['lastname'] ?? ''}"),
                        _buildInfoRow("Email:", data['email'] ?? 'N/A'),
                        _buildInfoRow("Teléfono:", data['phoneNumber'] ?? 'N/A'),
                        if (data['dni'] != null) _buildInfoRow("DNI/NIE:", data['dni']),

                        const SizedBox(height: 8),
                        InkWell(
                          onTap: canClickToReview ? () => Navigator.pushNamed(context, '/admin_licenses') : null,
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            decoration: BoxDecoration(
                                color: badgeColor.withAlpha(25),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: badgeColor)
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(badgeIcon, size: 14, color: badgeColor),
                                const SizedBox(width: 6),
                                Text(badgeText, style: TextStyle(color: badgeColor, fontWeight: FontWeight.bold, fontSize: 12)),
                                if (canClickToReview) const SizedBox(width: 4),
                                if (canClickToReview) const Icon(Icons.arrow_forward, size: 12, color: Colors.grey),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const Divider(height: 20, thickness: 1, color: Colors.grey),

                // --- 2. DATOS DEL BARCO ---
                const Text("⛵ Barco:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(boat?.name ?? "N/A", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      Text("Mat: ${boat?.id ?? 'N/A'}", style: const TextStyle(fontSize: 13, color: Colors.grey)),
                    ],
                  ),
                ),

                const Divider(height: 20, thickness: 1, color: Colors.grey),

                // --- 3. DESGLOSE DE PRECIOS (LEÍDO DE LA BD) ---
                const Text("💰 Desglose de Precios:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                  child: Column(
                    children: [
                      // Fechas
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildDetailBox("Recogida", _formatDateTime(booking.pickupDate)),
                          const Icon(Icons.arrow_forward, size: 16, color: Colors.grey),
                          _buildDetailBox("Devolución", _formatDateTime(booking.returnDate)),
                        ],
                      ),
                      const Divider(height: 16, color: Colors.grey),

                      // Valores guardados directamente
                      _buildPriceRow("Alquiler Barco", "${booking.rentalCost.toStringAsFixed(2)} €"),

                      if (booking.extrasCost > 0)
                        _buildPriceRow("Extras (Patrón/Catering)", "+ ${booking.extrasCost.toStringAsFixed(2)} €"),

                      if (booking.extrasCost == 0)
                        _buildPriceRow("Extras", "Ninguno", isBold: false),

                      const Divider(height: 16, color: Colors.grey),

                      // TOTAL GUARDADO
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("TOTAL PAGADO", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text("${booking.totalPrice.toStringAsFixed(2)} €",
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D233D))),
                        ],
                      ),
                    ],
                  ),
                ),

                // --- BOTONES DE ACCIÓN ---
                if (isPending) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.close, color: Colors.red),
                          label: const Text("Rechazar", style: TextStyle(color: Colors.red)),
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)),
                          onPressed: () => _handleAction(context, provider, booking.id, 'rejected'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.check, color: Colors.white),
                          label: const Text("Aceptar", style: TextStyle(color: Colors.white)),
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0D233D)),
                          onPressed: () => _checkLicenseAndApprove(context, provider, booking),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.undo, size: 18),
                      label: const Text("Volver a Pendiente"),
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.orange),
                      onPressed: () => _handleAction(context, provider, booking.id, 'pending'),
                    ),
                  )
                ]
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helpers visuales
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(text: "$label ", style: const TextStyle(color: Colors.grey, fontSize: 13)),
            TextSpan(text: value, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w500, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailBox(String label, String value) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildPriceRow(String label, String value, {bool isBold = true}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }

  // Lógica de Negocio
  void _checkLicenseAndApprove(BuildContext context, BoatProvider provider, Booking booking) async {
    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(booking.userId.id).get();
      if (!context.mounted) return;
      Navigator.pop(context);
      if (!userDoc.exists) { _showError(context, "Usuario no encontrado"); return; }

      final data = userDoc.data() as Map<String, dynamic>;
      final licenseData = data['nautical_license'] as Map<String, dynamic>?;
      final String lStatus = licenseData?['status'] ?? 'pending';

      if (lStatus == 'accepted') {
        _handleAction(context, provider, booking.id, 'confirmed');
        return;
      }
      _showLicenseWarningDialog(context, provider, booking, lStatus);
    } catch (e) {
      if (context.mounted) Navigator.pop(context);
      _showError(context, "Error: $e");
    }
  }

  void _showLicenseWarningDialog(BuildContext context, BoatProvider provider, Booking booking, String status) {
    final isPending = status == 'pending';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isPending ? "Licencia Pendiente" : "Licencia Denegada"),
        content: Text(isPending
            ? "El cliente tiene la licencia PENDIENTE. ¿Ir a revisar o aceptar bajo responsabilidad?"
            : "La licencia fue DENEGADA. ¿Ir a ver motivo o aceptar bajo responsabilidad?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancelar")),
          TextButton(onPressed: () { Navigator.pop(ctx); Navigator.pushNamed(context, '/admin_licenses'); }, child: const Text("Ir a Licencias")),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.orange), onPressed: () { Navigator.pop(ctx); _handleAction(context, provider, booking.id, 'confirmed'); }, child: const Text("Aceptar Igual")),
        ],
      ),
    );
  }

  void _handleAction(BuildContext context, BoatProvider provider, String id, String newStatus) async {
    try {
      if (newStatus == 'confirmed') {
        await provider.approveBooking(id);
      }else if (newStatus == 'rejected') {
        await provider.rejectBooking(id);
      }else if (newStatus == 'pending') {
        await FirebaseFirestore.instance.collection('bookings').doc(id).update({'status': 'pending'});
        await provider.fetchBoats();
      }
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(newStatus == 'confirmed' ? "Aceptada" : (newStatus == 'rejected' ? "Denegada" : "Revertida"))));
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  void _showError(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  String _formatTime(DateTime date) => "${date.day}/${date.month} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
  String _formatDateTime(DateTime date) => "${date.day}/${date.month} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
  String _formatDateLong(DateTime date) {
    const months = ["Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio", "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"];
    return "${date.day} de ${months[date.month - 1]} de ${date.year}";
  }
}