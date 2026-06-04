import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/notification_model.dart';

class NotificationProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  StreamSubscription? _subscription;

  List<QueryDocumentSnapshot> _notificationDocs = [];
  List<QueryDocumentSnapshot> get notificationDocs => _notificationDocs;

  int _unreadCount = 0;
  int get unreadCount => _unreadCount;

  void initialize(DocumentReference userRef) {
    _subscription?.cancel();

    _subscription = _db
        .collection('notifications')
        .where('recipients_id', arrayContains: userRef)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      final List<QueryDocumentSnapshot> docs = snapshot.docs.where((doc) {
        final data = doc.data();
        final List<dynamic> deletedBy = data['deletedBy'] ?? [];
        return !deletedBy.any((ref) =>
        (ref is DocumentReference) ? ref.path == userRef.path : ref.toString() == userRef.path);
      }).toList();

      docs.sort((a, b) {
        final dataA = a.data() as Map<String, dynamic>;
        final dataB = b.data() as Map<String, dynamic>;
        final dateA = dataA['createdAt'] as Timestamp? ?? Timestamp.now();
        final dateB = dataB['createdAt'] as Timestamp? ?? Timestamp.now();
        return dateB.compareTo(dateA);
      });

      _notificationDocs = docs;

      _unreadCount = docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final List<dynamic> readBy = data['readBy'] ?? [];
        return !readBy.any((ref) =>
        (ref is DocumentReference) ? ref.path == userRef.path : ref.toString() == userRef.path);
      }).length;

      notifyListeners();
    }, onError: (error) {
      if (kDebugMode) print('Error escuchando notificaciones: $error');
    });
  }

  Future<void> sendBookingNotification(UserModel user, dynamic boat) async {
    try {
      final adminRefs = await _getAdminReferences();
      final userRef = _db.collection('users').doc(user.uid);
      final boatRef = _db.collection('boats').doc(boat.id);

      final notification = BookingRequestNotification(
        boatName: boat.name,
        customerName: user.firstName,
        sender: userRef,
        adminRefs: adminRefs,
        boatRef: boatRef,
      );

      await _db.collection('notifications').add(notification.toMap());
    } catch (e) {
      debugPrint("Error reserva legacy: $e");
    }
  }

  Future<void> sendNewBookingNotificationToAdmins({
    required String userId,
    required String userName,
    required String boatId,
    required String boatName,
    required DateTime pickupDate,
    required DateTime returnDate,
  }) async {
    try {
      final adminRefs = await _getAdminReferences();

      if (adminRefs.isEmpty) {
        debugPrint("No hay administradores registrados en la colección 'admins'.");
        return;
      }

      final userRef = _db.collection('users').doc(userId);
      final boatRef = _db.collection('boats').doc(boatId);

      final notification = BookingRequestNotification(
        boatName: boatName,
        customerName: userName,
        sender: userRef,
        adminRefs: adminRefs,
        boatRef: boatRef,
      );

      await _db.collection('notifications').add(notification.toMap());

      debugPrint("Notificación de reserva enviada a ${adminRefs.length} admin(s).");
    } catch (e) {
      debugPrint("Error al enviar notificación de reserva nueva: $e");
    }
  }

  Future<void> sendLicenseNotification(UserModel user) async {
    try {
      final adminRefs = await _getAdminReferences();
      final userRef = _db.collection('users').doc(user.uid);

      final notification = LicenseNotification(
        customerName: '${user.firstName} ${user.lastName}',
        sender: userRef,
        adminRefs: adminRefs,
      );

      await _db.collection('notifications').add(notification.toMap());
    } catch (e) {
      debugPrint("Error licencia: $e");
    }
  }

  Future<List<DocumentReference>> _getAdminReferences() async {
    try {
      final adminsSnapshot = await _db.collection('admins').get();
      return adminsSnapshot.docs.map((d) => d.reference).toList();
    } catch (e) {
      debugPrint("Error obteniendo refs de admins: $e");
      return [];
    }
  }

  Future<void> markAsRead(String notificationId, DocumentReference userRef) async {
    try {
      await _db.collection('notifications').doc(notificationId).update({
        'readBy': FieldValue.arrayUnion([userRef])
      });
    } catch (e) {
      debugPrint("Error markAsRead: $e");
    }
  }

  Future<void> deleteNotification(String notificationId, DocumentReference userRef) async {
    try {
      await _db.collection('notifications').doc(notificationId).update({
        'deletedBy': FieldValue.arrayUnion([userRef])
      });
    } catch (e) {
      debugPrint("Error delete: $e");
    }
  }

  void stopListening() {
    _subscription?.cancel();
    _notificationDocs = [];
    _unreadCount = 0;
    notifyListeners();
  }
}