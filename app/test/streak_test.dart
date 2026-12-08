import 'package:flutter_test/flutter_test.dart';
import 'package:yabqa/challenges.dart';
import 'package:yabqa/data.dart';
import 'package:yabqa/store.dart';

void main() {
  bool every(DateTime _) => true;
  bool friday(DateTime d) => d.weekday == DateTime.friday;
  final wed = DateTime(2026, 12, 9); // a Wednesday

  test('today not done yet keeps yesterday\'s streak', () {
    final done = {'2026-12-06', '2026-12-07', '2026-12-08'};
    expect(streakOf(done, wed, every), 3);
  });

  test('today done counts', () {
    expect(streakOf({'2026-12-08', '2026-12-09'}, wed, every), 2);
  });

  test('a missed day breaks it', () {
    expect(streakOf({'2026-12-06', '2026-12-08'}, wed, every), 1);
    expect(streakOf({'2026-12-06', '2026-12-07'}, wed, every), 0);
  });

  test('weekly challenge only looks at Fridays', () {
    expect(streakOf({'2026-11-27', '2026-12-04'}, wed, friday), 2);
    expect(streakOf({'2026-11-20', '2026-12-04'}, wed, friday), 1);
  });

  test('dayKey round-trips', () {
    expect(dayKey(parseDay('2026-01-05')), '2026-01-05');
  });

  test('search ignores tashkeel and hamza forms', () {
    expect(normalize('أُمُّكَ'), 'امك');
    final b = Book('t', 't', [Hadith(1, 'قَالَ أُمُّكَ ثُمَّ أُمُّكَ ثُمَّ أُمُّكَ'), Hadith(2, 'أُمُّكَ'), Hadith(3, 'لا شيء')], []);
    final norm = [for (final h in b.items) normalize(h.text)];
    final res = Book('t', 't', b.items, norm).search('امك 3 مرات');
    expect(res.map((h) => h.n), [1, 2]);
  });

  test('the real books load and "امك" finds the mother hadith', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final id in books.keys) {
      expect((await book(id)).items.length, greaterThan(7000));
    }
    final top = (await book('bukhari')).search('امك').take(5).map((h) => h.n);
    expect(top, contains(5971));
  });
}
