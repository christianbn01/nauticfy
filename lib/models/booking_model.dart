import 'package:cloud_firestore/cloud_firestore.dart';

class Booking {
  final String id;
  final DocumentReference boatId; // Cambiado a Reference
  final DocumentReference userId; // Cambiado a Reference
  final DateTime pickupDate;
  final DateTime returnDate;
  final bool catering;
  final bool captain;
  final double totalPrice;
  final double depositAmount;
  final String status;
  final Map<String, dynamic>? review;
  final double rentalCost;
  final double extrasCost;

  Booking({
    required this.id,
    required this.boatId, // Cambiado
    required this.userId, // Cambiado
    required this.pickupDate,
    required this.returnDate,
    this.catering = false,
    this.captain = false,
    required this.totalPrice,
    required this.depositAmount,
    this.status = 'pending',
    this.review,
    this.rentalCost = 0.0,
    this.extrasCost = 0.0,
  });

  factory Booking.fromFirestore(Map<String, dynamic> data, String id) {
    return Booking(
      id: id,
      boatId: data['boatId'], // Ya es DocumentReference
      userId: data['userId'], // Ya es DocumentReference
      pickupDate: (data['pickupDate'] as Timestamp).toDate(),
      returnDate: (data['returnDate'] as Timestamp).toDate(),
      catering: data['catering'] == true,
      captain: data['captain'] == true,
      totalPrice: (data['totalPrice'] as num?)?.toDouble() ?? 0.0,
      depositAmount: (data['deposit_amount'] as num?)?.toDouble() ?? 0.0,
      status: data['status'] ?? 'pending',
      review: data['review'] as Map<String, dynamic>?,
      rentalCost: (data['rentalCost'] as num?)?.toDouble() ?? 0.0,
      extrasCost: (data['extrasCost'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'boatId': boatId, // Guarda la referencia
    'userId': userId, // Guarda la referencia
    'pickupDate': Timestamp.fromDate(pickupDate.toUtc()),
    'returnDate': Timestamp.fromDate(returnDate.toUtc()),
    'catering': catering,
    'captain': captain,
    'totalPrice': totalPrice,
    'deposit_amount': depositAmount,
    'status': status,
    if (review != null) 'review': review,
    'rentalCost': rentalCost,
    'extrasCost': extrasCost,
  };
}