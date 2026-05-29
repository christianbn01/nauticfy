import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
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
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  final ScrollController _scrollController = ScrollController();
  bool _isFabVisible = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.position.userScrollDirection == ScrollDirection.reverse) {
        if (_isFabVisible) setState(() => _isFabVisible = false);
      } else if (_scrollController.position.userScrollDirection == ScrollDirection.forward) {
        if (!_isFabVisible) setState(() => _isFabVisible = true);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BoatProvider>().fetchBoats();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<Booking> _getBookingsForDay(DateTime day, BoatProvider provider) {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    // Obtenemos todas las reservas válidas del día
    return provider.bookings.where((b) =>
    b.status != 'rejected' &&
        b.pickupDate.isBefore(end) &&
        b.returnDate.isAfter(start)
    ).toList();
  }

  @override
  Widget build(BuildContext context) {
    final boatProvider = context.watch<BoatProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: AnimatedSlide(
        duration: const Duration(milliseconds: 300), offset: _isFabVisible ? Offset.zero : const Offset(0, 2),
        child: AnimatedOpacity(duration: const Duration(milliseconds: 300), opacity: _isFabVisible ? 1.0 : 0.0,
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const SizedBox(width: 56),
              GestureDetector(onTap: () => Navigator.pushNamed(context, '/admin_panel'),
                  child: Container(width: 55, height: 55, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withAlpha(25), blurRadius: 10, offset: const Offset(0, 4))]),
                      child: const Icon(Icons.home_filled, color: Color(0xFF0D233D), size: 30))),
              FloatingActionButton(heroTag: "add_btn", onPressed: () => Navigator.pushNamed(context, '/edit'), backgroundColor: const Color(0xFF0D233D), elevation: 4, child: const Icon(Icons.add, color: Colors.white)),
            ]),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(children: [
          _buildHeader(),
          _buildSearch(context),
          _buildCategoryFilters(boatProvider),
          _buildGlobalCalendar(boatProvider),

          const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: Align(alignment: Alignment.centerLeft, child: Text("Gestión de Flota", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey, fontSize: 12, letterSpacing: 1.1)))),
          Expanded(
            child: boatProvider.isLoading ? const Center(child: CircularProgressIndicator()) : ListView.builder(
              controller: _scrollController, itemCount: boatProvider.filteredBoats.length, padding: const EdgeInsets.only(top: 0, bottom: 100),
              itemBuilder: (context, index) {
                final boat = boatProvider.filteredBoats[index];
                return BoatAdminCard(boat: boat, onDelete: () => _showDeleteDialog(context, boatProvider, boat.id), onStatusChange: (status) => boatProvider.updateBoatStatus(boat.id, status), onTap: () => Navigator.pushNamed(context, '/details', arguments: boat));
              },
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(padding: const EdgeInsets.all(16.0), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Consumer<AuthProvider>(builder: (context, authProvider, child) {
        final user = authProvider.user;
        return GestureDetector(onTap: () => Navigator.pushNamed(context, '/profile'),
          child: Stack(alignment: Alignment.center, children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF0D233D).withAlpha(25), border: Border.all(color: const Color(0xFF0D233D), width: 1.5))),
            CircleAvatar(radius: 18, backgroundColor: Colors.transparent, backgroundImage: (user?.profileImageUrl != null && user!.profileImageUrl.isNotEmpty) ? (user.profileImageUrl.startsWith('http') ? NetworkImage(user.profileImageUrl) : AssetImage(user.profileImageUrl)) as ImageProvider : null,
                child: (user?.profileImageUrl == null || user!.profileImageUrl.isEmpty) ? const Icon(Icons.person, size: 20, color: Color(0xFF0D233D)) : null),
          ]),
        );
      }),
      const Text("Inventario Admin", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0D233D))),
      const SizedBox(width: 48),
    ]));
  }

  Widget _buildGlobalCalendar(BoatProvider provider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withAlpha(12), blurRadius: 10, offset: const Offset(0, 4))]),
      child: TableCalendar(
        locale: 'es_ES',
        firstDay: DateTime.utc(2024, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        calendarFormat: _calendarFormat,
        availableCalendarFormats: const {CalendarFormat.month: 'Mes', CalendarFormat.week: 'Semana'},
        startingDayOfWeek: StartingDayOfWeek.monday,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),

        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay;
          });
          Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => AdminBookingsPage(selectedDate: selectedDay))
          );
        },

        onFormatChanged: (format) { setState(() { _calendarFormat = format; }); },
        headerStyle: const HeaderStyle(formatButtonVisible: true, titleCentered: true, titleTextStyle: TextStyle(fontWeight: FontWeight.bold), formatButtonDecoration: BoxDecoration(color: Color(0xFF0D233D), borderRadius: BorderRadius.all(Radius.circular(12.0))), formatButtonTextStyle: TextStyle(color: Colors.white, fontSize: 12)),

        calendarBuilders: CalendarBuilders(
          // ✅ MARKER BUILDER CORREGIDO: SOLO MUESTRA NUMERO SI HAY PENDIENTES
          markerBuilder: (context, date, events) {
            final bookings = _getBookingsForDay(date, provider);

            // Filtramos solo las pendientes
            final pendingBookings = bookings.where((b) => b.status == 'pending').toList();

            // Si NO hay pendientes, no mostramos NADA (ni número ni punto)
            if (pendingBookings.isEmpty) return null;

            // Si hay pendientes, mostramos el número
            return Positioned(
              right: 1,
              bottom: 1,
              child: Container(
                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                alignment: Alignment.center,
                width: 18,
                height: 18,
                child: Text(
                  '${pendingBookings.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            );
          },

          defaultBuilder: (context, date, _) {
            final dayBookings = _getBookingsForDay(date, provider);
            final hasConfirmed = dayBookings.any((b) => b.status == 'confirmed');
            final hasPending = dayBookings.any((b) => b.status == 'pending');
            final isSelected = isSameDay(_selectedDay, date);
            final isToday = isSameDay(DateTime.now(), date);

            Color bgColor = Colors.white;
            Color textColor = Colors.black87;

            if (isSelected) {
              bgColor = const Color(0xFF0D233D);
              textColor = Colors.white;
            } else if (isToday) {
              bgColor = const Color(0xFF36A98C);
              textColor = Colors.white;
            }

            BoxDecoration? decoration;

            // Lógica visual de los días (Bordes y Colores)
            if (hasConfirmed && hasPending) {
              decoration = BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.orange, width: 3.0), // Borde Naranja si hay mezcla
              );
            } else if (hasConfirmed) {
              if (!isSelected && !isToday) {
                decoration = BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFEB4E3D), width: 2.0), // Borde Rojo si solo confirmadas
                );
              }
            } else if (hasPending) {
              if (!isSelected && !isToday) {
                decoration = BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.orange, width: 2.0), // Borde Naranja si solo pendientes
                );
              }
            }

            if (decoration == null) {
              if (isSelected) decoration = const BoxDecoration(color: Color(0xFF0D233D), shape: BoxShape.circle);
              else if (isToday) decoration = const BoxDecoration(color: Color(0xFF36A98C), shape: BoxShape.circle);
            }

            return Container(
              margin: const EdgeInsets.all(4.0),
              alignment: Alignment.center,
              decoration: decoration,
              child: Text('${date.day}', style: TextStyle(color: textColor, fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal)),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSearch(BuildContext context) {
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 16.0), child: TextField(onChanged: (value) => context.read<BoatProvider>().setSearchQuery(value), decoration: InputDecoration(hintText: "Busca por nombre, categoría o matrícula...", prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))));
  }

  Widget _buildCategoryFilters(BoatProvider provider) {
    final categories = [{"name": "Todos", "icon": Icons.apps}, {"name": "Lancha", "icon": Icons.directions_boat}, {"name": "Yate", "icon": Icons.directions_boat_filled}, {"name": "Velero", "icon": Icons.sailing}, {"name": "Catamarán", "icon": Icons.sailing_outlined}];
    return Container(height: 85, margin: const EdgeInsets.symmetric(vertical: 8), child: ListView.builder(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), itemCount: categories.length, itemBuilder: (context, index) {
      final cat = categories[index]; final isSelected = provider.selectedCategory == cat["name"];
      return GestureDetector(onTap: () => provider.setCategory(cat["name"] as String), child: AnimatedContainer(duration: const Duration(milliseconds: 250), margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), width: 80, decoration: BoxDecoration(color: isSelected ? const Color(0xFF0D233D) : Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: Colors.black.withAlpha(12), blurRadius: 5, offset: const Offset(0, 2))]), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(cat["icon"] as IconData, size: 20, color: isSelected ? const Color(0xFF26A69A) : Colors.black45), const SizedBox(height: 5), Text(cat["name"] as String, style: TextStyle(fontSize: 10, color: isSelected ? Colors.white : Colors.black87, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal))])));
    }));
  }

  void _showDeleteDialog(BuildContext context, BoatProvider provider, String id) {
    showDialog(context: context, builder: (context) => AlertDialog(title: const Text("¿Borrar barco?"), content: const Text("Esta acción no se puede deshacer."), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")), TextButton(onPressed: () async { await provider.deleteBoat(id); if (context.mounted) Navigator.pop(context); }, child: const Text("Borrar", style: TextStyle(color: Colors.red)))]));
  }
}