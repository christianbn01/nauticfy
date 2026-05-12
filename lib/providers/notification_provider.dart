import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/notification_model.dart'; // Asegúrate de que la ruta es correcta
import '../models/user_model.dart';
import '../models/boat_model.dart';

class NotificationProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  StreamSubscription? _subscription;

  int _unreadCount = 0;
  int get unreadCount => _unreadCount;

  void initialize(DocumentReference userRef) {
    _subscription?.cancel();

    _subscription = _db
        .collection('notifications')
        .where('recipients_id', arrayContains: userRef)
        .snapshots()
        .listen((snapshot) {

      _unreadCount = snapshot.docs.where((doc) {
        final data = doc.data();
        final List<dynamic> readBy = data['readBy'] ?? [];

        return !readBy.any((ref) =>
        (ref is DocumentReference) ? ref.path == userRef.path : ref == userRef.path);
      }).length;

      notifyListeners();
    }, onError: (error) {
      debugPrint("Error en el stream de notificaciones: $error");
    });
  }


  Future<void> sendBookingNotification(UserModel user, Boat boat) async {
    try {

      final adminsSnapshot = await _db.collection('admins').get();
      final List<DocumentReference> allAdmins = adminsSnapshot.docs
          .map((doc) => doc.reference)
          .toList();

      if (allAdmins.isEmpty) return;


      final userRef = _db.collection(user.role == 'admin' ? 'admins' : 'users').doc(user.uid);
      final boatRef = _db.collection('boats').doc(boat.id);


      final notification = BookingNotification(
        boatName: boat.name,
        customerName: '${user.firstName} ${user.lastName}',
        sender: userRef,
        adminRefs: allAdmins,
        boatRef: boatRef,
      );


      await _db.collection('notifications').add(notification.toMap());

    } catch (e) {
      debugPrint("Error al enviar BookingNotification: $e");
      rethrow;
    }
  }


  Future<void> sendLicenseNotification(UserModel user) async {
    try {
      final adminsSnapshot = await _db.collection('admins').get();
      final List<DocumentReference> allAdmins = adminsSnapshot.docs
          .map((doc) => doc.reference)
          .toList();

      final userRef = _db.collection('users').doc(user.uid);

      final notification = LicenseNotification(
        customerName: '${user.firstName} ${user.lastName}',
        sender: userRef,
        adminRefs: allAdmins,
      );

      await _db.collection('notifications').add(notification.toMap());
    } catch (e) {
      debugPrint("Error al enviar LicenseNotification: $e");
    }
  }

  Future<void> markAsRead(String notificationId, DocumentReference userRef) async {
    try {
      await _db.collection('notifications').doc(notificationId).update({
        'readBy': FieldValue.arrayUnion([userRef])
      });
    } catch (e) {
      debugPrint("Error al marcar como leída: $e");
    }
  }

  void stopListening() {
    _subscription?.cancel();
    _unreadCount = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}