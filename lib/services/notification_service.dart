import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/notification_model.dart';

class NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<List<DocumentReference>> getAdminRefs() async {
    QuerySnapshot query = await _db.collection('admins').get();
    return query.docs.map((doc) => doc.reference).toList();
  }

  Future<void> sendNotification(NotificationModel notification) async {
    try {
      await _db.collection('notifications').add(notification.toMap());
    } catch (e) {
      if (kDebugMode) {
        print("Error al enviar notificación: $e");
      }
    }
  }

  Future<void> markAsRead(String notificationId, DocumentReference userRef) async {
    await _db.collection('notifications').doc(notificationId).update({
      'readBy': FieldValue.arrayUnion([userRef])
    });
  }
}