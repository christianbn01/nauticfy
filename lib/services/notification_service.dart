import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:googleapis_auth/auth_io.dart';
import 'package:flutter/material.dart';
import '../models/notification_model.dart';

class NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotif =
  FlutterLocalNotificationsPlugin();

  Future<void> initialize(BuildContext context) async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _localNotif.initialize(initSettings);

    await _createNotificationChannels();

    final settings = await _messaging.getNotificationSettings();
    if (settings.authorizationStatus == AuthorizationStatus.notDetermined) {
      await _showPermissionRationale(context);
    }

    final result = await _messaging.requestPermission(
        alert: true, badge: true, sound: true);
    if (result.authorizationStatus == AuthorizationStatus.authorized) {
      try {
        await _messaging.deleteToken();
        final token = await _messaging.getToken();
        if (token != null) {
          await _syncFcmToken(token);
        }
      } catch (e) {
        debugPrint('Error obteniendo token: $e');
      }
      _messaging.onTokenRefresh.listen(_syncFcmToken);

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (message.notification != null) {
          _showLocalNotification(
            message.notification!.title ?? 'Nueva notificación',
            message.notification!.body ?? '',
          );
        }
      });
    }
  }

  Future<bool> _showPermissionRationale(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.notifications_active, color: Color(0xFF26A69A)),
            SizedBox(width: 8),
            Text('Notificaciones importantes',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'Activa las notificaciones para recibir:\n\n'
              '• Confirmaciones de reserva\n'
              '• Actualizaciones de estado en tiempo real',
          style: TextStyle(height: 1.4),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Ahora no')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF26A69A),
                foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Activar'),
          ),
        ],
      ),
    ) ??
        false;
  }

  Future<void> _syncFcmToken(String token) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      final userDoc = await _db.collection('users').doc(user.uid).get();
      final collectionName = userDoc.exists ? 'users' : 'admins';
      await _db.collection(collectionName).doc(user.uid).update({
        'fcm_token': token,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Token sync skipped: $e');
    }
  }

  Future<void> sendPushV1(String fcmToken, String title, String body,
      {Map<String, dynamic>? data}) async {
    try {
      final String jsonContent = await rootBundle
          .loadString('assets/oceanrent-bb6e8-c5ccd3bb2f2b.json');
      final Map<String, dynamic> credsMap = jsonDecode(jsonContent);
      final String projectId = credsMap['project_id'] as String;
      final credentials = ServiceAccountCredentials.fromJson(credsMap);
      final client = await clientViaServiceAccount(credentials,
          ['https://www.googleapis.com/auth/firebase.messaging']);
      final url = Uri.parse(
          'https://fcm.googleapis.com/v1/projects/$projectId/messages:send');

      final payload = {
        'message': {
          'token': fcmToken,
          'notification': {'title': title, 'body': body},
          if (data != null) 'data': data,
        },
      };
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${client.credentials.accessToken.data}'
        },
        body: jsonEncode(payload),
      );
      client.close();
      if (response.statusCode == 200) debugPrint('Push enviado correctamente');
    } catch (e) {
      debugPrint('Push error: $e');
    }
  }

  Future<void> _createNotificationChannels() async {
    final androidImpl = _localNotif
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      await androidImpl.createNotificationChannel(
        const AndroidNotificationChannel(
          'general',
          'General Notifications',
          description: 'App notifications',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );
    }
  }

  void _showLocalNotification(String title, String body) {
    _localNotif.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      const NotificationDetails(
          android: AndroidNotificationDetails(
              'general', 'General Notifications')),
    );
  }

  Future<List<DocumentReference>> getAdminRefs() async =>
      (await _db.collection('admins').get())
          .docs
          .map((doc) => doc.reference)
          .toList();

  Future<void> sendNotification(NotificationModel notification) async {
    try {
      await _db.collection('notifications').add(notification.toMap());
    } catch (e) {
      debugPrint("DB notification error: $e");
    }
  }

  Future<void> markAsRead(
      String notificationId, DocumentReference userRef) async {
    await _db.collection('notifications').doc(notificationId).update(
        {'readBy': FieldValue.arrayUnion([userRef])});
  }
}