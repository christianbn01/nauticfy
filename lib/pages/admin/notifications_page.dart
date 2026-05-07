import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final ScrollController _scrollController = ScrollController();
  bool _isFabVisible = true;
  final List<Map<String, dynamic>> _notifications = List.generate(
    10,
        (index) => {
      'title': 'Notificación ${index + 1}',
      'subtitle': 'Este es el detalle de la notificación para gestionar la flota.',
      'isRead': false,
    },
  );

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.position.userScrollDirection == ScrollDirection.reverse) {
        if (_isFabVisible) setState(() => _isFabVisible = false);
      } else if (_scrollController.position.userScrollDirection == ScrollDirection.forward) {
        if (!_isFabVisible) setState(() => _isFabVisible = true);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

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
        automaticallyImplyLeading: false,
        title: const Text(
          "Gestión de Notificaciones",
          style: TextStyle(color: Color(0xFF0D233D), fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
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
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: AnimatedSlide(
        duration: const Duration(milliseconds: 300),
        offset: _isFabVisible ? Offset.zero : const Offset(0, 2),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: _isFabVisible ? 1.0 : 0.0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: () => Navigator.pushNamed(context, '/admin_panel'),
                  child: Container(
                    width: 55,
                    height: 55,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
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
                ),
              ],
            ),
          ),
        ),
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
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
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
                const Color(0xFF0D233D).withValues(alpha: 0.1),
                child: Icon(
                  isRead ? Icons.notifications_none : Icons.notifications,
                  color: const Color(0xFF0D233D),
                ),
              ),
              title: Text(
                notif['title'] as String,
                style: TextStyle(
                  fontWeight:
                  isRead ? FontWeight.normal : FontWeight.bold,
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