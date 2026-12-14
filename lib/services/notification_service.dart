import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../models/countdown_event.dart';

/// 本地通知封装（到期提醒）。
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(android: android, iOS: darwin);
    await _plugin.initialize(settings);

    if (Platform.isIOS) {
      await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }
    _initialized = true;
  }

  /// 为某个倒计时安排一次性通知（用 id 的哈希做通知 id）
  Future<void> schedule(CountdownEvent e) async {
    final remaining = e.targetDate.difference(DateTime.now());
    if (remaining.isNegative) return;

    final id = (e.id.hashCode.abs()) % 1000000000;
    final tz.TZDateTime scheduled = tz.TZDateTime.from(
      DateTime.now().add(remaining),
      tz.local,
    );

    await _plugin.zonedSchedule(
      id,
      '倒计时结束',
      '${e.emoji} ${e.title} 时间到啦！',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'countdown_channel',
          '倒计时提醒',
          channelDescription: '倒计时到期通知',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  Future<void> cancel(String eventId) async {
    final id = (eventId.hashCode.abs()) % 1000000000;
    await _plugin.cancel(id);
  }

  Future<void> cancelAll() => _plugin.cancelAll();
}
