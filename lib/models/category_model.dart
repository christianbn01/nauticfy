import 'package:cloud_firestore/cloud_firestore.dart';

class BoatCategory {
  final String id;
  final String name;

  BoatCategory({required this.id, required this.name});

  factory BoatCategory.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map;
    return BoatCategory(
      id: doc.id,
      name: data['name'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
    };
  }
}