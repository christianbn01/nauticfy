import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/review_model.dart';

class ReviewProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  List<ReviewModel> _reviews = [];
  bool _isLoading = false;

  List<ReviewModel> get reviews => _reviews;
  bool get isLoading => _isLoading;

  Future<void> fetchReviews(String boatId) async {
    _isLoading = true;
    _reviews = [];
    notifyListeners();

    try {
      final doc = await _db.collection('reviews').doc(boatId).get();

      if (doc.exists && doc.data() != null) {
        final List<dynamic> arrayDeMaps = doc.data()!['reviewsId'] ?? [];

        _reviews = arrayDeMaps.map((item) => ReviewModel.fromMap(item)).toList();

        _reviews.sort((a, b) => b.date.compareTo(a.date));
      }
    } catch (e) {
      debugPrint("Error al cargar reseñas: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addReview(String boatId, ReviewModel newReview) async {
    try {
      final docRef = _db.collection('reviews').doc(boatId);

      await docRef.set({
        'reviewsId': FieldValue.arrayUnion([newReview.toMap()])
      }, SetOptions(merge: true));


      _reviews.insert(0, newReview);
      notifyListeners();
    } catch (e) {
      debugPrint("Error al añadir reseña al array: $e");
      rethrow;
    }
  }
}