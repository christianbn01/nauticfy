import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  Function(String? bookingId)? onNotificationOpened;

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotif =
  FlutterLocalNotificationsPlugin();

  Future<void> initialize(BuildContext context) async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );
    await _localNotif.initialize(initSettings);

    await _createNotificationChannels();

    final settings = await _messaging.getNotificationSettings();
    if (settings.authorizationStatus == AuthorizationStatus.notDetermined) {
      final accepted = await _showPermissionRationale(context);
      if (!accepted) return;
    }

    final result = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (result.authorizationStatus == AuthorizationStatus.authorized) {
      final token = await _messaging.getToken();
      if (token != null) await _syncFcmToken(token);

      _messaging.onTokenRefresh.listen(_syncFcmToken);

      FirebaseMessaging.onMessage.listen((message) {
        final type = message.data['type'];
        if (type != 'booking_confirmed' && type != 'booking_rejected') return;

        _showLocalNotification(
          message.notification?.title ?? 'Actualización de reserva',
          message.notification?.body ?? '',
          message.data['bookingId'],
        );
      });

      FirebaseMessaging.onMessageOpenedApp.listen(_handleInteraction);

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) _handleInteraction(initialMessage);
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

      await _db.collection('users').doc(user.uid).set({
        'fcm_token': token,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Token sync error: $e');
    }
  }

  Future<void> _createNotificationChannels() async {
    final androidImpl = _localNotif.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      await androidImpl.createNotificationChannel(
        const AndroidNotificationChannel(
          'reservations_channel',
          'Reservas',
          description: 'Notificaciones de estado de reservas',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );
    }
  }

  void _showLocalNotification(String title, String body, String? bookingId) {
    _localNotif.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'reservations_channel',
          'Reservas',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: bookingId,
    );
  }

  void _handleInteraction(RemoteMessage message) {
    final type = message.data['type'];
    final bookingId = message.data['bookingId'];

    if (type == 'booking_confirmed' ||
        type == 'booking_rejected' ||
        type == 'reminder_24h') {
      onNotificationOpened?.call(bookingId);
    }
  }
}