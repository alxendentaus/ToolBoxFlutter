import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/countdown_event.dart';
import 'notification_service.dart';

/// 倒计时数据仓库：持久化 + Widget 同步 + 通知。
class CountdownStore with ChangeNotifier {
  static const _key = 'countdown_events';
  List<CountdownEvent> _events = [];

  List<CountdownEvent> get events => List.unmodifiable(_events);

  /// 已按"未到期优先、时间从近到远"排序
  List<CountdownEvent> get sortedEvents {
    final list = List<CountdownEvent>.from(_events);
    list.sort((a, b) {
      if (a.isExpired != b.isExpired) return a.isExpired ? 1 : -1;
      return a.targetDate.compareTo(b.targetDate);
    });
    return list;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _events = CountdownEvent.decodeList(prefs.getString(_key) ?? '[]');
    notifyListeners();
  }

  Future<void> _commit() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, CountdownEvent.encodeList(_events));
    await _scheduleNotifications();
    await syncWidget();
    notifyListeners();
  }

  Future<void> add(CountdownEvent e) async {
    _events.add(e);
    await _commit();
  }

  Future<void> update(CountdownEvent e) async {
    final i = _events.indexWhere((x) => x.id == e.id);
    if (i >= 0) {
      _events[i] = e;
      await _commit();
    }
  }

  Future<void> delete(CountdownEvent e) async {
    _events.removeWhere((x) => x.id == e.id);
    await NotificationService.instance.cancel(e.id);
    await _commit();
  }

  Future<void> clearExpired() async {
    final expired = _events.where((e) => e.isExpired).toList();
    for (final e in expired) {
      await NotificationService.instance.cancel(e.id);
    }
    _events.removeWhere((e) => e.isExpired);
    await _commit();
  }

  Future<void> _scheduleNotifications() async {
    for (final e in _events) {
      if (e.isExpired) continue;
      await NotificationService.instance.schedule(e);
    }
  }

  /// 把最近的一个倒计时写到 Widget 能读到的共享区。
  Future<void> syncWidget() async {
    final upcoming = sortedEvents.where((e) => !e.isExpired).toList();
    if (upcoming.isEmpty) {
      await HomeWidget.saveWidgetData<String>('countdown_title', '打开 App 添加倒计时');
      await HomeWidget.saveWidgetData<String>('countdown_remaining', '');
    } else {
      final e = upcoming.first;
      final p = e.parts;
      final totalHours = p.d * 24 + p.h;
      final remaining =
          '${totalHours.toString().padLeft(2, '0')}:${_two(p.m)}:${_two(p.s)}';
      await HomeWidget.saveWidgetData<String>('countdown_title', '${e.emoji} ${e.title}');
      await HomeWidget.saveWidgetData<String>('countdown_remaining', remaining);
      await HomeWidget.saveWidgetData<String>('countdown_tint', e.tint);
    }
    await HomeWidget.updateWidget(
      name: 'CountdownWidgetProvider',
      iOSName: 'CountdownWidget',
    );
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}
