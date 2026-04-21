import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category_model.dart';

class CategoryProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<BoatCategory> categories = [];

  CategoryProvider() {
    fetchCategories();
  }

  Future<void> fetchCategories() async {
    _firestore.collection('categories').snapshots().listen((snapshot) {
      categories = snapshot.docs.map((doc) => BoatCategory.fromFirestore(doc)).toList();
      notifyListeners();
    });
  }

  Future<void> addCategory(String name) async {
    try {
      String id = name.toLowerCase().trim().replaceAll(' ', '_');
      await _firestore.collection('categories').doc(id).set({
        'name': name,
      });
    } catch (e) {
      rethrow;
    }
  }
}