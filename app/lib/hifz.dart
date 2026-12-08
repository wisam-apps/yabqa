import 'dart:convert';

import 'store.dart';

/// Memorization with spaced review: an aya you know comes back after 1, 3, 7, 14, 30, then 60 days;
/// one you forgot comes back tomorrow. Stored on the phone as {"sura:aya": [level, "yyyy-mm-dd"]}.
const reviewDays = [1, 3, 7, 14, 30, 60];

/// After a review: the new level and the day it is due again.
(int, DateTime) nextReview(int level, bool remembered, DateTime today) {
  final l = remembered ? (level + 1).clamp(0, reviewDays.length - 1) : 0;
  final days = remembered ? reviewDays[l] : 1;
  return (l, DateTime(today.year, today.month, today.day + days));
}

class Hifz {
  static Map<String, List<dynamic>> _all() => (jsonDecode(prefs.getString('hifz') ?? '{}') as Map<String, dynamic>).cast<String, List<dynamic>>();
  static Future<void> _save(Map<String, List<dynamic>> m) => prefs.setString('hifz', jsonEncode(m));

  static bool known(int sura, int aya) => _all().containsKey('$sura:$aya');
  static int countIn(int sura) => _all().keys.where((k) => k.startsWith('$sura:')).length;
  static int get total => _all().length;

  /// First aya of [sura] not memorized yet (1-based), or null when it is all memorized.
  static int? nextNew(int sura, int ayat) {
    final m = _all();
    for (var a = 1; a <= ayat; a++) {
      if (!m.containsKey('$sura:$a')) return a;
    }
    return null;
  }

  /// A new aya memorized today: first review tomorrow. Logs the hifz challenge.
  static Future<void> learned(int sura, int aya) async {
    final m = _all();
    final now = DateTime.now();
    m['$sura:$aya'] = [0, dayKey(DateTime(now.year, now.month, now.day + reviewDays[0]))];
    await _save(m);
    await S.mark('hifz', now);
  }

  static Future<void> reviewed(String key, bool remembered) async {
    final m = _all();
    final (l, due) = nextReview(m[key]![0] as int, remembered, DateTime.now());
    m[key] = [l, dayKey(due)];
    await _save(m);
  }

  /// "sura:aya" keys due today or earlier, in mushaf order.
  static List<String> due([DateTime? now]) {
    final today = dayKey(now ?? DateTime.now());
    final keys = [for (final e in _all().entries) if ((e.value[1] as String).compareTo(today) <= 0) e.key];
    int order(String k) {
      final p = k.split(':');
      return int.parse(p[0]) * 1000 + int.parse(p[1]);
    }

    return keys..sort((a, b) => order(a).compareTo(order(b)));
  }
}
