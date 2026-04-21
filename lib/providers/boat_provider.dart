import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/boat_model.dart';

class BoatProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Boat> boats = [];
  bool isLoading = false;
  String uploadStatus = "";

  BoatProvider() {
    fetchBoats();
  }

  Future<void> fetchBoats() async {
    try {
      isLoading = true;
      notifyListeners();
      final snapshot = await _firestore.collection('boats').get();
      boats = snapshot.docs.map((doc) => Boat.fromFirestore(doc)).toList();
    } catch (e) {
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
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
}