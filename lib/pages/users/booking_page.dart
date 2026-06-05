import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/boat_provider.dart';
import '../../models/boat_model.dart';
import '../../services/notification_service.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/custom_time_picker.dart';
import '../../core/config/license_hierarchy.dart';

class BookingPage extends StatefulWidget {
  final Boat boat;

  const BookingPage({super.key, required this.boat});

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  final _formKey = GlobalKey<FormState>();

  DateTime? _pickupDate;
  DateTime? _returnDate;

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedStartDay;
  DateTime? _selectedEndDay;

  bool _catering = false;
  bool _captain = false;

  double get _pricePerDay => widget.boat.pricePerDay;
  final double _priceCaptainPerDay = 80.0;
  final double _priceCateringPerDay = 45.0;
  final double _depositPercentage = 0.2;

  double _subtotalAlquiler = 0.0;
  double _subtotalExtras = 0.0;
  double _depositAmount = 0.0;
  double _totalPrice = 0.0;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    Intl.defaultLocale = 'es_ES';

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = context.read<BoatProvider>();
      if (provider.bookings.isEmpty) {
        await provider.fetchBoats();
      }
      if (mounted) {
        setState(() {});
      }
    });
  }



  void _calculatePrice() {
    if (_pickupDate != null && _returnDate != null) {
      final diff = _returnDate!.difference(_pickupDate!);

      if (diff.inSeconds <= 0) {
        setState(() {
          _subtotalAlquiler = 0.0;
          _subtotalExtras = 0.0;
          _depositAmount = 0.0;
          _totalPrice = 0.0;
        });
        return;
      }

      final daysFraction = diff.inHours / 24.0;
      _subtotalAlquiler = daysFraction * _pricePerDay;

      final extrasMultiplier = (daysFraction).ceilToDouble().clamp(1.0, double.infinity);

      double extrasTotal = 0.0;
      if (_captain) extrasTotal += extrasMultiplier * _priceCaptainPerDay;
      if (_catering) extrasTotal += extrasMultiplier * _priceCateringPerDay;
      _subtotalExtras = extrasTotal;

      _depositAmount = _pricePerDay * _depositPercentage;
      _totalPrice = _subtotalAlquiler + _subtotalExtras + _depositAmount;

      setState(() {});
    } else {
      setState(() {
        _subtotalAlquiler = 0.0;
        _subtotalExtras = 0.0;
        _depositAmount = 0.0;
        _totalPrice = 0.0;
      });
    }
  }

  bool _isDateOccupied(DateTime day, BoatProvider provider) {
    final today = DateTime.now();
    final targetDay = DateTime(day.year, day.month, day.day);
    if (targetDay.isBefore(DateTime(today.year, today.month, today.day))) return true;

    final occupiedBookings = provider.bookings.where((b) {
      return b.boatId.id == widget.boat.id &&
          (b.status == 'confirmed' || b.status == 'pending');
    }).toList();

    for (var booking in occupiedBookings) {
      final start = DateTime(booking.pickupDate.year, booking.pickupDate.month, booking.pickupDate.day);

      final isConfirmed = booking.status == 'confirmed';
      final end = DateTime(booking.returnDate.year, booking.returnDate.month, booking.returnDate.day)
          .add(isConfirmed ? const Duration(days: 1) : Duration.zero);

      if (!targetDay.isBefore(start) && !targetDay.isAfter(end)) return true;
    }
    return false;
  }

  bool _isRangeValid(DateTime start, DateTime end, BoatProvider provider) {
    DateTime current = start;
    while (!current.isAfter(end)) {
      if (_isDateOccupied(current, provider)) return false;
      current = current.add(const Duration(days: 1));
    }
    return true;
  }

  List<DateTime> _getOccupiedDays(BoatProvider provider) {
    final occupiedBookings = provider.bookings.where((b) {
      return b.boatId.id == widget.boat.id &&
          (b.status == 'confirmed' || b.status == 'pending');
    }).toList();

    final occupiedDays = <DateTime>[];
    for (var booking in occupiedBookings) {
      var current = booking.pickupDate;

      final isConfirmed = booking.status == 'confirmed';
      final endDay = DateTime(booking.returnDate.year, booking.returnDate.month, booking.returnDate.day)
          .add(isConfirmed ? const Duration(days: 1) : Duration.zero);

      while (!current.isAfter(endDay)) {
        occupiedDays.add(DateTime(current.year, current.month, current.day));
        current = current.add(const Duration(days: 1));
      }
    }
    return occupiedDays;
  }

  Future<void> _selectTime(BuildContext context, bool isPickup) async {
    if (_selectedStartDay == null) {
      _showError("Primero selecciona una fecha en el calendario.");
      return;
    }

    TimeOfDay initialTime = TimeOfDay.fromDateTime(
        isPickup ? (_pickupDate ?? DateTime.now()) : (_returnDate ?? DateTime.now())
    );

    await showDialog(
      context: context,
      builder: (context) {
        return CustomTimePickerWidget(
          title: isPickup ? "Hora de Recogida" : "Hora de Devolución",
          initialTime: initialTime,
          onTimeChanged: (newTime) {
            setState(() {
              DateTime dayToUse = isPickup
                  ? _selectedStartDay!
                  : (_selectedEndDay ?? _selectedStartDay!);

              if (isPickup) {
                _pickupDate = DateTime(dayToUse.year, dayToUse.month, dayToUse.day, newTime.hour, newTime.minute);
                if (_returnDate != null && _pickupDate!.isAfter(_returnDate!)) _returnDate = null;
              } else {
                _returnDate = DateTime(dayToUse.year, dayToUse.month, dayToUse.day, newTime.hour, newTime.minute);
                if (_pickupDate != null && _returnDate!.isBefore(_pickupDate!)) _returnDate = null;
              }
              _calculatePrice();
            });
          },
        );
      },
    );
  }

  Future<void> _validateLicenseAndSubmit() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.user == null) {
      _showError("Debes iniciar sesión.");
      return;
    }

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(authProvider.user!.uid).get();
    if (!userDoc.exists) {
      _showError("Datos de usuario no encontrados.");
      return;
    }

    final userData = userDoc.data() as Map<String, dynamic>;
    final licenseData = userData['nautical_license'] as Map<String, dynamic>?;


    if (_captain) {
      await _submitBooking();
      return;
    }

    final requiredLicense = widget.boat.requiredLicense.trim().toLowerCase();
    if (requiredLicense == 'sin licencia' || requiredLicense == 'n/a' || requiredLicense == 'none' || requiredLicense == '') {
      await _submitBooking();
      return;
    }

    // 3. Si el barco SÍ requiere licencia, validar al usuario
    if (licenseData == null || licenseData['status'] != 'accepted') {
      await _showLicenseWarningDialog(requireCaptain: true);
      return;
    }

    final userLicenseType = licenseData['license_type'] as String?;
    final userLevel = LicenseHierarchy.getLevel(userLicenseType);
    final requiredLevel = LicenseHierarchy.getLevel(widget.boat.requiredLicense);

    if (userLevel < requiredLevel) {
      await _showLicenseWarningDialog(requireCaptain: true);
      return;
    }

    await _submitBooking();
  }

  Future<void> _showLicenseWarningDialog({required bool requireCaptain}) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Licencia Insuficiente"),
          content: Text(
            requireCaptain
                ? "No tienes una licencia náutica válida registrada. Para reservar este barco es obligatorio contratar un capitán."
                : "Tu licencia actual no cubre el nivel requerido por este barco (${widget.boat.requiredLicense}). Se marcará automáticamente la opción 'Alquilar patrón'.",
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text("Cancelar")),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                setState(() {
                  _captain = true;
                });
                _calculatePrice();
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0D233D)),
              child: const Text("Aceptar", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _submitBooking() async {
    if (_pickupDate == null || _returnDate == null) {
      _showError("Por favor, selecciona fecha y hora de recogida y devolución.");
      return;
    }
    if (!_returnDate!.isAfter(_pickupDate!)) {
      _showError("La fecha/hora de devolución debe ser posterior a la de recogida.");
      return;
    }

    final boatProvider = context.read<BoatProvider>();
    if (!_isRangeValid(_pickupDate!, _returnDate!, boatProvider)) {
      _showError("El rango seleccionado contiene días ya reservados.");
      return;
    }

    final authProvider = context.read<AuthProvider>();
    if (authProvider.user == null) {
      _showError("Debes iniciar sesión.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final diff = _returnDate!.difference(_pickupDate!);
      final daysFraction = diff.inHours / 24.0;

      final rentalCost = daysFraction * _pricePerDay;

      final extrasMultiplier = (daysFraction).ceilToDouble().clamp(1.0, double.infinity);

      double extrasCost = 0.0;
      if (_captain) extrasCost += extrasMultiplier * _priceCaptainPerDay;
      if (_catering) extrasCost += extrasMultiplier * _priceCateringPerDay;

      final depositAmount = _pricePerDay * _depositPercentage;
      final totalPrice = rentalCost + extrasCost + depositAmount;

      final userRef = FirebaseFirestore.instance.collection('users').doc(authProvider.user!.uid);
      final boatRef = FirebaseFirestore.instance.collection('boats').doc(widget.boat.id);

      await boatProvider.createBooking(
        boatId: boatRef,
        userId: userRef,
        pickupDate: _pickupDate!,
        returnDate: _returnDate!,
        catering: _catering,
        captain: _captain,
        totalPrice: totalPrice,
        depositAmount: depositAmount,
        rentalCost: rentalCost,
        extrasCost: extrasCost,
      );

      final notificationService = NotificationService();
      final List<DocumentReference> adminRefs = await notificationService.getAdminRefs();

      final notification = BookingRequestNotification(
        boatName: widget.boat.name,
        customerName: "${authProvider.user!.firstName} ${authProvider.user!.lastName}",
        sender: userRef,
        adminRefs: adminRefs,
        boatRef: boatRef,
        pickupDate: _pickupDate!,
      );

      await notificationService.sendNotification(notification);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("¡Solicitud enviada!"), backgroundColor: Colors.green),
      );

      Navigator.pop(context, true);

    } catch (e) {
      if (!mounted) return;
      _showError(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  String _formatMonthTitle(DateTime date) => DateFormat.yMMMM('es_ES').format(date);

  Widget _buildBoatHeaderCard() {
    const themeColor = Color(0xFF0D233D);
    final imagePath = widget.boat.images.isNotEmpty
        ? (widget.boat.images[0].contains('assets/') ? widget.boat.images[0] : 'assets/images/boats/${widget.boat.images[0]}')
        : null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
            child: Container(
              width: double.infinity,
              height: 180,
              color: Colors.grey[200],
              child: imagePath != null
                  ? Image.asset(imagePath, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => const Icon(Icons.directions_boat, size: 50, color: Colors.grey))
                  : const Icon(Icons.directions_boat, size: 50, color: Colors.grey),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(widget.boat.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: themeColor), overflow: TextOverflow.ellipsis)),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text("${widget.boat.pricePerDay.toInt()}€", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: themeColor)),
                        const Text("/día", style: TextStyle(color: Colors.grey, fontSize: 10)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(children: [const Icon(Icons.badge_outlined, size: 16, color: Colors.grey), const SizedBox(width: 6), Text("Matrícula: ${widget.boat.id}", style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500))]),
                const SizedBox(height: 4),
                Row(children: [const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey), const SizedBox(width: 6), Text(widget.boat.portName, style: const TextStyle(color: Colors.grey))]),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.people_outline, size: 16, color: Colors.grey), const SizedBox(width: 6), Text("${widget.boat.capacity} personas", style: const TextStyle(color: Colors.grey)),
                    const Spacer(),
                    const Icon(Icons.card_membership, size: 16, color: Colors.grey), const SizedBox(width: 6), Text("Lic: ${widget.boat.requiredLicense}", style: const TextStyle(color: Colors.grey)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final boatProvider = context.watch<BoatProvider>();
    final occupiedDays = _getOccupiedDays(boatProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Confirmar reserva"),
        backgroundColor: const Color(0xFF0D233D),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 30),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBoatHeaderCard(),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: Text("Selecciona Fechas", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D233D))),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 5, offset: const Offset(0, 2))],
                ),
                margin: const EdgeInsets.symmetric(horizontal: 16),
                child: TableCalendar(
                  key: ValueKey(boatProvider.bookings.length),
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2030, 12, 31),
                  focusedDay: _focusedDay,
                  calendarFormat: CalendarFormat.month,
                  availableCalendarFormats: const {CalendarFormat.month: 'Mes'},
                  locale: 'es_ES',
                  startingDayOfWeek: StartingDayOfWeek.monday,
                  enabledDayPredicate: (day) => !_isDateOccupied(day, boatProvider),
                  selectedDayPredicate: (day) => isSameDay(day, _selectedStartDay) || isSameDay(day, _selectedEndDay),
                  onDaySelected: (selectedDay, focusedDay) {
                    setState(() {
                      _focusedDay = focusedDay;
                      if (_selectedStartDay == null) {
                        _selectedStartDay = selectedDay;
                        _selectedEndDay = null;
                        _pickupDate = DateTime(selectedDay.year, selectedDay.month, selectedDay.day, 10, 0);
                        _returnDate = null;
                      } else {
                        if (isSameDay(selectedDay, _selectedStartDay)) {
                          _selectedStartDay = null;
                          _selectedEndDay = null;
                          _pickupDate = null;
                          _returnDate = null;
                        } else if (selectedDay.isBefore(_selectedStartDay!)) {
                          _selectedStartDay = selectedDay;
                          _selectedEndDay = null;
                          _pickupDate = DateTime(selectedDay.year, selectedDay.month, selectedDay.day, 10, 0);
                          _returnDate = null;
                        } else {
                          _selectedEndDay = selectedDay;
                          _returnDate = DateTime(selectedDay.year, selectedDay.month, selectedDay.day, 10, 0);
                        }
                      }
                    });
                    if (_pickupDate != null && _returnDate != null) {
                      if (!_isRangeValid(_pickupDate!, _returnDate!, boatProvider)) {
                        _showError("Este rango contiene días ya reservados. Selecciona otras fechas.");
                        setState(() {
                          _selectedStartDay = null;
                          _selectedEndDay = null;
                          _pickupDate = null;
                          _returnDate = null;
                        });
                        return;
                      }
                    }
                    _calculatePrice();
                  },
                  calendarBuilders: CalendarBuilders(
                    defaultBuilder: (context, date, _) {
                      final isOccupied = occupiedDays.any((occupied) => isSameDay(occupied, date));
                      final isSelectedStart = isSameDay(date, _selectedStartDay);
                      final isSelectedEnd = isSameDay(date, _selectedEndDay);
                      final isToday = isSameDay(date, DateTime.now());
                      final isInBetween = _selectedStartDay != null && _selectedEndDay != null && date.isAfter(_selectedStartDay!) && date.isBefore(_selectedEndDay!);

                      if (isSelectedStart || isSelectedEnd) {
                        return Container(
                          margin: const EdgeInsets.all(4.0),
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(color: Color(0xFF0D233D), shape: BoxShape.circle),
                          child: Text('${date.day}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        );
                      }
                      if (isInBetween) {
                        return Container(
                          margin: const EdgeInsets.all(4.0),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: const Color(0xFF0D233D).withValues(alpha: 0.15), shape: BoxShape.circle),
                          child: Text('${date.day}', style: const TextStyle(color: Color(0xFF0D233D), fontWeight: FontWeight.bold)),
                        );
                      }
                      if (isToday) {
                        return Container(
                          margin: const EdgeInsets.all(4.0),
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(color: Color(0xFF36A98C), shape: BoxShape.circle),
                          child: Text('${date.day}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        );
                      }
                      if (isOccupied) {
                        return Container(
                          margin: const EdgeInsets.all(4.0),
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(color: Color(0xFFE0E0E0), shape: BoxShape.circle),
                          child: Text('${date.day}', style: const TextStyle(color: Color(0xFF757575), decoration: TextDecoration.lineThrough)),
                        );
                      }
                      return null;
                    },
                  ),
                  headerStyle: HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    titleTextFormatter: (date, locale) => _formatMonthTitle(date),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _selectTime(context, true),
                        icon: const Icon(Icons.access_time, color: Colors.white),
                        label: Text(
                          _pickupDate != null ? "Recogida: ${_formatTime(_pickupDate!)}" : "Hora Recogida",
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 56),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          backgroundColor: const Color(0xFF0D233D),
                          elevation: 2,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _selectTime(context, false),
                        icon: const Icon(Icons.access_time, color: Colors.white),
                        label: Text(
                          _returnDate != null ? "Devolución: ${_formatTime(_returnDate!)}" : "Hora Devolución",
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 56),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          backgroundColor: const Color(0xFF0D233D),
                          elevation: 2,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  "Servicios Adicionales",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D233D)),
                ),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                title: Text("Alquilar patrón (+${_priceCaptainPerDay.toStringAsFixed(0)}€/día)", style: const TextStyle(fontWeight: FontWeight.w500)),
                subtitle: const Text("Se cobra proporcionalmente a los días"),
                value: _captain,
                activeThumbColor: const Color(0xFF0D233D),
                onChanged: (val) {
                  setState(() => _captain = val);
                  _calculatePrice();
                },
              ),
              SwitchListTile(
                title: Text("Servicio de catering (+${_priceCateringPerDay.toStringAsFixed(0)}€/día)", style: const TextStyle(fontWeight: FontWeight.w500)),
                subtitle: const Text("Se cobra proporcionalmente a los días"),
                value: _catering,
                activeThumbColor: const Color(0xFF0D233D),
                onChanged: (val) {
                  setState(() => _catering = val);
                  _calculatePrice();
                },
              ),
              const SizedBox(height: 30),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF0D233D)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Alquiler (${_getTimeDurationText()}):", style: const TextStyle(fontSize: 14)),
                        Text("${_subtotalAlquiler.toStringAsFixed(2)} €", style: const TextStyle(fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 5),
                    if (_subtotalExtras > 0)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Extras (Proporcional):", style: TextStyle(fontSize: 14)),
                          Text("+ ${_subtotalExtras.toStringAsFixed(2)} €", style: const TextStyle(fontSize: 14)),
                        ],
                      ),
                    const Divider(height: 20, color: Color(0xFFBDBDBD)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Subtotal Servicio:", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        Text("${(_subtotalAlquiler + _subtotalExtras).toStringAsFixed(2)} €", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Fianza (Depósito seguro):", style: TextStyle(fontSize: 14, color: Colors.grey)),
                        Text("+ ${_depositAmount.toStringAsFixed(2)} €", style: const TextStyle(fontSize: 14, color: Colors.grey)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D233D),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("TOTAL A PAGAR AHORA:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                          Text("${_totalPrice.toStringAsFixed(2)} €", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text("* La fianza se devuelve tras la devolución del barco.", style: TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: PrimaryButton(
                  text: _isLoading ? "Procesando..." : "Confirmar reserva",
                  onPressed: (_pickupDate == null || _returnDate == null || _isLoading) ? null : () {
                    _validateLicenseAndSubmit();
                  },
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  String _getTimeDurationText() {
    if (_pickupDate != null && _returnDate != null) {
      final diff = _returnDate!.difference(_pickupDate!);
      final hours = diff.inHours;
      if (hours < 24) return "$hours horas";
      final days = hours ~/ 24;
      final remainingHours = hours % 24;
      return remainingHours == 0 ? "$days días" : "$days días y $remainingHours horas";
    }
    return "0 horas";
  }

  String _formatTime(DateTime date) => "${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
}