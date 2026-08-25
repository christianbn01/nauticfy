import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/boat_model.dart';
import '../models/booking_model.dart';
import '../models/notification_model.dart';

class BoatProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Boat> boats = [];
  List<Booking> _bookings = [];
  bool isLoading = false;
  String uploadStatus = "";

  String _searchQuery = "";
  String _selectedCategory = "Todos";
  final List<String> _hiddenBoatIds = [];

  BoatProvider() {
    _loadHiddenBoats();
    fetchBoats();
  }

  String get selectedCategory => _selectedCategory;
  List<Booking> get bookings => _bookings;
  List<String> get hiddenBoatIds => _hiddenBoatIds;

  List<Boat> get filteredBoats {
    List<Boat> result = boats;

    if (_selectedCategory != "Todos") {
      result = result.where((boat) => boat.category == _selectedCategory).toList();
    }

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase().trim();
      result = result.where((boat) {
        final nameMatches = boat.name.toLowerCase().contains(query);
        final categoryMatches = boat.category.toLowerCase().contains(query);
        final idMatches = boat.id.toLowerCase().contains(query);
        final portMatches = boat.portName.toLowerCase().contains(query);
        return nameMatches || categoryMatches || idMatches || portMatches;
      }).toList();
    }

    return result;
  }

  Future<void> _loadHiddenBoats() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? savedHiddenIds = prefs.getStringList('hidden_boats_keys');
    if (savedHiddenIds != null) {
      _hiddenBoatIds.clear();
      _hiddenBoatIds.addAll(savedHiddenIds);
      notifyListeners();
    }
  }

  Future<void> _saveHiddenBoats() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('hidden_boats_keys', _hiddenBoatIds);
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void toggleBoatVisibility(String boatId) {
    if (_hiddenBoatIds.contains(boatId)) {
      _hiddenBoatIds.remove(boatId);
    } else {
      _hiddenBoatIds.add(boatId);
    }
    _saveHiddenBoats();
    notifyListeners();
  }

  void clearSensitiveData() {
    _bookings = [];
    _searchQuery = "";
    _selectedCategory = "Todos";
    notifyListeners();
  }

  Future<void> fetchBoats() async {
    try {
      isLoading = true;
      notifyListeners();

      final boatSnapshot = await _firestore.collection('boats').get();
      boats = boatSnapshot.docs.map((doc) => Boat.fromFirestore(doc)).toList();

      try {
        // Las reglas de Firestore solo permiten listar `bookings` completo a
        // admins (contiene precio y datos del cliente). Los clientes normales
        // leen `availability`, una vista sin datos personales mantenida por
        // la Cloud Function syncBookingAvailability, suficiente para pintar
        // el calendario de disponibilidad.
        if (await _isCurrentUserAdmin()) {
          final bookingSnapshot = await _firestore.collection('bookings').get();
          _bookings = bookingSnapshot.docs.map((doc) {
            return Booking.fromFirestore(doc.data(), doc.id);
          }).toList();
        } else {
          final availabilitySnapshot = await _firestore.collection('availability').get();
          _bookings = availabilitySnapshot.docs.map((doc) {
            return Booking.fromAvailability(doc.data(), doc.id);
          }).toList();
        }
      } catch (e) {
        _bookings = [];
        debugPrint("Reservas no disponibles");
      }
    } catch (e) {
      debugPrint("ERROR AL CARGAR DATOS: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> _isCurrentUserAdmin() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    final doc = await _firestore.collection('admins').doc(uid).get();
    return doc.exists;
  }

  Future<void> setBookingStatus(String bookingId, String newStatus) async {
    try {
      await _firestore.collection('bookings').doc(bookingId).update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final index = _bookings.indexWhere((b) => b.id == bookingId);
      if (index != -1) {
        final oldBooking = _bookings[index];
        final updatedBooking = Booking(
          id: oldBooking.id,
          boatId: oldBooking.boatId,
          userId: oldBooking.userId,
          pickupDate: oldBooking.pickupDate,
          returnDate: oldBooking.returnDate,
          catering: oldBooking.catering,
          captain: oldBooking.captain,
          totalPrice: oldBooking.totalPrice,
          depositAmount: oldBooking.depositAmount,
          rentalCost: oldBooking.rentalCost,
          extrasCost: oldBooking.extrasCost,
          status: newStatus,
        );
        _bookings[index] = updatedBooking;
        notifyListeners();
      }

      await notifyClientOfStatusChange(bookingId, newStatus);
    } catch (e) {
      debugPrint("❌ Error en setBookingStatus: $e");
      rethrow;
    }
  }

  Future<void> approveBooking(String bookingId) async {
    await setBookingStatus(bookingId, 'confirmed');
  }

  Future<void> rejectBooking(String bookingId) async {
    await setBookingStatus(bookingId, 'rejected');
  }

  Future<void> updateBoatStatus(String boatId, bool newStatus) async {
    try {
      final index = boats.indexWhere((b) => b.id == boatId);
      if (index != -1) {
        boats[index] = boats[index].copyWith(isAvailable: newStatus);
        notifyListeners();
      }
      await _firestore.collection('boats').doc(boatId).update({'is_available': newStatus});
    } catch (e) {
      await fetchBoats();
      rethrow;
    }
  }

  // El precio, la disponibilidad y la licencia se validan y recalculan en la
  // Cloud Function callable `createBooking` (server-side), no aquí: el
  // cliente solo envía la intención de reserva, nunca el precio a cobrar.
  Future<void> createBooking({
    required DocumentReference boatId,
    required DocumentReference userId,
    required DateTime pickupDate,
    required DateTime returnDate,
    required bool catering,
    required bool captain,
  }) async {
    try {
      final callable = FirebaseFunctions.instance.httpsCallable('createBooking');
      final result = await callable.call<Map<String, dynamic>>({
        'boatId': boatId.id,
        'pickupDate': pickupDate.toUtc().toIso8601String(),
        'returnDate': returnDate.toUtc().toIso8601String(),
        'catering': catering,
        'captain': captain,
      });

      final bookingId = result.data['bookingId'] as String;
      final newDoc = _firestore.collection('bookings').doc(bookingId);

      await _createNewBookingNotification(newDoc, boatId, userId, pickupDate);
      await fetchBoats();
    } on FirebaseFunctionsException catch (e) {
      throw Exception(e.message ?? 'No se pudo crear la reserva.');
    }
  }

  Future<void> _createNewBookingNotification(
      DocumentReference bookingRef,
      DocumentReference boatRef,
      DocumentReference userRef,
      DateTime pickupDate,
      ) async {
    try {
      final adminRefs = await _getAdminReferences();
      if (adminRefs.isEmpty) return;

      final boatSnap = await boatRef.get();
      final userSnap = await userRef.get();
      final boatName = (boatSnap.data() as Map<String, dynamic>?)?['name']?.toString() ?? 'Barco';
      final userData = userSnap.data() as Map<String, dynamic>?;
      final customerName = '${userData?['firstName'] ?? ''} ${userData?['lastName'] ?? ''}'.trim();

      final notification = BookingRequestNotification(
        boatName: boatName,
        customerName: customerName.isNotEmpty ? customerName : 'Cliente',
        sender: userRef,
        adminRefs: adminRefs,
        boatRef: boatRef,
        pickupDate: pickupDate,
      );

      await _firestore.collection('notifications').add(notification.toMap());
    } catch (e) {
      debugPrint("Error creando notificación de reserva: $e");
    }
  }

  Future<List<DocumentReference>> _getAdminReferences() async {
    try {
      final adminsSnapshot = await _firestore.collection('admins').get();
      return adminsSnapshot.docs.map((d) => d.reference).toList();
    } catch (e) {
      debugPrint("Error obteniendo refs de admins: $e");
      return [];
    }
  }

  Future<void> saveFullBoat({
    required Boat boat,
    required List<String> localImagePaths,
  }) async {
    try {
      isLoading = true;
      notifyListeners();
      await _firestore.collection('boats').doc(boat.id).set(boat.toMap());
      await fetchBoats();
      uploadStatus = "¡Barco guardado con éxito!";
    } catch (e) {
      uploadStatus = "Error en el proceso";
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateBoat(Boat boat) async {
    try {
      isLoading = true;
      notifyListeners();
      await _firestore.collection('boats').doc(boat.id).update(boat.toMap());
      await fetchBoats();
    } catch (e) {
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteBoat(String boatId) async {
    try {
      await _firestore.collection('boats').doc(boatId).delete();
      boats.removeWhere((boat) => boat.id == boatId);
      _hiddenBoatIds.remove(boatId);
      _saveHiddenBoats();
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Boat? getBoatById(String boatId) {
    try {
      return boats.firstWhere((boat) => boat.id == boatId);
    } catch (e) {
      return null;
    }
  }

  void resetData() {
    boats = [];
    _bookings = [];
    _searchQuery = "";
    _selectedCategory = "Todos";
    notifyListeners();
  }

  Future<void> notifyClientOfStatusChange(String bookingId, String newStatus) async {
    try {
      final doc = await _firestore.collection('bookings').doc(bookingId).get();
      if (!doc.exists) return;

      final bookingData = doc.data()!;
      final userRef = bookingData['userId'] as DocumentReference;
      final boatRef = bookingData['boatId'] as DocumentReference;

      final boatSnap = await boatRef.get();
      final boatName = (boatSnap.data() as Map<String, dynamic>?)?['name']?.toString() ?? 'tu embarcación';

      // Notificación in-app
      final adminRef = _firestore.collection('admins').doc('system');
      final bookingRef = _firestore.collection('bookings').doc(bookingId);
      final notification = BookingStatusNotification(
        boatName: boatName,
        status: newStatus == 'confirmed' ? 'aprobada' : 'denegada',
        sender: adminRef,
        userRef: userRef,
        relatedDoc: bookingRef,
      );
      await _firestore.collection('notifications').add(notification.toMap());
      // El push real lo envía la Cloud Function onBookingStatusChange (server-side,
      // con Admin SDK) al detectar el cambio de `status` que ya se escribió arriba.
    } catch (e) {
      debugPrint("Error notifying client: $e");
    }
  }
}