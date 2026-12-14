import 'dart:convert';

/// 一个倒计时事件。
class CountdownEvent {
  final String id;
  final String title;
  final String emoji;
  final DateTime targetDate;
  final String tint; // 十六进制颜色，如 #5B84FF
  final DateTime createdAt;

  CountdownEvent({
    String? id,
    required this.title,
    this.emoji = '⏳',
    required this.targetDate,
    this.tint = '#5B84FF',
    DateTime? createdAt,
  })  : id = id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        createdAt = createdAt ?? DateTime.now();

  bool get isExpired => DateTime.now().isAfter(targetDate);

  /// 剩余时间拆分
  ({int d, int h, int m, int s}) get parts {
    final diff = targetDate.difference(DateTime.now()).inSeconds;
    if (diff <= 0) return (d: 0, h: 0, m: 0, s: 0);
    return (
      d: diff ~/ 86400,
      h: (diff % 86400) ~/ 3600,
      m: (diff % 3600) ~/ 60,
      s: diff % 60,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'emoji': emoji,
        'targetDate': targetDate.toIso8601String(),
        'tint': tint,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CountdownEvent.fromJson(Map<String, dynamic> j) => CountdownEvent(
        id: j['id'] as String?,
        title: j['title'] as String,
        emoji: j['emoji'] as String? ?? '⏳',
        targetDate: DateTime.parse(j['targetDate'] as String),
        tint: j['tint'] as String? ?? '#5B84FF',
        createdAt: DateTime.parse(j['createdAt'] as String),
      );

  static List<CountdownEvent> decodeList(String raw) {
    try {
      final data = jsonDecode(raw) as List;
      return data.map((e) => CountdownEvent.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  static String encodeList(List<CountdownEvent> events) =>
      jsonEncode(events.map((e) => e.toJson()).toList());
}
