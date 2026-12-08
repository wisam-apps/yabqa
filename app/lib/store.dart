import 'package:shared_preferences/shared_preferences.dart';

/// Everything the app remembers lives on the phone only, in SharedPreferences.
late SharedPreferences prefs;

String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDay(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

class S {
  static String get name => prefs.getString('name') ?? '';
  static set name(String v) => prefs.setString('name', v.trim());

  /// true = female; changes how messages address the user.
  static bool get female => prefs.getBool('female') ?? false;
  static set female(bool v) => prefs.setBool('female', v);

  static bool get onboarded => prefs.getBool('onboarded') ?? false;
  static set onboarded(bool v) => prefs.setBool('onboarded', v);

  // Default location: Khartoum, until the user grants location.
  static double get lat => prefs.getDouble('lat') ?? 15.5007;
  static double get lng => prefs.getDouble('lng') ?? 32.5599;
  static String get city => prefs.getString('city') ?? 'الخرطوم';
  static Future<void> setPlace(double lat, double lng, String city) async {
    await prefs.setDouble('lat', lat);
    await prefs.setDouble('lng', lng);
    await prefs.setString('city', city);
  }

  static String get method => prefs.getString('method') ?? 'egyptian';
  static set method(String v) => prefs.setString('method', v);
  static bool get hanafi => prefs.getBool('hanafi') ?? false;
  static set hanafi(bool v) => prefs.setBool('hanafi', v);

  /// Minutes before each prayer for the "قرّب" reminder; 0 turns it off.
  static int get remindBefore => prefs.getInt('remindBefore') ?? 15;
  static set remindBefore(int v) => prefs.setInt('remindBefore', v);
  static bool prayerOn(int i) => prefs.getBool('notify_$i') ?? true;
  static Future<void> setPrayerOn(int i, bool v) => prefs.setBool('notify_$i', v);

  /// Extra reminders a day besides prayers: 0 = few, 1 = some, 2 = many.
  static int get nudges => prefs.getInt('nudges') ?? 1;
  static set nudges(int v) => prefs.setInt('nudges', v);

  /// Adhan notification in the muezzin's voice instead of the phone's default tone.
  static bool get adhanVoice => prefs.getBool('adhanVoice') ?? true;
  static set adhanVoice(bool v) => prefs.setBool('adhanVoice', v);

  /// Prayers that ring like an alarm clock (full screen, alarm volume, repeats until stopped).
  static bool alarmOn(int i) => prefs.getBool('alarm_$i') ?? false;
  static Future<void> setAlarmOn(int i, bool v) => prefs.setBool('alarm_$i', v);

  static String get tz => prefs.getString('tz') ?? '';
  static set tz(String v) => prefs.setString('tz', v);

  static int get reciter => prefs.getInt('reciter') ?? 0;
  static set reciter(int v) => prefs.setInt('reciter', v);
  static int get lastSura => prefs.getInt('lastSura') ?? 1;
  static set lastSura(int v) => prefs.setInt('lastSura', v);
  /// Riwaya for reading on your own (listening follows the reciter's riwaya).
  static String get riwaya => prefs.getString('riwaya') ?? 'hafs';
  static set riwaya(String v) => prefs.setString('riwaya', v);
  /// Days added to the computed hijri date to match the local moon sighting (-2..2).
  static int get hijriOffset => prefs.getInt('hijriOffset') ?? 0;
  static set hijriOffset(int v) => prefs.setInt('hijriOffset', v);
  static double get quranSize => prefs.getDouble('quranSize') ?? 26;
  static set quranSize(double v) => prefs.setDouble('quranSize', v);

  // Day logs: a list of yyyy-mm-dd strings per thing the user did.
  static Set<String> log(String id) => (prefs.getStringList('log_$id') ?? const []).toSet();
  static Future<void> mark(String id, DateTime day, [bool done = true]) {
    final s = log(id);
    done ? s.add(dayKey(day)) : s.remove(dayKey(day));
    return prefs.setStringList('log_$id', s.toList());
  }
}
