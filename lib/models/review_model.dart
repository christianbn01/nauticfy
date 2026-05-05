import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewModel {
  final DateTime date;
  final int rating;
  final String userId;

  ReviewModel({
    required this.date,
    required this.rating,
    required this.userId,
  });

  factory ReviewModel.fromMap(Map<String, dynamic> map) {
    return ReviewModel(
      date: (map['date'] as Timestamp).toDate(),
      rating: map['rating'] ?? 0,
      userId: map['userId'] is DocumentReference
          ? (map['userId'] as DocumentReference).id
          : map['userId'].toString().split('/').last,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'date': Timestamp.fromDate(date),
      'rating': rating,
      'userId': FirebaseFirestore.instance.doc('/users/$userId'),
    };
  }
}