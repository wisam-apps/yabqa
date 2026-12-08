import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'challenges.dart';
import 'hifz.dart';
import 'messages.dart';
import 'prayer.dart';
import 'seasons.dart';
import 'store.dart';

/// All notifications are scheduled on the phone itself: free, offline, no server.
final fln = FlutterLocalNotificationsPlugin();

const _channel = AndroidNotificationDetails(
  'prayer',
  'مواقيت الصلاة',
  channelDescription: 'تنبيه الأذان وقبل الصلاة',
  importance: Importance.high,
  priority: Priority.high,
);

// Android fixes a channel's sound when it is created, so each sound has its own channel.
const _adhanVoice = AndroidNotificationDetails(
  'adhan_noreen',
  'الأذان بصوت المؤذن',
  channelDescription: 'الأذان عند دخول وقت الصلاة',
  importance: Importance.high,
  priority: Priority.high,
  sound: RawResourceAndroidNotificationSound('adhan'),
);

/// Rings like an alarm clock: full screen over the lock screen, alarm volume, repeats "حيّ على الصلاة" until stopped (3 minutes at most).
const alarmChannel = 'prayer_alarm_noreen';
final _alarm = AndroidNotificationDetails(
  alarmChannel,
  'منبّه الصلاة',
  channelDescription: 'يرنّ كالمنبّه حتى تصحى للصلاة',
  importance: Importance.max,
  priority: Priority.max,
  sound: const RawResourceAndroidNotificationSound('adhan'),
  fullScreenIntent: true,
  category: AndroidNotificationCategory.alarm,
  audioAttributesUsage: AudioAttributesUsage.alarm,
  additionalFlags: Int32List.fromList([4]), // FLAG_INSISTENT: repeat the sound
  timeoutAfter: 180000,
  actions: const [AndroidNotificationAction('awake', 'صحيت ✓', cancelNotification: true)],
);

const _checkChannel = AndroidNotificationDetails(
  'checkin',
  'تسجيل الصلاة',
  channelDescription: 'سؤال "صلّيت؟" لتحديات الصلاة',
  importance: Importance.defaultImportance,
  actions: [
    AndroidNotificationAction('prayed', 'صلّيت ✓', cancelNotification: true),
    AndroidNotificationAction('later', 'لسه', cancelNotification: true),
  ],
);

const _nudge = AndroidNotificationDetails(
  'nudge',
  'تذكيرات يبقى',
  channelDescription: 'التحديات والمناسبات وتذكيرات الذكر',
  importance: Importance.defaultImportance,
);

AndroidScheduleMode? _mode;
Future<AndroidScheduleMode> _scheduleMode() async => _mode ??=
    (await fln.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.canScheduleExactNotifications() ?? false)
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

/// One notification at [when]; past times are skipped.
Future<void> notifyAt(int id, DateTime when, String title, String body, {AndroidNotificationDetails ch = _nudge, String? payload}) async {
  if (!when.isAfter(DateTime.now())) return;
  await fln.zonedSchedule(
    id: id,
    title: title,
    body: body,
    scheduledDate: tz.TZDateTime.from(when, tz.local),
    notificationDetails: NotificationDetails(android: ch),
    // the alarm uses Android's alarm-clock slot: exact even in deep sleep, and shown in the status bar
    androidScheduleMode: identical(ch, _alarm) && await _scheduleMode() == AndroidScheduleMode.exactAllowWhileIdle ? AndroidScheduleMode.alarmClock : await _scheduleMode(),
    payload: payload,
  );
}

/// A prayer alarm that is ringing now, if any.
Future<ActiveNotification?> ringingAlarm() async {
  final a = await fln.getActiveNotifications();
  return a.where((n) => n.channelId == alarmChannel).firstOrNull;
}

/// The "did you pray?" question for today's prayer [i] is pointless once it is logged.
Future<void> cancelCheckin(int i) => fln.cancel(id: i * 10 + 3);

// Timed challenges use ids 9000+ (index in [challenges]).
int _timerId(Challenge c) => 9000 + challenges.indexOf(c);
Future<void> scheduleTimerEnd(Challenge c) async {
  final end = c.timerEnd;
  if (end != null) await notifyAt(_timerId(c), end, c.title, timerDone(c.hours));
}

Future<void> cancelTimerEnd(Challenge c) => fln.cancel(id: _timerId(c));

Future<String> deviceTimezone() async {
  final dynamic info = await FlutterTimezone.getLocalTimezone();
  return info is String ? info : info.identifier as String; // the return type changed between plugin versions
}

/// Returns true when the phone's time zone changed since last time (the user travelled).
/// Started in main() after the first frame; anything that schedules waits for it.
late Future<bool> notifReady;

Future<bool> initNotifications() async {
  tzdata.initializeTimeZones();
  final id = await deviceTimezone();
  tz.setLocalLocation(tz.getLocation(id));
  final travelled = S.tz.isNotEmpty && S.tz != id;
  S.tz = id;
  await fln.initialize(
    settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    onDidReceiveNotificationResponse: onNotificationAction,
    onDidReceiveBackgroundNotificationResponse: onNotificationAction,
  );
  return travelled;
}

Future<void> askNotificationPermission() async {
  await notifReady;
  final a = fln.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  await a?.requestNotificationsPermission();
  await a?.requestExactAlarmsPermission();
}

/// The alarm shows over the lock screen; Android 14+ asks the user for that.
Future<void> askFullScreenPermission() async {
  await notifReady;
  final a = fln.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  await a?.requestFullScreenIntentPermission();
  await a?.requestExactAlarmsPermission(); // without it Android may ring minutes late
}

