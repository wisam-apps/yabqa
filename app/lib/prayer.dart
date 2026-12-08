import 'dart:ui' show Locale;

import 'package:adhan/adhan.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import 'challenges.dart' show prayerNames;
import 'store.dart';

/// Calculation methods offered in settings, with Arabic labels.
const methods = {
  'egyptian': 'الهيئة المصرية العامة للمساحة',
  'umm_al_qura': 'أم القرى (السعودية)',
  'muslim_world_league': 'رابطة العالم الإسلامي',
  'north_america': 'أمريكا الشمالية (ISNA)',
  'dubai': 'دبي',
  'qatar': 'قطر',
  'kuwait': 'الكويت',
  'karachi': 'كراتشي',
  'turkey': 'تركيا',
};

/// Method people use where the phone's time zone is; used to suggest a switch after travel.
String methodForTimezone(String tz) {
  if (tz.startsWith('America/') || tz.startsWith('Canada/') || tz.startsWith('US/')) return 'north_america';
  const map = {
    'Asia/Riyadh': 'umm_al_qura', 'Asia/Dubai': 'dubai', 'Asia/Qatar': 'qatar', 'Asia/Kuwait': 'kuwait',
    'Asia/Karachi': 'karachi', 'Europe/Istanbul': 'turkey', 'Africa/Khartoum': 'egyptian', 'Africa/Cairo': 'egyptian',
  };
  return map[tz] ?? (tz.startsWith('Europe/') ? 'muslim_world_league' : 'egyptian');
}

CalculationParameters _params() {
  final m = CalculationMethod.values.firstWhere((e) => e.name == S.method, orElse: () => CalculationMethod.egyptian);
  return m.getParameters()..madhab = S.hanafi ? Madhab.hanafi : Madhab.shafi;
}

Coordinates get coords => Coordinates(S.lat, S.lng);

class DayTimes {
  final DateTime date;
  final List<DateTime> prayers; // fajr, dhuhr, asr, maghrib, isha (local)
  final DateTime sunrise;
  DayTimes(this.date, this.prayers, this.sunrise);
}

DayTimes timesFor(DateTime day) {
  final t = PrayerTimes(coords, DateComponents.from(day), _params());
  return DayTimes(day, [t.fajr, t.dhuhr, t.asr, t.maghrib, t.isha].map((e) => e.toLocal()).toList(), t.sunrise.toLocal());
}

/// Next prayer from [now]: (index, time).
(int, DateTime) nextPrayer(DateTime now) {
  final today = timesFor(now);
  for (var i = 0; i < 5; i++) {
    if (today.prayers[i].isAfter(now)) return (i, today.prayers[i]);
  }
  return (0, timesFor(now.add(const Duration(days: 1))).prayers[0]);
}

String prayerName(int i) => prayerNames[i];

double qiblaDirection() => Qibla(coords).direction;

/// Asks for location and stores it. Returns false if the user refused or GPS failed.
Future<bool> refreshLocation({bool ask = true}) async {
  try {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied && ask) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return false;
    // the last known fix is instant and good enough for prayer times; a fresh one can take long on weak phones
    final pos = await Geolocator.getLastKnownPosition() ??
        await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 8)));
    final moved = Geolocator.distanceBetween(S.lat, S.lng, pos.latitude, pos.longitude);
    if (moved < 25000 && prefs.containsKey('lat')) return true; // same city, keep the name
    var city = 'موقعك الحالي';
    try {
      final p = await Geocoding(locale: const Locale('ar')).placemarkFromCoordinates(pos.latitude, pos.longitude).timeout(const Duration(seconds: 4));
      if (p.isNotEmpty) city = [p.first.locality, p.first.administrativeArea, p.first.country].firstWhere((e) => (e ?? '').isNotEmpty, orElse: () => city)!;
    } catch (_) {} // shortcut: needs internet for the city name; times still work offline
    await S.setPlace(pos.latitude, pos.longitude, city);
    return true;
  } catch (_) {
    return false;
  }
}

String fmtTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${h.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'ص' : 'م'}';
}
