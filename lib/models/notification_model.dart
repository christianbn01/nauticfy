import 'package:cloud_firestore/cloud_firestore.dart';

abstract class NotificationModel {
  final String title;
  final String body;
  final String category; // 'booking', 'license', 'system', 'chat'
  final DocumentReference sender;
  final List<DocumentReference> recipients;
  final List<DocumentReference> readBy;
  final DocumentReference? relatedDoc;
  final DateTime? createdAt;

  NotificationModel({
    required this.title,
    required this.body,
    required this.category,
    required this.sender,
    required this.recipients,
    this.readBy = const [],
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
      'relatedDoc': relatedDoc,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    };
  }
}


class BookingNotification extends NotificationModel {
  BookingNotification({
    required String boatName,
    required String customerName,
    required super.sender,
    required List<DocumentReference> adminRefs,
    required DocumentReference boatRef,
  }) : super(
    title: 'Nueva Reserva: $boatName',
    body: '$customerName quiere alquilar este barco.',
    category: 'booking',
    recipients: adminRefs,
    relatedDoc: boatRef,
  );
}


class LicenseNotification extends NotificationModel {
  LicenseNotification({
    required String customerName,
    required super.sender,
    required List<DocumentReference> adminRefs,
  }) : super(
    title: 'Validación de Licencia',
    body: '$customerName ha subido un nuevo documento.',
    category: 'license',
    recipients: adminRefs,
  );
}

class SystemNotification extends NotificationModel {
  SystemNotification({
    required super.title,
    required String message,
    required super.sender,
    required super.recipients,
  }) : super(
    body: message,
    category: 'system',
  );
}