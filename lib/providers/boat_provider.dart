import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/boat_model.dart';
import '../models/booking_model.dart';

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
        final bookingSnapshot = await _firestore.collection('bookings').get();
        _bookings = bookingSnapshot.docs.map((doc) {
          return Booking.fromFirestore(doc.data(), doc.id);
        }).toList();
      } catch (e) {
        _bookings = [];
        debugPrint("Reservas no disponibles (usuario no autenticado)");
      }

    } catch (e) {
      debugPrint("ERROR AL CARGAR RESERVAS: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  List<DateTime> getOccupiedDatesForBoat(String boatId) {
    return _bookings
        .where((b) => b.boatId.contains(boatId) && b.status == 'confirmed')
        .map((b) => DateTime(b.date.year, b.date.month, b.date.day))
        .toList();
  }

  Future<void> updateBoatStatus(String boatId, bool newStatus) async {
    try {
      final index = boats.indexWhere((b) => b.id == boatId);

      if (index != -1) {
        boats[index] = boats[index].copyWith(isAvailable: newStatus);
        notifyListeners();
      }

      await _firestore.collection('boats').doc(boatId).update({
        'is_available': newStatus,
      });
    } catch (e) {
      await fetchBoats();
      rethrow;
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
}