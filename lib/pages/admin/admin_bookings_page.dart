import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../core/config/license_hierarchy.dart';
import '../../providers/boat_provider.dart';
import '../../models/booking_model.dart';

class AdminBookingsPage extends StatefulWidget {
  final DateTime? selectedDate;
  final String? expandedBookingId;

  const AdminBookingsPage({super.key, this.selectedDate, this.expandedBookingId});

  @override
  State<AdminBookingsPage> createState() => _AdminBookingsPageState();
}

class _AdminBookingsPageState extends State<AdminBookingsPage> {
  String _filterStatus = 'all';
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    if (widget.expandedBookingId != null) {
      _filterStatus = 'pending';
    }
  }

  void _changeFilter(String newStatus) {
    setState(() {
      _filterStatus = newStatus;
    });
  }

  @override
  Widget build(BuildContext context) {
    final boatProvider = context.watch<BoatProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.selectedDate != null ? "Reservas del Día" : "Gestión Global"),
            if (widget.selectedDate != null)
              Text(_formatDateLong(widget.selectedDate!),
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.normal,
                      color: Colors.white70))
          ],
        ),
        backgroundColor: const Color(0xFF0D233D),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildFilterTabs(),
          Expanded(
            child: widget.selectedDate != null
                ? _buildDayView(boatProvider)
                : _buildGlobalView(boatProvider),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          _buildTab('Pendientes', 'pending'),
          _buildTab('Confirmadas', 'confirmed'),
          _buildTab('Todas', 'all'),
        ],
      ),
    );
  }

  Widget _buildTab(String label, String value) {
    final isSelected = _filterStatus == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => _changeFilter(value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected ? const Color(0xFF0D233D) : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? const Color(0xFF0D233D) : Colors.grey,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDayView(BoatProvider provider) {
    final start = DateTime(widget.selectedDate!.year, widget.selectedDate!.month,
        widget.selectedDate!.day);
    final end = start.add(const Duration(days: 1));

    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('bookings')
          .where('pickupDate', isGreaterThanOrEqualTo: start)
          .where('pickupDate', isLessThan: end)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: Color(0xFF0D233D)));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
              child: Text("No hay reservas para este día.",
                  style: TextStyle(color: Colors.grey.shade600)));
        }

        final dayBookings = snapshot.data!.docs
            .map((doc) => Booking.fromFirestore(
            doc.data() as Map<String, dynamic>, doc.id))
            .where((b) => b.status != 'rejected')
            .toList();

        final filtered = _applyStatusFilter(dayBookings);

        if (filtered.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                _filterStatus == 'pending'
                    ? "No hay reservas pendientes."
                    : _filterStatus == 'confirmed'
                    ? "No hay reservas confirmadas."
                    : "No hay reservas.",
                style: TextStyle(color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return _buildList(filtered);
      },
    );
  }

  Widget _buildGlobalView(BoatProvider provider) {
    if (provider.bookings.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFF0D233D)));
    }

    final allBookings = provider.bookings
        .where((b) => b.status != 'rejected')
        .toList()
      ..sort((a, b) => a.pickupDate.compareTo(b.pickupDate));

    final filtered = _applyStatusFilter(allBookings);

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            _filterStatus == 'pending'
                ? "No hay reservas pendientes."
                : _filterStatus == 'confirmed'
                ? "No hay reservas confirmadas."
                : "No hay reservas.",
            style: TextStyle(color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return _buildList(filtered);
  }

  List<Booking> _applyStatusFilter(List<Booking> list) {
    if (_filterStatus == 'pending') {
      return list.where((b) => b.status == 'pending').toList();
    }
    if (_filterStatus == 'confirmed') {
      return list.where((b) => b.status == 'confirmed').toList();
    }
    return list;
  }

  Widget _buildList(List<Booking> bookings) {
    Map<String, List<Booking>> grouped = {};
    for (var b in bookings) {
      String key = DateFormat('yyyy-MM-dd').format(b.pickupDate);
      grouped.putIfAbsent(key, () => []).add(b);
    }
    final sortedDates = grouped.keys.toList()..sort();

    return ListView.builder(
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
              child: Text(header,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFF0D233D))),
            ),
            ...dayList.map((booking) => _buildDetailedCard(booking)),
            const SizedBox(height: 10),
          ],
        );
      },
    );
  }

  Widget _buildDetailedCard(Booking booking) {
    final boatProvider = context.read<BoatProvider>();
    final isPending = booking.status == 'pending';
    final shouldExpand = isPending ||
        (widget.expandedBookingId != null &&
            booking.id == widget.expandedBookingId);
    final boat = boatProvider.getBoatById(booking.boatId.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: isPending ? const Color(0xFFFFF3E0) : const Color(0xFFE8F0FE),
      child: ExpansionTile(
        initiallyExpanded: shouldExpand,
        title: Row(
          children: [
            Icon(
                isPending
                    ? Icons.hourglass_empty
                    : Icons.check_circle,
                color: isPending ? Colors.orange : const Color(0xFF0D233D)),
            const SizedBox(width: 10),
            Expanded(
                child: Text(boat?.name ?? "Barco",
                    style: const TextStyle(fontWeight: FontWeight.bold))),
            if (isPending)
              const Chip(
                  label: Text("PENDIENTE",
                      style: TextStyle(fontSize: 9, color: Colors.white)),
                  backgroundColor: Colors.orange,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap)
          ],
        ),
        subtitle: Text(
            "${_formatTime(booking.pickupDate)} ➔ ${_formatTime(booking.returnDate)}"),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("👤 Datos del Cliente:",
                    style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('users')
                      .doc(booking.userId.id)
                      .get(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || !snapshot.data!.exists) {
                      return const CircularProgressIndicator();
                    }
                    final data =
                    snapshot.data!.data() as Map<String, dynamic>;

                    Map<String, dynamic>? licenseData;
                    if (data.containsKey('nautical_license')) {
                      licenseData =
                      data['nautical_license'] as Map<String, dynamic>?;
                    }

                    final String lStatus =
                        licenseData?['status'] ?? 'pending';
                    String clientLicenseType = 'Sin licencia';
                    if (licenseData != null) {
                      clientLicenseType = licenseData['license_type'] ??
                          licenseData['type'] ??
                          'Sin licencia';
                    }
                    final String boatRequiredLicense =
                        boat?.requiredLicense ?? 'N/A';

                    Color badgeColor = Colors.orange;
                    String badgeText = "Licencia Pendiente";
                    IconData badgeIcon = Icons.hourglass_empty;
                    bool canClickToReview = false;

                    if (lStatus == 'accepted') {
                      badgeColor = Colors.green;
                      badgeText = "Licencia Aprobada: $clientLicenseType";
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
                        _buildInfoRow(
                            "Nombre completo:",
                            "${data['firstName'] ?? data['firstname'] ?? ''} ${data['lastName'] ?? data['lastname'] ?? ''}"),
                        _buildInfoRow(
                            "Email:", data['email'] ?? 'N/A'),
                        _buildInfoRow("Teléfono:",
                            data['phoneNumber'] ?? data['phone'] ?? 'N/A'),
                        if (data['dni'] != null)
                          _buildInfoRow("DNI/NIE:", data['dni']),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border:
                              Border.all(color: Colors.grey.shade300)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("📋 Validación de Licencias",
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13)),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            Text("Requerida:",
                                                style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.grey.shade600)),
                                            Text(boatRequiredLicense,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13))
                                          ])),
                                  const Icon(Icons.arrow_forward,
                                      size: 16, color: Colors.grey),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            Text("Cliente:",
                                                style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.grey.shade600)),
                                            Text(clientLicenseType,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13))
                                          ])),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _buildLicenseValidationBadge(
                                  boatRequiredLicense,
                                  clientLicenseType,
                                  lStatus,
                                  booking.captain),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: canClickToReview
                              ? () => Navigator.pushNamed(
                              context, '/admin_licenses')
                              : null,
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 6),
                            decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: badgeColor)),
                            child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(badgeIcon,
                                      size: 14, color: badgeColor),
                                  const SizedBox(width: 6),
                                  Text(badgeText,
                                      style: TextStyle(
                                          color: badgeColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12)),
                                  if (canClickToReview)
                                    const SizedBox(width: 4),
                                  if (canClickToReview)
                                    const Icon(Icons.arrow_forward,
                                        size: 12, color: Colors.grey)
                                ]),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const Divider(height: 20, thickness: 1, color: Colors.grey),
                const Text("⛵ Barco:",
                    style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(boat?.name ?? "N/A",
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w500)),
                        Text("Mat: ${boat?.id ?? 'N/A'}",
                            style: const TextStyle(
                                fontSize: 13, color: Colors.grey))
                      ]),
                ),
                const Divider(height: 20, thickness: 1, color: Colors.grey),
                const Text("💰 Desglose de Precios:",
                    style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8)),
                  child: Builder(builder: (context) {
                    final durationHours = booking.returnDate
                        .difference(booking.pickupDate)
                        .inHours
                        .toDouble();
                    final days = (durationHours / 24.0)
                        .ceilToDouble()
                        .clamp(1.0, double.infinity);

                    double displayExtras = booking.extrasCost;
                    if (displayExtras == 0 &&
                        (booking.captain || booking.catering)) {
                      if (booking.captain) displayExtras += days * 80.0;
                      if (booking.catering) displayExtras += days * 45.0;
                    }

                    double depositToShow = booking.depositAmount;
                    if (depositToShow == 0 || depositToShow < 0) {
                      depositToShow = boat?.pricePerDay != null
                          ? boat!.pricePerDay * 0.20
                          : 0.0;
                    }

                    final displayTotal =
                        booking.rentalCost + displayExtras + depositToShow;

                    return Column(
                      children: [
                        Row(
                            mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                            children: [
                              _buildDetailBox("Recogida",
                                  _formatDateTime(booking.pickupDate)),
                              const Icon(Icons.arrow_forward,
                                  size: 16, color: Colors.grey),
                              _buildDetailBox("Devolución",
                                  _formatDateTime(booking.returnDate))
                            ]),
                        const Divider(height: 16, color: Colors.grey),
                        _buildPriceRow("Alquiler Barco",
                            "${booking.rentalCost.toStringAsFixed(2)} €"),
                        if (displayExtras > 0)
                          _buildPriceRow("Extras (Capitán/Catering)",
                              "+ ${displayExtras.toStringAsFixed(2)} €")
                        else
                          _buildPriceRow("Extras", "Ninguno",
                              isBold: false),
                        _buildPriceRow("Fianza/Depósito (20%)",
                            "+ ${depositToShow.toStringAsFixed(2)} €"),
                        const Divider(height: 16, color: Colors.grey),
                        Row(
                            mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                            children: [
                              const Text("TOTAL PAGADO",
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14)),
                              Text("${displayTotal.toStringAsFixed(2)} €",
                                  style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0D233D)))
                            ]),
                      ],
                    );
                  }),
                ),
                if (isPending) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                          child: ElevatedButton(
                              onPressed: _isProcessing
                                  ? null
                                  : () =>
                                  _handleAction(booking.id, 'rejected'),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                  minimumSize:
                                  const Size(double.infinity, 48),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(8)),
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12)),
                              child: _isProcessing
                                  ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white))
                                  : const Text("RECHAZAR",
                                  style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5)))),
                      const SizedBox(width: 12),
                      Expanded(
                          child: ElevatedButton(
                              onPressed: _isProcessing
                                  ? null
                                  : () =>
                                  _checkLicenseAndApprove(booking),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                  const Color(0xFF0D233D),
                                  foregroundColor: Colors.white,
                                  minimumSize:
                                  const Size(double.infinity, 48),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(8)),
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12)),
                              child: _isProcessing
                                  ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white))
                                  : const Text("ACEPTAR",
                                  style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5)))),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isProcessing
                          ? null
                          : () => _handleAction(booking.id, 'pending'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        elevation: 0,
                        padding:
                        const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text("VOLVER A PENDIENTE",
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5)),
                    ),
                  ),
                ]
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLicenseValidationBadge(
      String required, String client, String status, bool hasCaptain) {
    if (hasCaptain) {
      return Container(
          padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.blue, width: 1)),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.person_outline, size: 14, color: Colors.blue),
            SizedBox(width: 6),
            Text("Capitán contratado - Licencia no requerida",
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.blue))
          ]));
    }
    if (required.toLowerCase().trim() == 'sin licencia' ||
        required == 'N/A') {
      return Container(
          padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.grey, width: 1)),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.info_outline, size: 14, color: Colors.grey),
            SizedBox(width: 6),
            Text("No se requiere licencia para este barco",
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey))
          ]));
    }
    if (status == 'rejected') {
      return Container(
          padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.red, width: 1)),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cancel, size: 14, color: Colors.red),
            SizedBox(width: 6),
            Text("Licencia denegada (No válida)",
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.red))
          ]));
    }
    if (status == 'pending') {
      return Container(
          padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.orange, width: 1)),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.hourglass_empty,
                size: 14, color: Colors.orange),
            SizedBox(width: 6),
            Text("Licencia pendiente de validación",
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.orange))
          ]));
    }
    final isValid = status == 'accepted' &&
        LicenseHierarchy.canSkipperBoat(client, required);
    return Container(
        padding:
        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
            color: isValid
                ? Colors.green.withValues(alpha: 0.1)
                : Colors.orange.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
                color: isValid ? Colors.green : Colors.orange,
                width: 1)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(isValid ? Icons.verified_user : Icons.warning_amber_rounded,
              size: 14, color: isValid ? Colors.green : Colors.orange),
          const SizedBox(width: 6),
          Text(
              isValid
                  ? "Licencia válida para este barco"
                  : "Nivel de licencia insuficiente",
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isValid ? Colors.green : Colors.orange))
        ]));
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.0),
        child: RichText(
            text: TextSpan(children: [
              TextSpan(
                  text: "$label ",
                  style:
                  const TextStyle(color: Colors.grey, fontSize: 13)),
              TextSpan(
                  text: value,
                  style: const TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.w500,
                      fontSize: 13))
            ])));
  }

  Widget _buildDetailBox(String label, String value) {
    return Column(children: [
      Text(label,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
      Text(value,
          style: const TextStyle(
              fontSize: 12, fontWeight: FontWeight.bold))
    ]);
  }

  Widget _buildPriceRow(String label, String value,
      {bool isBold = true}) {
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.0),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 13, color: Colors.grey.shade700)),
              Text(value,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                      isBold ? FontWeight.bold : FontWeight.normal))
            ]));
  }

  void _checkLicenseAndApprove(Booking booking) async {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
        const Center(child: CircularProgressIndicator()));
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(booking.userId.id)
          .get();
      if (!context.mounted) return;
      Navigator.pop(context);
      if (!userDoc.exists) {
        _showError("Usuario no encontrado");
        return;
      }
      final data = userDoc.data() as Map<String, dynamic>;
      final licenseData =
      data['nautical_license'] as Map<String, dynamic>?;
      final String lStatus = licenseData?['status'] ?? 'pending';
      if (lStatus == 'accepted') {
        _handleAction(booking.id, 'confirmed');
        return;
      }
      _showLicenseWarningDialog(booking, lStatus);
    } catch (e) {
      if (context.mounted) Navigator.pop(context);
      _showError("Error: $e");
    }
  }

  void _showLicenseWarningDialog(Booking booking, String status) {
    final isPending = status == 'pending';
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
            title: Text(isPending
                ? "Licencia Pendiente"
                : "Licencia Denegada"),
            content: Text(isPending
                ? "El cliente tiene la licencia PENDIENTE. ¿Ir a revisar o aceptar bajo responsabilidad?"
                : "La licencia fue DENEGADA. ¿Ir a ver motivo o aceptar bajo responsabilidad?"),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text("Cancelar")),
              TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pushNamed(context, '/admin_licenses');
                  },
                  child: const Text("Ir a Licencias")),
              ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _handleAction(booking.id, 'confirmed');
                  },
                  child: const Text("Aceptar Igual"))
            ]));
  }

  void _handleAction(String id, String newStatus) async {
    if (_isProcessing) return;
    _isProcessing = true;
    setState(() {});

    try {
      final provider = context.read<BoatProvider>();
      await provider.setBookingStatus(id, newStatus);

      if (mounted) {
        String title;
        String message;
        Color color;
        IconData icon;

        if (newStatus == 'confirmed') {
          title = "Reserva Aceptada";
          message = "Confirmada correctamente.";
          color = const Color(0xFF26A98C);
          icon = Icons.check_circle;
        } else if (newStatus == 'rejected') {
          title = "Reserva Denegada";
          message = "Denegada.";
          color = Colors.red;
          icon = Icons.cancel;
        } else {
          title = "Reserva Pendiente";
          message = "Vuelta a estado pendiente.";
          color = Colors.orange;
          icon = Icons.hourglass_empty;
        }

        _showQuickFeedback(title, message, color, icon);
      }
    } catch (e) {
      if (mounted) _showError("Error: $e");
    } finally {
      if (mounted) {
        _isProcessing = false;
        setState(() {});
      }
    }
  }

  void _showQuickFeedback(
      String title, String message, Color color, IconData icon) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  Text(message,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(12),
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  String _formatTime(DateTime date) =>
      "${date.day}/${date.month} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";

  String _formatDateTime(DateTime date) =>
      "${date.day}/${date.month} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";

  String _formatDateLong(DateTime date) {
    const months = [
      "Enero",
      "Febrero",
      "Marzo",
      "Abril",
      "Mayo",
      "Junio",
      "Julio",
      "Agosto",
      "Septiembre",
      "Octubre",
      "Noviembre",
      "Diciembre"
    ];
    return "${date.day} de ${months[date.month - 1]} de ${date.year}";
  }
}