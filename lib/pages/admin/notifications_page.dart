import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../models/notification_model.dart';
import 'package:intl/intl.dart';

import 'admin_bookings_page.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final notificationProv = context.watch<NotificationProvider>();
    final authProv = context.read<AuthProvider>();

    final bool isAdmin = authProv.user?.role == 'admin';
    final userRef = FirebaseFirestore.instance
        .collection(isAdmin ? 'admins' : 'users')
        .doc(authProv.user?.uid);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Notificaciones',
          style: TextStyle(color: Color(0xFF0D233D), fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        automaticallyImplyLeading: false,
        leading: !isAdmin
            ? IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        )
            : null,
      ),
      body: notificationProv.notificationDocs.isEmpty
          ? const Center(
        child: Text(
          'No tienes notificaciones',
          style: TextStyle(color: Colors.grey, fontSize: 16),
        ),
      )
          : ListView.separated(
        padding: const EdgeInsets.only(bottom: 100),
        itemCount: notificationProv.notificationDocs.length,
        separatorBuilder: (context, index) => const Divider(height: 1, indent: 70),
        itemBuilder: (context, index) {
          final doc = notificationProv.notificationDocs[index];
          final data = doc.data() as Map<String, dynamic>;

          final String category = data['category'] ?? data['type'] ?? 'default';

          final List<dynamic> readBy = data['readBy'] ?? [];
          final bool isRead = readBy.any((ref) => (ref is DocumentReference)
              ? ref.path == userRef.path
              : ref.toString() == userRef.path);

          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: _buildNotificationIcon(category, isRead),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    data['title'] ?? 'Notificación',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: isRead ? FontWeight.w500 : FontWeight.w900,
                      color: isRead ? Colors.black54 : Colors.black,
                    ),
                  ),
                ),
                Text(
                  _formatTimestamp(data['createdAt']),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Text(
                data['body'] ?? '',
                style: TextStyle(
                  fontSize: 14,
                  color: isRead ? Colors.grey : Colors.black87,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 22),
              onPressed: () => notificationProv.deleteNotification(doc.id, userRef),
            ),
            tileColor: isRead ? Colors.transparent : const Color(0xFF26A69A).withValues(alpha:0.05),
            onTap: () => _handleNotificationTap(context, doc.id, data, userRef, isAdmin),
          );
        },
      ),
      floatingActionButton: isAdmin
          ? GestureDetector(
        onTap: () => Navigator.of(context).pushNamedAndRemoveUntil('/admin_panel', (route) => false),
        child: Container(
          width: 65,
          height: 65,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha:0.15),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.home_filled,
            color: Color(0xFF0D233D),
            size: 30,
          ),
        ),
      )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildNotificationIcon(String category, bool isRead) {
    final Color color = isRead ? Colors.grey : category.toNotificationColor;

    return CircleAvatar(
      radius: 22,
      backgroundColor: color.withValues(alpha: 0.1),
      child: Icon(
          category.toNotificationIcon,
          color: color,
          size: 22
      ),
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return '';
    final DateTime date = (timestamp as Timestamp).toDate();
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 60) return '${difference.inMinutes}m';
    if (difference.inHours < 24) return '${difference.inHours}h';
    return DateFormat('dd/MM').format(date);
  }

  void _handleNotificationTap(BuildContext context, String docId, Map<String, dynamic> data, DocumentReference userRef, bool isAdmin) {
    context.read<NotificationProvider>().markAsRead(docId, userRef);

    if (isAdmin) {
      final String category = data['category'] ?? data['type'] ?? '';

      DateTime? targetDate;
      if (data['pickupDate'] != null) {
        if (data['pickupDate'] is Timestamp) {
          targetDate = (data['pickupDate'] as Timestamp).toDate();
        } else if (data['pickupDate'] is String) {
          try {
            targetDate = DateTime.parse(data['pickupDate'] as String);
          } catch (_) {}
        }
      }

      if (category == 'booking' || category == 'status') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AdminBookingsPage(selectedDate: targetDate),
          ),
        );
      } else if (category == 'license' || category == 'license_notification') {
        Navigator.pushNamed(context, '/admin_licenses');
      } else if (category == 'inventory' || category == 'inventory_notification') {
        Navigator.pushNamed(context, '/admin_inventory');
      } else if (category == 'profile' || category == 'profile_notification') {
        Navigator.pushNamed(context, '/admin_users');
      }
    } else {
      final String category = data['category'] ?? data['type'] ?? '';
      if (category == 'status' || category == 'booking') {
        Navigator.pushNamed(context, '/client_reservations');// No existe todavía
      }
    }
  }
}