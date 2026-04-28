import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/boat_provider.dart';
import '../../models/booking_model.dart';
import 'widgets/boat_admin_card.dart';

class AdminInventoryPage extends StatefulWidget {
  const AdminInventoryPage({super.key});

  @override
  State<AdminInventoryPage> createState() => _AdminInventoryPageState();
}

class _AdminInventoryPageState extends State<AdminInventoryPage> {
  CalendarFormat _calendarFormat = CalendarFormat.week;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  List<Booking> _selectedDayBookings = [];

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateSelectedBookings();
    });
  }

  void _updateSelectedBookings() {
    final provider = context.read<BoatProvider>();
    setState(() {
      _selectedDayBookings = provider.bookings.where((b) {
        return b.date.year == _selectedDay!.year &&
            b.date.month == _selectedDay!.month &&
            b.date.day == _selectedDay!.day;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final boatProvider = context.watch<BoatProvider>();
    final filteredBoats = boatProvider.filteredBoats;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/edit'),
        backgroundColor: const Color(0xFF0D233D),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearch(context),
            _buildCategoryFilters(boatProvider),

            _buildGlobalCalendar(boatProvider),

            if (_selectedDayBookings.isNotEmpty)
              _buildSelectedBookingsList(boatProvider),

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
                      letterSpacing: 1.1
                  ),
                ),
              ),
            ),

            Expanded(
              child: boatProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                itemCount: filteredBoats.length,
                padding: const EdgeInsets.only(top: 0, bottom: 80),
                itemBuilder: (context, index) {
                  final boat = filteredBoats[index];
                  return BoatAdminCard(
                    boat: boat,
                    onDelete: () => _showDeleteDialog(context, boatProvider, boat.id),
                    onStatusChange: (status) => boatProvider.updateBoatStatus(boat.id, status),
                    onTap: () => Navigator.pushNamed(context, '/details', arguments: boat),
                  );
                },
              ),
            ),
          ],
        ),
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
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay;
          });
          _updateSelectedBookings();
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
        calendarStyle: const CalendarStyle(
          todayDecoration: BoxDecoration(
            color: Color(0xFF36A98C),
            shape: BoxShape.circle,
          ),
          selectedDecoration: BoxDecoration(
            color: Color(0xFF0D233D),
            shape: BoxShape.circle,
          ),
          markerDecoration: BoxDecoration(
            color: Color(0xFFEB4E3D),
            shape: BoxShape.circle,
          ),
        ),
        eventLoader: (day) {
          return provider.bookings.where((b) {
            return b.date.year == day.year &&
                b.date.month == day.month &&
                b.date.day == day.day;
          }).toList();
        },
      ),
    );
  }

  Widget _buildSelectedBookingsList(BoatProvider provider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Detalles de Alquiler",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          ..._selectedDayBookings.map((booking) {
            final boat = provider.getBoatById(booking.boatId);

            return Card(
              elevation: 0,
              color: const Color(0xFFE8F0FE),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF0D233D),
                  child: Icon(Icons.person, color: Colors.white, size: 20),
                ),
                title: Text(boat?.name ?? "Cargando barco...",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance.collection('users').doc(booking.userId).get(),
                  builder: (context, snapshot) {
                    String cliente = "Cargando...";
                    if (snapshot.hasData && snapshot.data!.exists) {
                      final userData = snapshot.data!.data() as Map<String, dynamic>;
                      cliente = userData['email'] ?? 'Usuario sin nombre';
                    } else if (snapshot.hasError) {
                      cliente = "Error al cargar";
                    }
                    return Text("Cliente: $cliente\nMatrícula: ${booking.boatId}");
                  },
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.info_outline, color: Color(0xFF0D233D)),
                onTap: () {
                  if (boat != null) {
                    Navigator.pushNamed(context, '/details', arguments: boat);
                  }
                },
              ),
            );
          })
        ],
      ),
    );
  }

  Widget _buildCategoryFilters(BoatProvider provider) {
    final categories = [
      {"name": "Todos", "icon": Icons.apps},
      {"name": "Lancha", "icon": Icons.directions_boat},
      {"name": "Yate", "icon": Icons.directions_boat_filled},
      {"name": "Velero", "icon": Icons.sailing},
      {"name": "Catamarán", "icon": Icons.sailing},
    ];

    return Center(
      child: SizedBox(
        height: 75,
        child: ListView.builder(
          shrinkWrap: true,
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final cat = categories[index];
            final isSelected = provider.selectedCategory == cat["name"];

            return GestureDetector(
              onTap: () => provider.setCategory(cat["name"] as String),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                width: 70,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF0D233D) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      cat["icon"] as IconData,
                      size: 20,
                      color: isSelected ? Colors.white : Colors.grey,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cat["name"] as String,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? Colors.white : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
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
            child: const Text("Cancelar"),
          ),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              await provider.deleteBoat(id);
              navigator.pop();
            },
            child: const Text("Borrar", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return const Padding(
      padding: EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(Icons.account_circle_outlined, size: 30),
          Text(
            "Inventario Admin",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          Icon(Icons.notifications_none, size: 30),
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
}