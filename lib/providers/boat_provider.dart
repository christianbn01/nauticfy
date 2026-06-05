import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/boat_model.dart';
import '../models/booking_model.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';

class BoatProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const int horasLimpieza = 24;

  List<Boat> boats = [];
  List<Booking> _bookings = [];
  bool isLoading = false;
  String uploadStatus = "";

  String _searchQuery = "";
  String _selectedCategory = "Todos";

  StreamSubscription<QuerySnapshot>? _bookingsSubscription;

  BoatProvider() {
    _initStreams();
  }

  void _initStreams() {
    isLoading = true;
    notifyListeners();

    _firestore.collection('boats').get().then((snapshot) {
      boats = snapshot.docs.map((doc) => Boat.fromFirestore(doc)).toList();
      isLoading = false;
      notifyListeners();
    });

    _listenBookings();
  }

  void _listenBookings() {
    _bookingsSubscription?.cancel();
    _bookings = [];
    notifyListeners();

    _bookingsSubscription = _firestore.collection('bookings')
        .snapshots()
        .listen((snapshot) {
      _bookings = snapshot.docs.map((doc) => Booking.fromFirestore(doc.data(), doc.id)).toList();
      notifyListeners();
    }, onError: (e) {
      debugPrint(" Error stream bookings: $e");
    });
  }

  void refreshBookings() {
    _bookings = [];
    _listenBookings();
    notifyListeners();
  }

  @override
  void dispose() {
    _bookingsSubscription?.cancel();
    super.dispose();
  }

  String get selectedCategory => _selectedCategory;
  List<Booking> get bookings => _bookings;

  List<Boat> get filteredBoats {
    List<Boat> result = boats;
    if (_selectedCategory != "Todos") {
      result = result.where((boat) => boat.category == _selectedCategory).toList();
    }
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase().trim();
      result = result.where((boat) {
        return boat.name.toLowerCase().contains(query) ||
            boat.category.toLowerCase().contains(query) ||
            boat.id.toLowerCase().contains(query) ||
            boat.portName.toLowerCase().contains(query);
      }).toList();
    }
    return result;
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  Future<void> fetchBoats() async {
    final boatSnapshot = await _firestore.collection('boats').get();
    boats = boatSnapshot.docs.map((doc) => Boat.fromFirestore(doc)).toList();
    notifyListeners();
  }

  List<Map<String, DateTime>> getBlockedRangesForBoat(DocumentReference boatRef) {
    final boatId = boatRef.id;
    return _bookings
        .where((b) => b.boatId.id == boatId && (b.status == 'confirmed' || b.status == 'pending'))
        .map((b) {
      final isConfirmed = b.status == 'confirmed';
      final cleaningEnd = b.returnDate.add(isConfirmed ? const Duration(hours: 24) : Duration.zero);

      return {
        'start': b.pickupDate,
        'end': cleaningEnd,
      };
    })
        .toList();
  }

  bool isBoatAvailable(DocumentReference boatRef, DateTime start, DateTime end) {
    for (var range in getBlockedRangesForBoat(boatRef)) {
      if (start.isBefore(range['end']!) && end.isAfter(range['start']!)) return false;
    }
    return true;
  }

  Future<void> createBooking({
    required DocumentReference boatId,
    required DocumentReference userId,
    required DateTime pickupDate,
    required DateTime returnDate,
    required bool catering,
    required bool captain,
    required double totalPrice,
    required double depositAmount,
    required double rentalCost,
    required double extrasCost,
  }) async {

    final bookingsSnapshot = await _firestore.collection('bookings')
        .where('boatId', isEqualTo: boatId)
        .where('status', whereIn: ['confirmed', 'pending'])
        .get();

    for (var doc in bookingsSnapshot.docs) {
      final data = doc.data();
      final Timestamp startTs = data['pickupDate'];
      final Timestamp endTs = data['returnDate'];

      final existingStart = startTs.toDate();
      final existingEnd = endTs.toDate().add(const Duration(hours: horasLimpieza));

      if (pickupDate.isBefore(existingEnd) && returnDate.isAfter(existingStart)) {
        throw Exception("Horario no disponible. Intente reservar otra hora.");
      }
    }

    try {
      await _firestore.runTransaction((transaction) async {
        final newBookingRef = _firestore.collection('bookings').doc();

        final newBooking = Booking(
          id: newBookingRef.id,
          boatId: boatId,
          userId: userId,
          pickupDate: pickupDate,
          returnDate: returnDate,
          catering: catering,
          captain: captain,
          totalPrice: totalPrice,
          depositAmount: depositAmount,
          status: 'pending',
          rentalCost: rentalCost,
          extrasCost: extrasCost,
        );

        transaction.set(newBookingRef, newBooking.toFirestore());
      });

      await fetchBoats();

    } catch (e) {
      String msg = e.toString();
      if (msg.contains('CONFLICTO')) {
        throw Exception("Horario no disponible.");
      }
      throw Exception("Error al reservar: $msg");
    }
  }

  Future<void> approveBooking(String id) async {
    await _firestore.collection('bookings').doc(id).update({'status': 'confirmed'});
  }

  Future<void> rejectBooking(String id) async {
    await _firestore.collection('bookings').doc(id).update({'status': 'rejected'});
  }

  Future<void> notifyClientOfStatusChange(String bookingId, String newStatus) async {
    print('🔔 [DEBUG] notifyClientOfStatusChange llamado para booking: $bookingId, status: $newStatus');
    try {
      final doc = await _firestore.collection('bookings').doc(bookingId).get();
      if (!doc.exists) {
        print('❌ [DEBUG] Booking no encontrado');
        return;
      }

      final Map<String, dynamic> bookingData = doc.data()!;
      final userRef = bookingData['userId'] as DocumentReference;
      final boatRef = bookingData['boatId'] as DocumentReference;

      final boatSnap = await boatRef.get();
      final Map<String, dynamic>? boatMap = boatSnap.data() as Map<String, dynamic>?;
      final String boatName = boatMap?['name']?.toString() ?? 'tu embarcación';

      final adminRef = _firestore.collection('admins').doc('system');
      final bookingRef = _firestore.collection('bookings').doc(bookingId);

      final notification = BookingStatusNotification(
        boatName: boatName,
        status: newStatus == 'confirmed' ? 'aprobada' : 'denegada',
        sender: adminRef,
        userRef: userRef,
        relatedDoc: bookingRef,
      );

      print('🔔 [DEBUG] Creando documento en notifications con recipients_id: [${userRef.path}]');
      final docRef = await _firestore.collection('notifications').add(notification.toMap());
      print('✅ [DEBUG] Documento creado: notifications/${docRef.id}');
      print('📄 [DEBUG] relatedDoc: ${bookingRef.path}');

      final userSnap = await userRef.get();
      final Map<String, dynamic>? userMap = userSnap.data() as Map<String, dynamic>?;
      final String? token = userMap?['fcm_token']?.toString();

      if (token != null && token.isNotEmpty) {
        final Map<String, dynamic> pushData = {
          'type': 'booking_status',
          'bookingId': bookingId,
          'status': newStatus,
        };


        if (newStatus == 'confirmed') {
          final pickupDate = bookingData['pickupDate'];

          String pickupDateIso;
          if (pickupDate is Timestamp) {
            pickupDateIso = pickupDate.toDate().toIso8601String();
          } else if (pickupDate is DateTime) {
            pickupDateIso = pickupDate.toIso8601String();
          } else {
            pickupDateIso = pickupDate.toString();
          }
          pushData['action'] = 'schedule_reminder';
          pushData['pickupDate'] = pickupDateIso;
          pushData['bookingId'] = bookingId;
        }

        await NotificationService().sendPushV1(
          token,
          'Reserva ${newStatus == 'confirmed' ? 'Confirmada' : 'Actualizada'}',
          'Tu reserva de $boatName ha sido ${newStatus == 'confirmed' ? 'aprobada' : 'denegada'}.',
          data: pushData,
        );
        if (kDebugMode) print('✅ [DEBUG] Push enviado con datos: $pushData');
      }
    } catch (e, stack) {
      print('❌ [DEBUG] Error en notifyClientOfStatusChange: $e');
      print(stack);
    }
  }

  Future<void> updateBoatStatus(String boatId, bool newStatus) async {
    final index = boats.indexWhere((b) => b.id == boatId);
    if (index != -1) {
      boats[index] = boats[index].copyWith(isAvailable: newStatus);
      notifyListeners();
    }
    await _firestore.collection('boats').doc(boatId).update({'is_available': newStatus});
  }

  Future<void> saveFullBoat({required Boat boat, required List<String> localImagePaths}) async {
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
      boats.removeWhere((b) => b.id == boatId);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Boat? getBoatById(String boatId) {
    try {
      return boats.firstWhere((b) => b.id == boatId);
    } catch (e) {
      return null;
    }
  }

  void clearSensitiveData() {
    _searchQuery = "";
    _selectedCategory = "Todos";
    notifyListeners();
  }

  void resetData() {
    boats = [];
    _bookings = [];
    _searchQuery = "";
    _selectedCategory = "Todos";
    notifyListeners();
  }
}