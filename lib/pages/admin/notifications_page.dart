import 'package:flutter/material.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final List<Map<String, dynamic>> _notifications = List.generate(
    10,
        (index) => {
      'title': 'Notificación ${index + 1}',
      'subtitle': 'Este es el detalle de la notificación para gestionar la flota.',
      'isRead': false,
    },
  );

  void _deleteNotification(int index) {
    setState(() {
      _notifications.removeAt(index);
    });
  }

  void _markAsRead(int index) {
    setState(() {
      _notifications[index]['isRead'] = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text(
          "Gestión de Notificaciones",
          style: TextStyle(color: Color(0xFF0D233D), fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0D233D)),
        actions: [
          if (_notifications.isNotEmpty)
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _notifications.clear();
                });
              },
              icon: const Icon(Icons.delete_sweep, color: Colors.redAccent),
              label: const Text("Eliminar todas",
                  style: TextStyle(color: Colors.redAccent)),
            ),
        ],
      ),
      body: _notifications.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_off_outlined,
                size: 64, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              "No hay notificaciones",
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final notif = _notifications[index];
          final bool isRead = notif['isRead'] as bool;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            color: isRead ? Colors.white : const Color(0xFFE8F0FE),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor:
                const Color(0xFF0D233D).withOpacity(0.1),
                child: Icon(
                  isRead
                      ? Icons.notifications_none
                      : Icons.notifications,
                  color: const Color(0xFF0D233D),
                ),
              ),
              title: Text(
                notif['title'] as String,
                style: TextStyle(
                  fontWeight: isRead
                      ? FontWeight.normal
                      : FontWeight.bold,
                ),
              ),
              subtitle: Text(notif['subtitle'] as String),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline,
                    color: Colors.redAccent),
                onPressed: () => _deleteNotification(index),
              ),
              onTap: () => _markAsRead(index),
            ),
          );
        },
      ),
    );
  }
}