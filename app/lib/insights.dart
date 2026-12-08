import 'challenges.dart';
import 'data.dart';
import 'store.dart';

// The "smart" features: plain rules over what the user logged on this phone. Offline, instant, private.

// ---------- How are you? ----------

/// A feeling, with Quran passages (sura, from, to: text is read from the mushaf data),
/// Hisn al-Muslim chapters (titles in azkar.json) and an optional dhikr challenge to start.
class Mood {
  final String id, emoji, label, word;
  final List<(int, int, int)> ayat;
  final List<String> duas;
  final String? challenge;
  const Mood(this.id, this.emoji, this.label, this.word, this.ayat, this.duas, [this.challenge]);
}

const moods = [
  Mood('sad', '😔', 'حزين أو مهموم', 'الحزن لا يدوم، وربك أقرب إليك مما تظن. اقرأ هذه بقلبك:', [(94, 5, 6), (12, 86, 86), (13, 28, 28)], ['دعاء الهم والحزن', 'دعاء الكرب'], 'yunus'),
  Mood('anxious', '😟', 'قلق أو خائف', 'خذ نفَساً عميقاً. الأمر كله بيد الله:', [(65, 2, 3), (3, 173, 173), (9, 51, 51)], ['ما يقول من خاف قوما', 'ما يقال عند الفزع'], 'hawqala'),
  Mood('angry', '😤', 'غاضب', 'قبل أي كلمة: استعذ بالله، واسكت، وتوضّأ.', [(3, 133, 134), (42, 37, 37)], ['دعاء الغضب'], 'anger'),
  Mood('guilty', '😞', 'أذنبت وأريد التوبة', 'باب التوبة مفتوح، والله يفرح بعودتك:', [(39, 53, 53), (4, 110, 110), (25, 70, 70)], ['ما يقول ويفعل من أذنب ذنبا', 'الاستغفار و التوبة'], 'istighfar'),
  Mood('hard', '🧗', 'أمر صعب أمامي', 'استعن بالله، وخذ خطوة صغيرة اليوم:', [(94, 7, 8), (2, 286, 286), (65, 7, 7)], ['دعاء من استصعب عليه أمر', 'دعاء صلاة الاستخارة'], 'hawqala'),
  Mood('debt', '💸', 'ضيق في الرزق أو دَين', 'الرزق مكتوب، والاستغفار والصدقة مفاتيحه:', [(65, 2, 3), (71, 10, 12), (11, 6, 6)], ['دعاء قضاء الدين'], 'istighfar'),
  Mood('sick', '🤒', 'مريض أو متألم', 'شفاك الله وعافاك. ضع يدك على موضع الألم:', [(26, 80, 80), (17, 82, 82), (21, 83, 84)], ['ما يقول من أحس وجعا في جسده', 'الرقية الشرعية من القرآن الكريم']),
  Mood('lonely', '🌙', 'وحيد', 'لست وحدك أبداً. هو معك أينما كنت:', [(2, 186, 186), (50, 16, 16), (57, 4, 4)], ['أماكن وأوقات إجابة الدعاء'], 'salawat'),
  Mood('grateful', '🤲', 'سعيد وشاكر', 'الحمد لله! والشكر يزيد النعمة:', [(14, 7, 7), (16, 18, 18), (93, 11, 11)], ['دعاء التعجب والأمر السار', 'ما يفعل من أتاه أمر يسره'], 'gratitude'),
  Mood('lazy', '😴', 'كسلان وبعيد', 'ولا يهمك، ابدأ بشي صغير جداً الآن:', [(29, 69, 69), (2, 152, 152)], ['أذكار الصباح'], 'subhan'),
];

// ---------- Khatma planner ----------

/// Splits the whole mushaf into [days] equal portions by aya count. Returns per day (from, to) as (sura, aya).
List<((int, int), (int, int))> khatmaPlan(List<Sura> q, int days) {
  final all = [for (final s in q) for (var a = 1; a <= s.ayat.length; a++) (s.n, a)];
  return [
    for (var d = 0; d < days; d++)
      (all[all.length * d ~/ days], all[all.length * (d + 1) ~/ days - 1]),
  ];
}

