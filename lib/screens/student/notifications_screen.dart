import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/theme.dart';
import '../../utils/helpers.dart';
import '../../services/notification_service.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';
import 'package:timeago/timeago.dart' as timeago;

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final userId = auth.user?.uid ?? '';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Notifications 🔔'),
        actions: [
          if (userId.isNotEmpty)
            TextButton(
              onPressed: () => NotificationService().markAllAsRead(userId),
              child: const Text('Mark all read',
                style: TextStyle(color: AppColors.primary, fontSize: 12)))
        ],
      ),
      body: userId.isEmpty
          ? const Center(child: Text('Please log in to see notifications'))
          : StreamBuilder<List<NotificationModel>>(
              stream: NotificationService().getNotifications(userId),
              builder: (ctx, snap) {
                if (snap.hasError) {
                  return Center(child: Text('Network issue. Retrying...', 
                    style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)));
                }

                if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                final notifs = snap.data ?? [];
                
                if (notifs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('🌫️', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 16),
                        Text('No notifications yet',
                          style: TextStyle(
                            color: Theme.of(context).textTheme.bodySmall?.color,
                            fontSize: 14)),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemCount: notifs.length,
                  itemBuilder: (_, i) {
                    final n = notifs[i];
                    final color = _getColor(n.type);
                    
                    return GestureDetector(
                      onTap: () => NotificationService().markAsRead(n.id),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: !n.isRead ? color.withOpacity(0.06) : Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: !n.isRead ? color.withOpacity(0.25) : Theme.of(context).dividerColor.withOpacity(0.1))),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            width: 44, height: 44,
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                            child: Center(child: Text(_getIcon(n.type),
                              style: const TextStyle(fontSize: 20))),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(n.title, style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 3),
                            Text(n.body, style: TextStyle(
                                fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color, height: 1.5)),
                            const SizedBox(height: 5),
                            Text(timeago.format(n.timestamp), style: TextStyle(
                                fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
                          ])),
                          if (!n.isRead)
                            Container(
                              width: 8, height: 8, margin: const EdgeInsets.only(top: 6),
                              decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
                        ]),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }

  String _getIcon(NotificationType type) {
    switch (type) {
      case NotificationType.registration: return '🎫';
      case NotificationType.payment:      return '✅';
      case NotificationType.reminder:     return '⏰';
      case NotificationType.certificate:  return '📜';
      default:                           return '🔔';
    }
  }

  Color _getColor(NotificationType type) {
    switch (type) {
      case NotificationType.registration: return AppColors.primary;
      case NotificationType.payment:      return AppColors.accent;
      case NotificationType.reminder:     return AppColors.accentOrange;
      case NotificationType.certificate:  return AppColors.secondary;
      default:                           return AppColors.primary;
    }
  }
}