/// "صلّيت ✓" pressed in the notification; may run in a background isolate with the app closed.
@pragma('vm:entry-point')
Future<void> onNotificationAction(NotificationResponse r) async {
  if (r.actionId != 'prayed' || r.payload == null) return;
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  final p = r.payload!.split('|'); // prayer index | yyyy-mm-dd
  await S.mark('p${p[0]}', parseDay(p[1]));
}

/// Daily reminders besides prayers, most important first. The cap per day comes from the user's setting.
List<(DateTime, String)> nudgesFor(DateTime day, DayTimes t, {bool today = false}) {
  final seed = day.day + day.month * 31;
  DateTime h(int hour, [int min = 0]) => DateTime(day.year, day.month, day.day, hour, min);
  final [_, dhuhr, asr, maghrib, _] = t.prayers;
  final out = <(DateTime, String)>[];
  if (day.weekday == DateTime.sunday || day.weekday == DateTime.wednesday) out.add((h(21), fastTomorrow(day.weekday == DateTime.sunday, seed)));
  if (day.weekday == DateTime.friday) {
    out.add((h(9, 30), kahfNudge(seed)));
    out.add((maghrib.subtract(const Duration(hours: 1)), fridayHour(seed)));
  }
  if (today) {
    final running = challenges.where((c) => !hasBadge(c) && c.streak() > 0 && !c.doneOn(day) && c.counts(day)).toList()
      ..sort((a, b) => b.streak().compareTo(a.streak()));
    if (running.isNotEmpty) out.add((h(20, 30), streakNudge(running.first.title, running.first.streak() + 1, running.first.target)));
  }
  if (today && Hifz.due(day).isNotEmpty) out.add((h(17), hifzNudge(Hifz.due(day).length)));
  if (day.weekday == DateTime.tuesday || day.weekday == DateTime.saturday) out.add((h(17, 30), familyNudge(seed)));
  if (day.day % 3 == 0) {
    final fresh = challenges.where((c) => !hasBadge(c) && c.streak() == 0).toList();
    if (fresh.isNotEmpty) out.add((h(11), challengeInvite(fresh[seed % fresh.length].title, seed)));
  }
  out.add((dhuhr.add(const Duration(minutes: 90)), istighfarNudge(seed)));
  out.add((t.sunrise.add(const Duration(minutes: 20)), morningAzkar(seed)));
  out.add((asr.add(const Duration(minutes: 40)), eveningAzkar(seed)));
  out.add((h(22, 15), sleepNudge(seed)));
  out.add((dhuhr.add(const Duration(hours: 2)), dhikrNudge(seed)));
  out.add((t.sunrise.add(const Duration(minutes: 90)), duhaNudge(seed)));
  out.add((maghrib.add(const Duration(minutes: 50)), wirdNudge(seed)));
  return out;
}

const nudgeCaps = [1, 3, 6];

/// Re-plans the next 7 days of notifications. Called on every app start and resume, and after any setting change.
Future<void> scheduleAll() async {
  await notifReady;
  // Only the scheduled ones: cancelAll() would also silence an alarm that is ringing right now
  // (the alarm opens the app, and opening the app re-plans).
  await fln.cancelAllPendingNotifications();
  _mode = null; // the user may have granted exact alarms since
  final now = DateTime.now();
  Future<void> at(int id, DateTime when, String title, String body, AndroidNotificationDetails ch, [String? payload]) =>
      notifyAt(id, when, title, body, ch: ch, payload: payload);

  for (final c in challenges.where((c) => c.hours > 0)) {
    await scheduleTimerEnd(c);
  }

  // Not opened for a day, three days, a week. Every app open pushes these forward.
  for (final (k, days) in [(1, 1), (2, 3), (3, 7)]) {
    await notifyAt(8000 + k, DateTime(now.year, now.month, now.day + days, 20), 'يبقى', missedYou(days, now.day));
  }

  for (var d = 0; d < 7; d++) {
    final day = DateTime(now.year, now.month, now.day + d);
    final t = timesFor(day);
    final ramadan = hijri(day).hMonth == 9;
    for (var i = 0; i < 5; i++) {
      if (!S.prayerOn(i) && !S.alarmOn(i)) continue;
      final name = prayerName(i);
      final base = d * 100 + i * 10;
      final seed = day.day * 7 + i;
      if (S.remindBefore > 0 && S.prayerOn(i)) {
        await at(base + 1, t.prayers[i].subtract(Duration(minutes: S.remindBefore)), 'يبقى', nearPrayer(i, S.remindBefore, seed), _channel);
      }
      await at(base + 2, t.prayers[i], S.alarmOn(i) ? '⏰ $name' : 'حان وقت $name', adhanNow(i, seed, ramadan), S.alarmOn(i) ? _alarm : S.adhanVoice ? _adhanVoice : _channel);
      if (S.prayerOn(i) && !S.log('p$i').contains(dayKey(day))) {
        await at(base + 3, t.prayers[i].add(const Duration(minutes: 30)), 'يبقى', didYouPray(name, seed), _checkChannel, '$i|${dayKey(day)}');
      }
    }
    if (ramadan) await at(d * 100 + 4, t.prayers[0].subtract(const Duration(minutes: 45)), 'السحور', suhoor(45, d), _nudge);

    final eve = eveNote(day.add(const Duration(days: 1)));
    if (eve != null) await notifyAt(1500 + d, DateTime(day.year, day.month, day.day, 20, 45), 'يبقى', eve);

    final picks = nudgesFor(day, t, today: d == 0).where((n) => n.$1.isAfter(now)).take(nudgeCaps[S.nudges.clamp(0, 2)]).toList();
    for (final (k, (time, body)) in picks.indexed) {
      await notifyAt(1000 + d * 20 + k, time, 'يبقى', body);
    }
  }
}