class Khatma {
  static int get days => prefs.getInt('khatma_days') ?? 0; // 0 = no khatma running
  static int get done => prefs.getInt('khatma_done') ?? 0;
  static Future<void> start(int d) async {
    await prefs.setInt('khatma_days', d);
    await prefs.setInt('khatma_done', 0);
  }

  static Future<void> stop() => prefs.remove('khatma_days');

  /// Today's portion read: advance, log the wird (and the juz challenge for a 30-day khatma).
  static Future<void> next() async {
    await prefs.setInt('khatma_done', done + 1);
    final now = DateTime.now();
    await S.mark('wird', now);
    if (days == 30) await S.mark('juz', now);
    if (done >= days) await prefs.setInt('khatmas', (prefs.getInt('khatmas') ?? 0) + 1);
  }

  static int get finished => prefs.getInt('khatmas') ?? 0;
}

// ---------- Weekly report ----------

class Week {
  final List<int> prayers; // days each prayer was logged, last 7 days
  final int azkar, wird, dhikrDays;
  final Challenge? best;
  final int bestStreak;
  Week(this.prayers, this.azkar, this.wird, this.dhikrDays, this.best, this.bestStreak);

  int get prayerTotal => prayers.fold(0, (a, b) => a + b);
  int get score => ((prayerTotal / 35 * 60) + (azkar / 7 * 15) + (wird / 7 * 15) + (dhikrDays / 7 * 10)).round();

  /// Index of the prayer logged least this week (ties: the earliest, Fajr first).
  int get weakest {
    var w = 0;
    for (var i = 1; i < 5; i++) {
      if (prayers[i] < prayers[w]) w = i;
    }
    return w;
  }
}

Week weekOf(DateTime now) {
  final days = [for (var i = 0; i < 7; i++) dayKey(DateTime(now.year, now.month, now.day - i))];
  int count(String log) => S.log(log).where(days.contains).length;
  final dhikr = {for (final c in challenges.where((c) => c.zikr != null || c.id == 'tasbeeh')) ...S.log(c.id)}.where(days.contains).length;
  Challenge? best;
  var bs = 0;
  for (final c in challenges) {
    final s = c.streak(now);
    if (s > bs) (best, bs) = (c, s);
  }
  final azkar = S.log('azkar_m').intersection(S.log('azkar_e')).where(days.contains).length;
  return Week([for (var i = 0; i < 5; i++) count('p$i')], azkar, count('wird'), dhikr, best, bs);
}

// ---------- Verse of the day ----------

/// Short, complete passages; one per day. Text comes from the mushaf data.
const dailyAyat = [
  (2, 152, 152), (2, 186, 186), (2, 286, 286), (3, 139, 139), (3, 159, 159), (3, 200, 200), (7, 56, 56), (8, 46, 46),
  (9, 40, 40), (11, 88, 88), (11, 115, 115), (12, 87, 87), (13, 11, 11), (13, 28, 28), (14, 7, 7), (15, 49, 49),
  (16, 97, 97), (16, 128, 128), (17, 23, 23), (17, 80, 80), (18, 46, 46), (20, 25, 28), (20, 114, 114), (21, 87, 87),
  (24, 22, 22), (25, 63, 63), (28, 24, 24), (29, 45, 45), (29, 69, 69), (31, 17, 17), (33, 41, 42), (35, 2, 2),
  (39, 10, 10), (39, 53, 53), (40, 60, 60), (41, 34, 34), (42, 36, 36), (47, 7, 7), (49, 10, 10), (49, 13, 13),
  (50, 16, 16), (51, 56, 56), (55, 13, 13), (57, 4, 4), (59, 18, 18), (64, 16, 16), (65, 2, 3), (67, 2, 2),
  (93, 5, 5), (94, 5, 6), (103, 1, 3),
];

(int, int, int) ayaOfDay(DateTime d) => dailyAyat[(DateTime(d.year, d.month, d.day).difference(DateTime(2026)).inDays) % dailyAyat.length];
