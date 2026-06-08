import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../providers/auth_provider.dart';
import '../../providers/boat_provider.dart';
import '../../models/booking_model.dart';
import 'widgets/boat_admin_card.dart';
import 'admin_bookings_page.dart';

class AdminInventoryPage extends StatefulWidget {
  const AdminInventoryPage({super.key});

  @override
  State<AdminInventoryPage> createState() => _AdminInventoryPageState();
}

class _AdminInventoryPageState extends State<AdminInventoryPage> {
  CalendarFormat _calendarFormat = CalendarFormat.week;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  final ScrollController _scrollController = ScrollController();
  bool _isFabVisible = true;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;

    // ✅ Escuchar clics en notificaciones mientras la app está en segundo plano
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationClick);

    // ✅ Comprobar si la app se abrió desde una notificación estando cerrada
    _checkInitialMessage();

    _scrollController.addListener(() {
      if (_scrollController.position.userScrollDirection == ScrollDirection.reverse) {
        if (_isFabVisible) setState(() => _isFabVisible = false);
      } else if (_scrollController.position.userScrollDirection == ScrollDirection.forward) {
        if (!_isFabVisible) setState(() => _isFabVisible = true);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<BoatProvider>().fetchBoats();
      }
    });
  }

  Future<void> _checkInitialMessage() async {
    final RemoteMessage? initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationClick(initialMessage);
    }
  }

  void _handleNotificationClick(RemoteMessage message) {
    if (message.data['type'] == 'new_booking' || message.data['category'] == 'booking_request') {
      final String? pickupDateStr = message.data['pickupDate'];
      final String? bookingId = message.data['bookingId'];

      if (pickupDateStr != null && bookingId != null) {
        try {
          final DateTime pickupDate = DateTime.parse(pickupDateStr);

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AdminBookingsPage(
                selectedDate: pickupDate,
                expandedBookingId: bookingId,
              ),
            ),
          );
        } catch (e) {
          debugPrint("Error navigating from notification: $e");
        }
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final boatProvider = context.watch<BoatProvider>();
    final filteredBoats = boatProvider.filteredBoats;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: AnimatedSlide(
        duration: const Duration(milliseconds: 300),
        offset: _isFabVisible ? Offset.zero : const Offset(0, 2),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: _isFabVisible ? 1.0 : 0.0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 56),
                GestureDetector(
                  onTap: () => Navigator.pushNamed(context, '/admin_panel'),
                  child: Container(
                    width: 55,
                    height: 55,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.home_filled,
                      color: Color(0xFF0D233D),
                      size: 30,
                    ),
                  ),
                ),
                FloatingActionButton(
                  heroTag: "add_btn",
                  onPressed: () => Navigator.pushNamed(context, '/edit'),
                  backgroundColor: const Color(0xFF0D233D),
                  elevation: 4,
                  child: const Icon(Icons.add, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearch(context),
            _buildCategoryFilters(boatProvider),
            _buildGlobalCalendar(boatProvider),
            _buildSelectedBookingsSummary(boatProvider),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Gestión de Flota",
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blueGrey,
                      fontSize: 12,
                      letterSpacing: 1.1),
                ),
              ),
            ),
            Expanded(
              child: boatProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                controller: _scrollController,
                itemCount: filteredBoats.length,
                padding: const EdgeInsets.only(top: 0, bottom: 100),
                itemBuilder: (context, index) {
                  final boat = filteredBoats[index];
                  return BoatAdminCard(
                    boat: boat,
                    onDelete: () =>
                        _showDeleteDialog(context, boatProvider, boat.id),
                    onStatusChange: (status) =>
                        boatProvider.updateBoatStatus(boat.id, status),
                    onTap: () => Navigator.pushNamed(context, '/details',
                        arguments: boat),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Consumer<AuthProvider>(
            builder: (context, authProvider, child) {
              final user = authProvider.user;
              return GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/profile'),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF0D233D).withValues(alpha: 0.1),
                        border: Border.all(color: const Color(0xFF0D233D), width: 1.5),
                      ),
                    ),
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.transparent,
                      backgroundImage: (user?.profileImageUrl != null &&
                          user!.profileImageUrl.isNotEmpty)
                          ? (user.profileImageUrl.startsWith('http')
                          ? NetworkImage(user.profileImageUrl)
                          : AssetImage(user.profileImageUrl)) as ImageProvider
                          : null,
                      child: (user?.profileImageUrl == null ||
                          user!.profileImageUrl.isEmpty)
                          ? const Icon(Icons.person, size: 20, color: Color(0xFF0D233D))
                          : null,
                    ),
                  ],
                ),
              );
            },
          ),
          const Text(
            "Inventario Admin",
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0D233D)),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildGlobalCalendar(BoatProvider provider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TableCalendar(
        key: ValueKey(provider.bookings.length + provider.bookings.hashCode),

        locale: 'es_ES',
        firstDay: DateTime.utc(2024, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        calendarFormat: _calendarFormat,
        availableCalendarFormats: const {
          CalendarFormat.month: 'Mes',
          CalendarFormat.week: 'Semana',
        },
        startingDayOfWeek: StartingDayOfWeek.monday,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        onDaySelected: (selectedDay, focusedDay) {
          final isAlreadySelected = isSameDay(_selectedDay, selectedDay);

          setState(() {
            _focusedDay = focusedDay;

            if (isAlreadySelected) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AdminBookingsPage(selectedDate: selectedDay),
                ),
              );
            } else {
              _selectedDay = selectedDay;
            }
          });
        },
        onFormatChanged: (format) {
          setState(() {
            _calendarFormat = format;
          });
        },
        headerStyle: const HeaderStyle(
          formatButtonVisible: true,
          titleCentered: true,
          titleTextStyle: TextStyle(fontWeight: FontWeight.bold),
          formatButtonDecoration: BoxDecoration(
            color: Color(0xFF0D233D),
            borderRadius: BorderRadius.all(Radius.circular(12.0)),
          ),
          formatButtonTextStyle: TextStyle(color: Colors.white, fontSize: 12),
        ),
        calendarBuilders: CalendarBuilders(
          defaultBuilder: (context, date, _) {
            final bookingsForDay = _getBookingsForDate(provider, date);
            final hasConfirmed = bookingsForDay.any((b) => b.status == 'confirmed');
            final hasPending = bookingsForDay.any((b) => b.status == 'pending');
            final isSelected = isSameDay(_selectedDay, date);
            final isToday = isSameDay(DateTime.now(), date);

            Color bgColor = Colors.white;
            Color textColor = Colors.black87;
            Color borderColor = Colors.transparent;
            double borderWidth = 0;

            if (isSelected) {
              bgColor = const Color(0xFF0D233D);
              textColor = Colors.white;
            } else if (isToday) {
              bgColor = const Color(0xFF36A98C);
              textColor = Colors.white;
            } else if (hasPending && hasConfirmed) {
              bgColor = Colors.orange.withValues(alpha: 0.2);
              borderColor = Colors.orange;
              borderWidth = 2;
            } else if (hasPending) {
              bgColor = Colors.orange.withValues(alpha: 0.2);
              borderColor = Colors.orange;
              borderWidth = 2;
            } else if (hasConfirmed) {
              bgColor = Colors.red.withValues(alpha: 0.15);
              borderColor = Colors.red;
              borderWidth = 2;
            }

            return Container(
              margin: const EdgeInsets.all(4.0),
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
                border: borderWidth > 0 ? Border.all(color: borderColor, width: borderWidth) : null,
              ),
              alignment: Alignment.center,
              child: Text(
                '${date.day}',
                style: TextStyle(
                  color: textColor,
                  fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                  fontSize: 15,
                ),
              ),
            );
          },
          markerBuilder: (context, date, events) {
            final bookingsForDay = _getBookingsForDate(provider, date);
            final pendingCount = bookingsForDay.where((b) => b.status == 'pending').length;

            if (pendingCount == 0) return null;

            return Positioned(
              bottom: 2,
              right: 2,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.orange,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 2, offset: Offset(0, 1))],
                ),
                constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                alignment: Alignment.center,
                child: Text(
                  '$pendingCount',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold, height: 1),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Booking> _getBookingsForDate(BoatProvider provider, DateTime date) {
    final current = DateTime(date.year, date.month, date.day);
    return provider.bookings.where((b) {
      try {
        if (b.status == 'rejected') return false;
        if (b.pickupDate.year == 1970 || b.returnDate.year == 1970) return false;

        final start = DateTime(b.pickupDate.year, b.pickupDate.month, b.pickupDate.day);
        final end = DateTime(b.returnDate.year, b.returnDate.month, b.returnDate.day);

        // Lógica de limpieza: si está confirmada, bloquea un día extra
        final isConfirmed = b.status == 'confirmed';
        final cleaningEnd = end.add(isConfirmed ? const Duration(days: 1) : Duration.zero);

        return !current.isBefore(start) && !current.isAfter(cleaningEnd);
      } catch (e) {
        debugPrint('Error filtrando reserva ${b.id}: $e');
        return false;
      }
    }).toList();
  }

  Widget _buildSelectedBookingsSummary(BoatProvider provider) {
    if (_selectedDay == null) return const SizedBox.shrink();

    final dayBookings = _getBookingsForDate(provider, _selectedDay!);
    if (dayBookings.isEmpty) return const SizedBox.shrink();

    final pendingCount = dayBookings.where((b) => b.status == 'pending').length;
    final confirmedCount = dayBookings.where((b) => b.status == 'confirmed').length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 5, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Resumen del ${DateFormat('dd/MM/yyyy').format(_selectedDay!)}",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0D233D))),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Reservas pendientes:", style: TextStyle(fontSize: 14)),
              Text("$pendingCount", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.orange)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Reservas confirmadas:", style: TextStyle(fontSize: 14)),
              Text("$confirmedCount", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFFEB4E3D))),
            ],
          ),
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
          hintText: "Busca por nombre, categoría o matrícula...",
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

  Widget _buildCategoryFilters(BoatProvider provider) {
    final categories = [
      {"name": "Todos", "icon": Icons.apps},
      {"name": "Lancha", "icon": Icons.directions_boat},
      {"name": "Yate", "icon": Icons.directions_boat_filled},
      {"name": "Velero", "icon": Icons.sailing},
      {"name": "Catamarán", "icon": Icons.sailing_outlined},
      {"name": "Moto de agua", "icon": Icons.motorcycle_outlined},
    ];

    return Container(
      height: 85,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = provider.selectedCategory == cat["name"];
          return GestureDetector(
            onTap: () => provider.setCategory(cat["name"] as String),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              width: 80,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF0D233D) : Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    cat["icon"] as IconData,
                    size: 20,
                    color: isSelected ? const Color(0xFF26A69A) : Colors.black45,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    cat["name"] as String,
                    style: TextStyle(
                      fontSize: 10,
                      color: isSelected ? Colors.white : Colors.black87,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
          );
        },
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
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancelar")),
          TextButton(
            onPressed: () async {
              await provider.deleteBoat(id);
              if (context.mounted) {
                Navigator.pop(context);
              }
            },
            child: const Text("Borrar", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}