import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Removes tashkeel and unifies letter forms so "امك" finds "أُمُّكَ".
String normalize(String s) => s
    .replaceAll(RegExp('[ً-ٰٟـۖ-ۭ‌-‏]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll('ؤ', 'و')
    .replaceAll('ئ', 'ي');

// ---------- Quran ----------
class Sura {
  final int n;
  final String name;
  final List<String> ayat;
  Sura(this.n, this.name, this.ayat);
}

final Map<String, Future<List<Sura>>> _quran = {};

/// riwaya: 'hafs' or 'doori'.
Future<List<Sura>> quran(String riwaya) => _quran[riwaya] ??= rootBundle.loadString('assets/quran/$riwaya.json').then((s) => compute(_parseQuran, s));

List<Sura> _parseQuran(String s) {
  final l = jsonDecode(s) as List;
  return [
    for (var i = 0; i < l.length; i++) Sura(i + 1, l[i][0] as String, (l[i][1] as List).cast<String>()),
  ];
}

// ---------- Hadith ----------
class Hadith {
  final num n; // Bukhari has sub-narrations like 402.2
  final String text;
  Hadith(this.n, this.text);
}

class Book {
  final String id, title;
  final List<Hadith> items;
  final List<String> norm; // normalized text, same order as items
  Book(this.id, this.title, this.items, this.norm);

  /// Ranks by how many query words match, then by how often (so "امك" ×3 wins).
  List<Hadith> search(String q) {
    final words = normalize(q).split(RegExp(r'\s+')).where((w) => w.length > 1 && int.tryParse(w) == null).toList();
    if (words.isEmpty) return items;
    final scored = <(int, Hadith)>[];
    for (var i = 0; i < items.length; i++) {
      var score = 0;
      for (final w in words) {
        final c = w.allMatches(norm[i]).length;
        if (c > 0) score += 100 + (c > 5 ? 5 : c);
      }
      if (score > 0) scored.add((score, items[i]));
    }
    scored.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final s in scored) s.$2];
  }
}

const books = {'bukhari': 'صحيح البخاري', 'muslim': 'صحيح مسلم'};
final Map<String, Future<Book>> _books = {};

(List<Hadith>, List<String>) _parseBook(String s) {
  final l = jsonDecode(s) as List;
  final items = [for (final h in l) Hadith(h[0] as num, h[1] as String)];
  return (items, [for (final h in items) normalize(h.text)]);
}

Future<Book> book(String id) => _books[id] ??= rootBundle.loadString('assets/hadith/$id.json').then((s) async {
      final (items, norm) = await compute(_parseBook, s);
      return Book(id, books[id]!, items, norm);
    });

// ---------- Challenge motivations (copied from the books by tools/make_motivations.py) ----------
class Motivation {
  final String text, ref;
  final bool quran;
  Motivation(this.text, this.ref, this.quran);
}

Future<Map<String, Motivation>>? _mot;
Future<Map<String, Motivation>> motivations() => _mot ??= rootBundle.loadString('assets/motivations.json').then((s) => {
      for (final e in (jsonDecode(s) as Map<String, dynamic>).entries) e.key: Motivation(e.value['t'], e.value['r'], e.value['q'] == 1),
    });

// ---------- Azkar / duas (Hisn al-Muslim) ----------
class Zikr {
  final String text, note, ref;
  final int count;
  Zikr(this.text, this.count, this.note, this.ref);
}

class ZikrGroup {
  final String title;
  final List<Zikr> items;
  ZikrGroup(this.title, this.items);
}

Future<List<ZikrGroup>>? _azkar;
Future<List<ZikrGroup>> azkar() => _azkar ??= rootBundle.loadString('assets/azkar.json').then((s) => [
      for (final g in jsonDecode(s) as List)
        // the source spells it الآذان
        ZikrGroup((g['title'] as String).replaceAll('الآذان', 'الأذان'), [for (final z in g['items']) Zikr(z['t'], z['c'], z['d'], z['r'])]),
    ]);

/// The everyday azkar shown in the الأذكار tab; every other group is a dua.
const mainAzkar = [
  'أذكار الصباح',
  'أذكار المساء',
  'أذكار النوم',
  'أذكار الاستيقاظ من النوم',
  'الأذكار بعد السلام من الصلاة',
  'أذكار الأذان',
  'التسبيح، التحميد، التهليل، التكبير',
  'الاستغفار و التوبة',
];

/// Quranic duas as (sura, first aya, last aya), Hafs numbering. Text comes from the mushaf data itself.
const quranDuas = [
  (1, 6, 7), (2, 127, 128), (2, 201, 201), (2, 250, 250), (2, 286, 286),
  (3, 8, 9), (3, 16, 16), (3, 53, 53), (3, 147, 147), (3, 193, 194),
  (7, 23, 23), (7, 126, 126), (10, 85, 86), (14, 40, 41), (17, 24, 24),
  (17, 80, 80), (18, 10, 10), (20, 25, 28), (20, 114, 114), (21, 83, 83),
  (21, 87, 87), (21, 89, 89), (23, 97, 98), (23, 118, 118), (25, 65, 66),
  (25, 74, 74), (26, 83, 85), (27, 19, 19), (28, 16, 16), (28, 24, 24),
  (40, 7, 8), (46, 15, 15), (59, 10, 10), (60, 4, 5), (66, 8, 8), (71, 28, 28),
];
