import 'package:cloud_firestore/cloud_firestore.dart';

class Booking {
  final String id;
  final String boatId;
  final String userId;
  final DateTime date;
  final String status;

  Booking({
    required this.id,
    required this.boatId,
    required this.userId,
    required this.date,
    required this.status,
  });

  factory Booking.fromFirestore(Map<String, dynamic> data, String id) {
    String extractedBoatId = "";
    String extractedUserId = "";

    if (data['boatId'] is DocumentReference) {
      extractedBoatId = (data['boatId'] as DocumentReference).id;
    } else {
      extractedBoatId = data['boatId'] ?? "";
    }


    if (data['userId'] is DocumentReference) {
      extractedUserId = (data['userId'] as DocumentReference).id;
    } else {
      String rawUserId = data['userId'] ?? "";
      extractedUserId = rawUserId.contains('/') ? rawUserId.split('/').last : rawUserId;
    }

    return Booking(
      id: id,
      boatId: extractedBoatId,
      userId: extractedUserId,
      date: (data['date'] as Timestamp).toDate(),
      status: data['status'] ?? 'confirmed',
    );
  }
}