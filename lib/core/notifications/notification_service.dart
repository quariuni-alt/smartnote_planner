import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../features/schedule/domain/schedule_item.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    try {
      tz_data.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      _initialized = true;
    } catch (_) {}
  }

  int notificationIdFor(String scheduleId) => scheduleId.hashCode & 0x7fffffff;

  Future<void> scheduleReminder(ScheduleItem item) async {
    await cancelReminder(item.id);
    if (!item.reminderEnabled ||
        item.isCompleted ||
        item.scheduledAt.isBefore(DateTime.now())) {
      return;
    }
    var target = item.scheduledAt.subtract(
      Duration(minutes: item.reminderMinutesBefore),
    );
    if (target.isBefore(DateTime.now())) {
      target = DateTime.now().add(const Duration(seconds: 5));
    }
    if (!_initialized) return;
    final details = const NotificationDetails(
      android: AndroidNotificationDetails(
        'schedule_reminders',
        'Nhắc việc',
        channelDescription: 'Nhắc lịch trình và công việc',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );
    try {
      await _plugin.zonedSchedule(
        id: notificationIdFor(item.id),
        title: item.title,
        body: item.description.isEmpty
            ? 'Đến giờ thực hiện công việc'
            : item.description,
        scheduledDate: tz.TZDateTime.from(target, tz.local),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {
      try {
        await _plugin.zonedSchedule(
          id: notificationIdFor(item.id),
          title: item.title,
          body: item.description.isEmpty
              ? 'Đến giờ thực hiện công việc'
              : item.description,
          scheduledDate: tz.TZDateTime.from(target, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } catch (_) {}
    }
  }

  Future<void> cancelReminder(String scheduleId) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: notificationIdFor(scheduleId));
    } catch (_) {}
  }

  Future<void> syncRemindersForUser(List<ScheduleItem> items) async {
    for (final item in items) {
      await scheduleReminder(item);
    }
  }

  Future<void> showTestNotification() async {
    if (!_initialized) return;
    try {
      await _plugin.show(
        id: 0,
        title: 'SmartNote & Planner',
        body: 'Thông báo nhắc việc đang hoạt động.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'schedule_reminders',
            'Nhắc việc',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
      );
    } catch (_) {}
  }
}
