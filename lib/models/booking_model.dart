import 'package:cloud_firestore/cloud_firestore.dart';

class Booking {
  final String id;
  final DocumentReference boatId;
  final DocumentReference userId;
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
    required this.boatId,
    required this.userId,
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
    final pickupDate = (data['pickupDate'] as Timestamp?)?.toDate() ?? DateTime.now();
    final returnDate = (data['returnDate'] as Timestamp?)?.toDate() ?? DateTime.now();

    return Booking(
      id: id,
      boatId: data['boatId'],
      userId: data['userId'],
      pickupDate: pickupDate,
      returnDate: returnDate,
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

  // Construye un Booking a partir de la vista pública `availability` (solo
  // boatId/fechas/estado, sin datos personales ni precio). userId se rellena
  // con el propio boatId como placeholder inerte: el código que consume esta
  // vista (comprobación de disponibilidad para clientes) nunca lee userId.
  factory Booking.fromAvailability(Map<String, dynamic> data, String id) {
    final pickupDate = (data['pickupDate'] as Timestamp?)?.toDate() ?? DateTime.now();
    final returnDate = (data['returnDate'] as Timestamp?)?.toDate() ?? DateTime.now();
    final boatRef = data['boatId'] as DocumentReference;

    return Booking(
      id: id,
      boatId: boatRef,
      userId: boatRef,
      pickupDate: pickupDate,
      returnDate: returnDate,
      totalPrice: 0.0,
      depositAmount: 0.0,
      status: data['status'] ?? 'pending',
    );
  }

  Map<String, dynamic> toFirestore() => {
    'boatId': boatId,
    'userId': userId,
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