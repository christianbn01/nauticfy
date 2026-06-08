import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

extension NotificationVisuals on String {
  IconData get toNotificationIcon {
    switch (this) {
      case 'booking':
        return Icons.directions_boat_filled;
      case 'status':
        return Icons.check_circle_outline;
      case 'license':
        return Icons.badge;
      case 'system':
        return Icons.settings_suggest;
      default:
        return Icons.notifications;
    }
  }

  Color get toNotificationColor {
    switch (this) {
      case 'booking':
        return const Color(0xFF26A98C);
      case 'status':
        return Colors.blueAccent;
      case 'license':
        return Colors.orangeAccent;
      case 'system':
        return Colors.blueGrey;
      default:
        return Colors.blue;
    }
  }
}

abstract class NotificationModel {
  final String title;
  final String body;
  final String category;
  final DocumentReference sender;
  final List<DocumentReference> recipients;
  final List<DocumentReference> readBy;
  final List<DocumentReference> deletedBy;
  final DocumentReference? relatedDoc;
  final DateTime? createdAt;

  NotificationModel({
    required this.title,
    required this.body,
    required this.category,
    required this.sender,
    required this.recipients,
    this.readBy = const [],
    this.deletedBy = const [],
    this.relatedDoc,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'body': body,
      'category': category,
      'sender_id': sender,
      'recipients_id': recipients,
      'readBy': readBy,
      'deletedBy': deletedBy,
      'relatedDoc': relatedDoc,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    };
  }
}


class BookingRequestNotification extends NotificationModel {
  final DateTime? pickupDate;

  BookingRequestNotification({
    required String boatName,
    required String customerName,
    required super.sender,
    required List<DocumentReference> adminRefs,
    required DocumentReference boatRef,
    this.pickupDate,
  }) : super(
    title: 'Nueva Reserva: $boatName',
    body: '$customerName ha solicitado este barco.',
    category: 'booking',
    recipients: adminRefs,
    relatedDoc: boatRef,
  );

  @override
  Map<String, dynamic> toMap() {
    final map = super.toMap();
    if (pickupDate != null) map['pickupDate'] = pickupDate!.toIso8601String();
    return map;
  }
}

// Notificación: El admin responde al usuario
class BookingStatusNotification extends NotificationModel {
  BookingStatusNotification({
    required String boatName,
    required String status,
    required super.sender,
    required DocumentReference userRef,
    super.relatedDoc,
  }) : super(
    title: 'Estado de tu reserva',
    body: 'Tu solicitud para el barco $boatName ha sido $status.',
    category: 'status',
    recipients: [userRef],
  );
}

// Notificación: El usuario sube una licencia para validar (Va al Admin)
class LicenseNotification extends NotificationModel {
  LicenseNotification({
    required String customerName,
    required super.sender,
    required List<DocumentReference> adminRefs,
  }) : super(
    title: 'Validación de Licencia',
    body: '$customerName ha subido un nuevo documento para revisar.',
    category: 'license',
    recipients: adminRefs,
  );
}