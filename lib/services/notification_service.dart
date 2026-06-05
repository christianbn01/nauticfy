import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:googleapis_auth/auth_io.dart';
import 'package:flutter/material.dart';
import '../models/notification_model.dart';

class NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotif = FlutterLocalNotificationsPlugin();

  Future<void> initialize(BuildContext context) async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Madrid'));

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _localNotif.initialize(initSettings);

    final settings = await _messaging.getNotificationSettings();

    if (settings.authorizationStatus == AuthorizationStatus.notDetermined) {
      await _showPermissionRationale(context);
    }

    final result = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (result.authorizationStatus == AuthorizationStatus.authorized) {
      final token = await _messaging.getToken();
      if (token != null) {
        if (kDebugMode) print('🔑 FCM Token: $token');
        await _syncFcmToken(token);
      }

      _messaging.onTokenRefresh.listen(_syncFcmToken);

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (message.notification != null) {
          _showLocalNotification(
            message.notification!.title ?? 'Nueva notificación',
            message.notification!.body ?? '',
          );
        }

        if (message.data['action'] == 'schedule_reminder') {
          try {
            final pickupDate = DateTime.parse(message.data['pickupDate'] as String);
            final bookingId = message.data['bookingId'] as String;
            schedulePickupReminder(pickupDate, bookingId);
          } catch (e) {
            if (kDebugMode) print('⚠️ Error al programar recordatorio: $e');
          }
        }
      });
    }
  }

  Future<bool> _showPermissionRationale(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.notifications_active, color: Color(0xFF26A69A)),
            SizedBox(width: 8),
            Text('Notificaciones importantes', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'Activa las notificaciones para recibir:\n\n'
              '• Confirmación inmediata de tus reservas\n'
              '• Recordatorio 24h antes de la recogida\n'
              '• Actualizaciones de estado en tiempo real\n\n'
              'Puedes desactivarlas cuando quieras en Ajustes.',
          style: TextStyle(height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Ahora no', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF26A69A),
              foregroundColor: Colors.white,
            ),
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
      if (kDebugMode) print('⚠️ Token sync skipped: $e');
    }
  }

  Future<void> sendPushV1(
      String fcmToken,
      String title,
      String body, {
        Map<String, dynamic>? data,
      }) async {
    try {
      final String jsonContent = await rootBundle.loadString('assets/oceanrent-bb6e8-c5ccd3bb2f2b.json');
      final Map<String, dynamic> credsMap = jsonDecode(jsonContent);

      final String projectId = credsMap['project_id'] as String;
      final credentials = ServiceAccountCredentials.fromJson(credsMap);

      final client = await clientViaServiceAccount(
        credentials,
        ['https://www.googleapis.com/auth/firebase.messaging'],
      );

      final url = Uri.parse('https://fcm.googleapis.com/v1/projects/$projectId/messages:send');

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
          'Authorization': 'Bearer ${client.credentials.accessToken.data}',
        },
        body: jsonEncode(payload),
      );

      client.close();

      if (response.statusCode == 200) {
        if (kDebugMode) print('✅ Push enviado (app cerrada)');
      } else {
        if (kDebugMode) print('⚠️ Error FCM V1: ${response.body}');
      }
    } catch (e) {
      if (kDebugMode) print('❌ Error en sendPushV1: $e');
    }
  }

  Future<void> schedulePickupReminder(DateTime pickupDate, String bookingId) async {
    if (kDebugMode) print('🔔 [DEBUG] schedulePickupReminder llamado');
    if (kDebugMode) print('   - pickupDate: $pickupDate');
    if (kDebugMode) print('   - bookingId: $bookingId');

    final reminderTime = pickupDate.subtract(const Duration(hours: 24));
    if (kDebugMode) print('   - reminderTime calculado: $reminderTime');

    if (reminderTime.isBefore(DateTime.now())) {
      if (kDebugMode) print('   ⚠️ reminderTime ya pasó, no se programa');
      return;
    }

    try {
      final tzTime = tz.TZDateTime.from(reminderTime, tz.local);
      if (kDebugMode) print('   - tzTime: $tzTime');
      if (kDebugMode) print('   - Llamando a zonedSchedule...');

      // Configuración mejorada del canal de notificaciones
      const androidDetails = AndroidNotificationDetails(
        'booking_reminders',
        'Recordatorios de Reserva',
        channelDescription: 'Avisos 24h antes de la recogida',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        channelShowBadge: true,
      );

      const details = NotificationDetails(android: androidDetails);

      await _localNotif.zonedSchedule(
        bookingId.hashCode,
        'Recordatorio de Reserva',
        'Tu recogida es mañana a las ${_formatTime(pickupDate)}. ¡Nos vemos en el puerto!',
        tzTime,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );

      if (kDebugMode) print('   ✅ Recordatorio programado correctamente');
    } catch (e, stack) {
      if (kDebugMode) print('   ❌ Error al programar: $e');
      if (kDebugMode) print('   Stack: $stack');
    }
  }
  // ✅ MÉTODO TEMPORAL PARA PRUEBAS
  Future<void> testScheduledNotification() async {
    final scheduledTime = DateTime.now().add(const Duration(minutes: 1));
    final tzTime = tz.TZDateTime.from(scheduledTime, tz.local);

    if (kDebugMode) print('🧪 Programando notificación para: $scheduledTime');

    const androidDetails = AndroidNotificationDetails(
      'booking_reminders',
      'Recordatorios de Reserva',
      channelDescription: 'Avisos 24h antes de la recogida',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      channelShowBadge: true,
    );

    const details = NotificationDetails(android: androidDetails);

    await _localNotif.zonedSchedule(
      888, // ID fijo para pruebas
      'Recordatorio de Reserva',
      'PRUEBA: Tu recogida es mañana a las 10:00. ¡Nos vemos en el puerto!',
      tzTime,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );

    if (kDebugMode) print('✅ Notificación programada para dentro de 1 minuto');
  }

  void _showLocalNotification(String title, String body) {
    _localNotif.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails('general', 'Notificaciones Generales'),
      ),
    );
  }

  String _formatTime(DateTime date) => '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  Future<List<DocumentReference>> getAdminRefs() async {
    QuerySnapshot query = await _db.collection('admins').get();
    return query.docs.map((doc) => doc.reference).toList();
  }

  Future<void> sendNotification(NotificationModel notification) async {
    try {
      await _db.collection('notifications').add(notification.toMap());
    } catch (e) {
      if (kDebugMode) print("Error al enviar notificación a BD: $e");
    }
  }

  Future<void> markAsRead(String notificationId, DocumentReference userRef) async {
    await _db.collection('notifications').doc(notificationId).update({
      'readBy': FieldValue.arrayUnion([userRef])
    });
  }
}