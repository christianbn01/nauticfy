import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/notification_provider.dart';

class NotificationIconButton extends StatelessWidget {
  const NotificationIconButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (context, provider, child) {
        return IconButton(
          icon: Badge(
            isLabelVisible: provider.unreadCount > 0,
            label: Text(
              '${provider.unreadCount}',
              style: const TextStyle(color: Colors.white, fontSize: 10),
            ),
            child: const Icon(Icons.notifications_none_outlined),
          ),
          onPressed: () {
            Navigator.pushNamed(context, '/notifications');
          },
        );
      },
    );
  }
}