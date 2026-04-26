import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/notification_model.dart';

@pragma('vm:entry-point')
Future<void> _bgHandler(RemoteMessage message) async {
  debugPrint('FCM background: ${message.messageId}');
}

class NotificationService {
  static final NotificationService _i = NotificationService._();
  factory NotificationService() => _i;
  NotificationService._();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    try {
      await _fcm.requestPermission(alert: true, badge: true, sound: true);

      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'edufest_channel',
        'EduFest Notifications',
        description: 'Event reminders and updates',
        importance: Importance.high,
      );

      final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
      _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(channel);

      const InitializationSettings settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      );

      // FIX: initialize is an async function that takes settings
      await _local.initialize(settings);

      FirebaseMessaging.onBackgroundMessage(_bgHandler);

      FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
        final RemoteNotification? n = msg.notification;
        if (n == null) return;
        
        // FIX: show() takes positional arguments in order
        _local.show(
          n.hashCode,
          n.title,
          n.body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'edufest_channel',
              'EduFest Notifications',
              icon: '@mipmap/ic_launcher',
            ),
          ),
        );
      });

      _ready = true;
    } catch (e) {
      debugPrint('NotificationService.init error: $e');
    }
  }

  Future<String?> getToken() async {
    try {
      return await _fcm.getToken();
    } catch (e) {
      debugPrint('getToken error: $e');
      return null;
    }
  }

  Future<void> subscribeToTopic(String topic) async {
    try {
      await _fcm.subscribeToTopic(topic);
    } catch (e) {
      debugPrint('subscribeToTopic error: $e');
    }
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _fcm.unsubscribeFromTopic(topic);
    } catch (e) {
      debugPrint('unsubscribeFromTopic error: $e');
    }
  }

  // ═══════════ IN-APP NOTIFICATIONS (FIRESTORE) ═══════════

  Stream<List<NotificationModel>> getNotifications(String userId) {
    // 🛡️ Remove orderBy from query to avoid composite index requirements.
    // We sort on the client side instead.
    return _db.collection('notifications')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((s) {
          final list = s.docs.map(NotificationModel.fromFirestore).toList();
          list.sort((a, b) => b.timestamp.compareTo(a.timestamp)); // Descending
          return list;
        });
  }

  Future<void> markAsRead(String id) {
    return _db.collection('notifications').doc(id).update({'isRead': true});
  }

  Future<void> markAllAsRead(String userId) async {
    final docs = await _db.collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();
    
    final batch = _db.batch();
    for (var doc in docs.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> sendInAppNotification({
    required String userId,
    required String title,
    required String body,
    required NotificationType type,
  }) async {
    final model = NotificationModel(
      id: '', // Firestore sets this
      userId: userId,
      title: title,
      body: body,
      type: type,
      timestamp: DateTime.now(),
      isRead: false,
    );
    
    await _db.collection('notifications').add(model.toFirestore());
  }
}
