import 'package:cloud_firestore/cloud_firestore.dart';

class Boat {
  final String id;
  final String name;
  final String category;
  final String requiredLicense;
  final int capacity;
  final double pricePerDay;
  final double depositAmount;
  final GeoPoint location;
  final String portName;
  final List<String> images;
  final bool isAvailable;
  final double ratingAvg;

  Boat({
    required this.id,
    required this.name,
    required this.category,
    required this.requiredLicense,
    required this.capacity,
    required this.pricePerDay,
    required this.depositAmount,
    required this.location,
    required this.portName,
    required this.images,
    required this.isAvailable,
    required this.ratingAvg,
  });

  factory Boat.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Boat(
      id: doc.id,
      name: data['name'] ?? '',
      category: data['category'] ?? '',
      requiredLicense: data['required_license'] ?? '',
      capacity: data['capacity'] ?? 0,
      pricePerDay: (data['price_per_day'] ?? 0).toDouble(),
      depositAmount: (data['deposit_amount'] ?? 0).toDouble(),
      location: data['location'] ?? const GeoPoint(0, 0),
      portName: data['port_name'] ?? '',
      images: List<String>.from(data['images'] ?? []),
      isAvailable: data['is_available'] ?? true,
      ratingAvg: (data['rating_avg'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'category': category,
      'required_license': requiredLicense,
      'capacity': capacity,
      'price_per_day': pricePerDay,
      'deposit_amount': depositAmount,
      'location': location,
      'port_name': portName,
      'images': images,
      'is_available': isAvailable,
      'rating_avg': ratingAvg,
    };
  }

  Boat copyWith({
    String? id,
    String? name,
    String? category,
    String? requiredLicense,
    int? capacity,
    double? pricePerDay,
    double? depositAmount,
    GeoPoint? location,
    String? portName,
    List<String>? images,
    bool? isAvailable,
    double? ratingAvg,
  }) {
    return Boat(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      requiredLicense: requiredLicense ?? this.requiredLicense,
      capacity: capacity ?? this.capacity,
      pricePerDay: pricePerDay ?? this.pricePerDay,
      depositAmount: depositAmount ?? this.depositAmount,
      location: location ?? this.location,
      portName: portName ?? this.portName,
      images: images ?? this.images,
      isAvailable: isAvailable ?? this.isAvailable,
      ratingAvg: ratingAvg ?? this.ratingAvg,
    );
  }
}