// lib/services/notification_service.dart
import 'dart:async';
import 'package:myapp/models/NotificationModel.dart';
import 'supabase_service.dart';

class NotificationService {
  final Map<int, Timer> _reminderTimers = {}; // store active reminders

  /// Fetch notifications from Supabase
  Future<List<NotificationModel>> fetchNotifications(String userId) async {
    try {
      final response = await SupabaseService.getUserNotifications(userId);
      final List<NotificationModel> notifications = [];

      for (var json in response) {
        notifications.add(
          NotificationModel(
            id: json['id'] as String? ?? '',
            userId: json['user_id'] as String? ?? '',
            title: json['title'] as String? ?? '',
            message: json['message'] as String? ?? '',
            type: json['type'] as String? ?? '',
            data: json['data'] as Map<String, dynamic>? ?? {},
            isRead: json['is_read'] as bool? ?? false,
            createdAt: DateTime.parse(
              json['created_at'] as String? ?? DateTime.now().toIso8601String(),
            ),
          ),
        );
      }
      return notifications;
    } catch (e) {
      print('Error fetching notifications: $e');
      return [];
    }
  }

  /// Schedule a reminder (just inserts into Supabase at scheduled time)
  Future<void> scheduleReminder({
    required int id,
    required String userId,
    required String title,
    required String body,
    required DateTime scheduledTime,
  }) async {
    final duration = scheduledTime.difference(DateTime.now());

    if (duration.isNegative) {
      throw Exception("Scheduled time must be in the future");
    }

    // Cancel existing timer if same id
    _reminderTimers[id]?.cancel();

    // Start new timer
    _reminderTimers[id] = Timer(duration, () async {
      await SupabaseService.createNotification(
        {
          'id': id.toString(),
          'user_id': userId,
          'title': title,
          'message': body,
          'type': 'reminder',
          'is_read': false,
          'created_at': DateTime.now().toIso8601String(),
        },
      );
    });
  }

  /// Cancel a scheduled reminder
  void cancelReminder(int id) {
    _reminderTimers[id]?.cancel();
    _reminderTimers.remove(id);
  }

  /// Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      await SupabaseService.markNotificationAsRead(notificationId);
    } catch (e) {
      print('Error marking notification as read: $e');
      rethrow;
    }
  }

  Future<int> getUnreadCount(String userId) async {
    try {
      final response = await SupabaseService.getUnreadCount(userId);

      return response['count'] as int? ?? 0;
    } catch (e) {
      print('❌ [NotificationService] Get unread count error: $e');
      return 0;
    }
  }
}
