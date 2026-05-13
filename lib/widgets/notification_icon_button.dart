import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Importante para DocumentReference
import '../providers/notification_provider.dart';
import '../providers/auth_provider.dart';

class NotificationIconButton extends StatelessWidget {
  const NotificationIconButton({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final notificationProv = context.watch<NotificationProvider>();
    final user = authProvider.user;

    if (user == null) {
      return const SizedBox.shrink();
    }
    
    final userPath = 'users/${user.uid}';

    final unreadNotifications = notificationProv.notificationDocs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final List<dynamic> readBy = data['readBy'] ?? [];


      final bool isRead = readBy.any((ref) =>
      (ref is DocumentReference) ? ref.path == userPath : ref == userPath);

      return !isRead;
    }).toList();

    return Badge(
      isLabelVisible: notificationProv.unreadCount > 0,
      label: Text(
        '${notificationProv.unreadCount}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: Colors.redAccent,
      offset: const Offset(4, -4),
      child: MenuAnchor(
        alignmentOffset: const Offset(-240, 0),
        builder: (context, controller, child) {
          return IconButton(
            iconSize: 30,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: Icon(
              notificationProv.unreadCount > 0
                  ? Icons.notifications_active
                  : Icons.notifications_none_outlined,
              color: const Color(0xFF0D233D),
            ),
            onPressed: () {
              if (controller.isOpen) {
                controller.close();
              } else {
                controller.open();
              }
            },
          );
        },
        menuChildren: [
          Container(
            width: 280,
            constraints: const BoxConstraints(maxHeight: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeader(context),
                const Divider(height: 1),
                if (unreadNotifications.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                    child: Text(
                      "No tienes notificaciones nuevas",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  )
                else
                  ...unreadNotifications.take(5).map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return _buildNotificationItem(
                      context,
                      title: data['title'] ?? 'Notificación',
                      subtitle: data['body'] ?? '',
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8, left: 16, right: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            "Notificaciones",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Color(0xFF0D233D),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/notifications'),
            child: const Text(
              "Ver todas",
              style: TextStyle(fontSize: 12, color: Color(0xFF26A69A)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem(BuildContext context,
      {required String title, required String subtitle}) {
    return MenuItemButton(
      onPressed: () => Navigator.pushNamed(context, '/notifications'),
      child: Container(
        width: 250,
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 4),
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: Color(0xFF26A69A),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}