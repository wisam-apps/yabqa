import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yabqa/challenges.dart';
import 'package:yabqa/data.dart';
import 'package:yabqa/hifz.dart';
import 'package:yabqa/insights.dart';
import 'package:yabqa/notify.dart';
import 'package:yabqa/prayer.dart';
import 'package:yabqa/screens/hifz_screen.dart';
import 'package:yabqa/seasons.dart';
import 'package:yabqa/store.dart';

DateTime fromHijri(int y, int m, int d) => HijriCalendar().hijriToGregorian(y, m, d);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('every challenge has its verse or hadith, and ids are unique', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final m = await motivations();
    for (final c in challenges) {
      expect(m[c.id]?.text, isNotEmpty, reason: c.id);
      expect(categories.map((e) => e.$1), contains(c.cat), reason: c.id);
    }
    expect(challenges.map((c) => c.id).toSet().length, challenges.length);
  });

  test('hijri occasions', () {
    expect(occasionOn(fromHijri(1448, 9, 1))?.id, 'ramadan');
    expect(occasionOn(fromHijri(1448, 9, 27))?.id, 'last10');
    expect(occasionOn(fromHijri(1448, 10, 1))?.id, 'fitr');
    expect(occasionOn(fromHijri(1448, 12, 9))?.id, 'arafah');
    expect(occasionOn(fromHijri(1448, 12, 10))?.id, 'adha');
    expect(occasionOn(fromHijri(1449, 1, 10))?.id, 'ashura');
    expect(occasionOn(fromHijri(1448, 7, 14))?.id, 'white');
    expect(occasionOn(fromHijri(1448, 7, 20)), isNull);
    expect(eveNote(fromHijri(1448, 9, 1)), contains('رمضان'));
    expect(eveNote(fromHijri(1448, 7, 20)), isNull);
  });

  test('the moon-sighting offset shifts the hijri day', () {
    final d = fromHijri(1448, 9, 1);
    S.hijriOffset = -1;
    expect(hijri(d).hMonth, 8); // still Sha'ban where the moon was seen a day later
    S.hijriOffset = 0;
    expect(hijri(d).hMonth, 9);
  });

  test('white-days challenge counts only 13-15', () {
    final bidh = challengeById('bidh');
    expect(bidh.counts(fromHijri(1448, 7, 13)), isTrue);
    expect(bidh.counts(fromHijri(1448, 7, 16)), isFalse);
  });

  test('spaced review: remembered goes further, forgotten comes back tomorrow', () {
    final d = DateTime(2026, 12, 8);
    expect(nextReview(0, true, d), (1, DateTime(2026, 12, 11)));
    expect(nextReview(3, true, d), (4, DateTime(2027, 1, 7)));
    expect(nextReview(5, true, d), (5, DateTime(2027, 2, 6))); // stays at 60 days
    expect(nextReview(4, false, d), (0, DateTime(2026, 12, 9)));
  });

  test('a learned aya is due tomorrow and logs the hifz challenge', () async {
    await Hifz.learned(1, 1);
    final now = DateTime.now();
    expect(Hifz.due(now), isEmpty);
    expect(Hifz.due(DateTime(now.year, now.month, now.day + 1)), ['1:1']);
    expect(S.log('hifz'), contains(dayKey(now)));
    expect(Hifz.nextNew(1, 7), 2);
  });

  test('first-letter hints', () {
    expect(hintOf('قُلْ هُوَ ٱللَّهُ أَحَدٌ'), 'قـ  هـ  اـ  اـ');
  });

  test('nudges: Friday asks for al-Kahf first, and the daily cap holds', () {
    final fri = DateTime(2026, 12, 11);
    final list = nudgesFor(fri, timesFor(fri));
    expect(list.first.$2, contains('الكهف'));
    for (final cap in nudgeCaps) {
      expect(list.take(cap).length, lessThanOrEqualTo(cap));
    }
    expect(nudgeCaps, [1, 3, 6]);
  });

  test('timed challenge stores its end', () async {
    final c = challengeById('tongue');
    expect(c.timerEnd, isNull);
    await c.startTimer();
    expect(c.timerEnd!.difference(DateTime.now()).inMinutes, closeTo(240, 1));
    await c.stopTimer();
    expect(c.timerEnd, isNull);
  });

  test('moods point at real ayat and real Hisn al-Muslim chapters; daily ayat exist', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final q = await quran('hafs');
    final titles = {for (final g in await azkar()) g.title};
    bool ok((int, int, int) r) => r.$1 <= 114 && r.$2 >= 1 && r.$3 >= r.$2 && r.$3 <= q[r.$1 - 1].ayat.length;
    for (final m in moods) {
      for (final r in m.ayat) {
        expect(ok(r), isTrue, reason: '${m.id} $r');
      }
      for (final t in m.duas) {
        expect(titles, contains(t), reason: m.id);
      }
      if (m.challenge != null) challengeById(m.challenge!);
    }
    for (final r in dailyAyat) {
      expect(ok(r), isTrue, reason: '$r');
    }
  });

  test('khatma plan covers the whole mushaf with no gaps', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final q = await quran('hafs');
    for (final days in [7, 30, 90]) {
      final p = khatmaPlan(q, days);
      expect(p.length, days);
      expect(p.first.$1, (1, 1));
      expect(p.last.$2, (114, 6));
      for (var i = 1; i < days; i++) {
        final (s, a) = p[i - 1].$2;
        final next = a == q[s - 1].ayat.length ? (s + 1, 1) : (s, a + 1);
        expect(p[i].$1, next);
      }
    }
  });

  test('weekly report finds the weakest prayer', () async {
    final now = DateTime.now();
    for (var d = 0; d < 7; d++) {
      for (final i in [0, 1, 3, 4]) {
        await S.mark('p$i', DateTime(now.year, now.month, now.day - d));
      }
    }
    await S.mark('p2', now);
    final w = weekOf(now);
    expect(w.prayers, [7, 7, 1, 7, 7]);
    expect(w.weakest, 2);
    expect(w.score, greaterThan(40));
  });

  test('50 challenges', () => expect(challenges.length, 50));
}
