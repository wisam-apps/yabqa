import 'package:hijri/hijri_calendar.dart';

import 'store.dart';

/// A habit the user keeps for [target] counted days in a row. Logs are plain day lists in [S.log].
class Challenge {
  final String id, cat, title, emoji, unit;

  /// What to do, in our own words. The verse or hadith that urges it comes from motivations.json under [id].
  final String how;
  final int target;

  /// Log ids that must ALL contain a day for it to count (five prayers = 5 logs). Empty = [id].
  final List<String> logs;

  /// Which days count; null = every day.
  final bool Function(DateTime)? when;

  /// > 0: a timed challenge. The user starts a timer and, when it ends, says whether they kept it.
  final int hours;

  /// Dhikr challenges: the phrase counted on the bead counter, [count] times a day.
  final String? zikr;
  final int count;

  const Challenge(this.id, this.cat, this.title, this.emoji, this.target, this.unit, this.how,
      {this.logs = const [], this.when, this.hours = 0, this.zikr, this.count = 100});

  List<String> get logIds => logs.isEmpty ? [id] : logs;
  bool counts(DateTime d) => when == null || when!(d);

  Set<String> doneDays() => logIds.map(S.log).reduce((a, b) => a.intersection(b));
  bool doneOn(DateTime d) => doneDays().contains(dayKey(d));

  int streak([DateTime? now]) => streakOf(doneDays(), now ?? DateTime.now(), counts);
  int get best => prefs.getInt('best_$id') ?? 0;

  // Timed challenges: end time in prefs, so it survives closing the app.
  DateTime? get timerEnd {
    final ms = prefs.getInt('timer_$id');
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> startTimer() => prefs.setInt('timer_$id', DateTime.now().add(Duration(hours: hours)).millisecondsSinceEpoch);
  Future<void> stopTimer() => prefs.remove('timer_$id');

  // Dhikr counter: today's count.
  int get todayCount => prefs.getString('cnt_day_$id') == dayKey(DateTime.now()) ? prefs.getInt('cnt_$id') ?? 0 : 0;
  Future<void> setTodayCount(int v) async {
    await prefs.setString('cnt_day_$id', dayKey(DateTime.now()));
    await prefs.setInt('cnt_$id', v);
  }
}

/// Hijri date of [d], shifted by the user's moon-sighting correction.
HijriCalendar hijri(DateTime d) => HijriCalendar.fromDate(d.add(Duration(days: S.hijriOffset)));

bool _friday(DateTime d) => d.weekday == DateTime.friday;
bool _monThu(DateTime d) => d.weekday == DateTime.monday || d.weekday == DateTime.thursday;
bool _whiteDay(DateTime d) => const {13, 14, 15}.contains(hijri(d).hDay);

const prayerNames = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];

const categories = [
  ('الصلاة', '🕌'),
  ('القرآن', '📖'),
  ('الذكر', '📿'),
  ('الصيام', '🌙'),
  ('اللسان والأخلاق', '🤍'),
  ('الأسرة والناس', '🤝'),
];

const challenges = [
  Challenge('masjid', 'الصلاة', 'صلاة الجماعة', '👥', 7, 'أيام',
      'صلِّ صلاة واحدة على الأقل في جماعة كل يوم: في المسجد، أو مع أهلك في البيت.'),
  Challenge('witr', 'الصلاة', 'الوتر كل ليلة', '🌙', 7, 'ليالٍ',
      'اختم ليلتك بالوتر: ركعة واحدة أو ثلاث بعد العشاء وقبل الفجر. سهلة، ولا تفوّتها.'),
  Challenge('adhan_reply', 'الصلاة', 'ردّد مع المؤذن', '📢', 7, 'أيام',
      'حين تسمع الأذان قل مثل ما يقول المؤذن، ثم صلِّ على النبي ﷺ. جرّبها مع أذان واحد على الأقل كل يوم.'),
  // الصلاة
  Challenge('fajr', 'الصلاة', 'صلاة الفجر في وقتها', '🌅', 14, 'يوماً',
      'صلِّ الفجر في وقتها كل يوم، قبل شروق الشمس. نذكّرك قبلها بربع ساعة، وتسجَّل حين تضغط «صلّيت» في الإشعار.',
      logs: ['p0']),
  Challenge('five', 'الصلاة', 'الصلوات الخمس في وقتها', '🕌', 7, 'أيام',
      'خمس صلوات في أوقاتها، لا تؤخّر واحدة حتى يخرج وقتها. اليوم يُحسب حين تسجّل الخمس كلها.',
      logs: ['p0', 'p1', 'p2', 'p3', 'p4']),
  Challenge('rawatib', 'الصلاة', 'السنن الرواتب', '✨', 7, 'أيام',
      'اثنتا عشرة ركعة في اليوم: ركعتان قبل الفجر، وأربع قبل الظهر وركعتان بعده، وركعتان بعد المغرب، وركعتان بعد العشاء.'),
  Challenge('duha', 'الصلاة', 'صلاة الضحى', '☀️', 7, 'أيام',
      'ركعتان أو أكثر بعد ارتفاع الشمس بنحو ربع ساعة، وإلى ما قبل الظهر بقليل.'),
  Challenge('qiyam', 'الصلاة', 'قيام الليل ولو ركعتين', '🌃', 7, 'ليالٍ',
      'ركعتان بعد العشاء وقبل الفجر، وأفضله في الثلث الأخير. وإن خفت ألا تقوم فصلِّها قبل أن تنام مع الوتر.'),
  Challenge('sujood', 'الصلاة', 'دعاء في كل سجود', '🤲', 7, 'أيام',
      'في كل صلاة، أطِل سجدة واحدة وادعُ فيها بما تحب: لنفسك ولأهلك وللمسلمين.'),
  Challenge('juz', 'القرآن', 'جزء كل يوم: ختمة في شهر', '📚', 30, 'يوماً',
      'اقرأ جزءاً كل يوم (نحو 20 صفحة): ربعين بعد الفجر وربعين بعد العصر. ثلاثون يوماً وتختم المصحف.'),
  Challenge('tadabbur', 'القرآن', 'آية تتدبّرها', '💭', 7, 'أيام',
      'اختر آية واحدة كل يوم، اقرأها ببطء، وفكّر: ماذا تقول لي اليوم؟ وما الذي سأغيّره بسببها؟'),
  Challenge('listen', 'القرآن', 'استمع لسورة كاملة', '🎧', 7, 'أيام',
      'استمع كل يوم لسورة كاملة بإنصات، بلا شيء آخر معها. جرّب قرّاءنا السودانيين من تبويب القرآن.'),
  // القرآن
  Challenge('wird', 'القرآن', 'وِرد يومي من القرآن', '📖', 30, 'يوماً',
      'اقرأ كل يوم ولو صفحة. يُسجَّل تلقائياً حين تضغط «قرأت وردي» في آخر السورة.'),
  Challenge('kahf', 'القرآن', 'سورة الكهف يوم الجمعة', '🕋', 4, 'جُمَع',
      'اقرأ سورة الكهف كل جمعة، من مغرب الخميس إلى مغرب الجمعة. تُسجَّل حين تكملها من المصحف.',
      when: _friday),
  Challenge('mulk', 'القرآن', 'سورة الملك قبل النوم', '🌌', 7, 'ليالٍ',
      'اقرأ سورة الملك كل ليلة قبل أن تنام، ثلاثون آية فقط. تُسجَّل حين تكملها من المصحف.'),
  Challenge('hifz', 'القرآن', 'احفظ آية كل يوم', '🧠', 30, 'يوماً',
      'آية واحدة جديدة كل يوم من قسم «احفظ»، مع مراجعة ما حفظت. القليل الدائم يصنع الحافظ.'),
  Challenge('kalimatan', 'الذكر', 'كلمتان خفيفتان', '⚖️', 7, 'أيام',
      'قل مئة مرة: سبحان الله وبحمده، سبحان الله العظيم. خفيفتان على لسانك، وثقيلتان في ميزانك.',
      zikr: 'سبحان الله وبحمده، سبحان الله العظيم'),
  Challenge('baqiyat', 'الذكر', 'الباقيات الصالحات', '🌳', 7, 'أيام',
      'قل مئة مرة: سبحان الله، والحمد لله، ولا إله إلا الله، والله أكبر.',
      zikr: 'سبحان الله، والحمد لله، ولا إله إلا الله، والله أكبر'),
  Challenge('yunus', 'الذكر', 'دعاء ذي النون', '🐋', 7, 'أيام',
      'في الضيق والهمّ والرجاء، قل مئة مرة: لا إله إلا أنت سبحانك إني كنت من الظالمين.',
      zikr: 'لا إله إلا أنت سبحانك إني كنت من الظالمين'),
  Challenge('wudu_sleep', 'الذكر', 'نَم على وضوء', '💧', 7, 'ليالٍ',
      'قبل النوم توضّأ، ونَم على شقّك الأيمن، واقرأ أذكار النوم. نوم على طهارة وذكر.'),
  // الذكر
  Challenge('azkar', 'الذكر', 'أذكار الصباح والمساء', '📿', 7, 'أيام',
      'أذكار الصباح بعد الفجر، وأذكار المساء بعد العصر. تُسجَّل حين تكملها من قسم الأذكار.',
      logs: ['azkar_m', 'azkar_e']),
  Challenge('sleep', 'الذكر', 'أذكار النوم', '🛏️', 7, 'ليالٍ',
      'اقرأ أذكار النوم كل ليلة وأنت على فراشك. تُسجَّل حين تكملها من قسم الأذكار.',
      logs: ['azkar_s']),
  Challenge('tasbeeh', 'الذكر', 'التسبيح بعد الصلاة', '💫', 7, 'أيام',
      'بعد الصلاة: سبحان الله ٣٣، والحمد لله ٣٣، والله أكبر ٣٣، ثم تمام المئة. يُسجَّل من المسبحة.'),
  Challenge('istighfar', 'الذكر', 'الاستغفار ١٠٠ مرة', '🌿', 7, 'أيام',
      'قل «أستغفر الله» مئة مرة في يومك، على العدّاد هنا أو متفرّقة في يومك.',
      zikr: 'أستغفر الله'),
  Challenge('salawat', 'الذكر', 'الصلاة على النبي ﷺ', '💚', 7, 'أيام',
      'صلِّ على النبي ﷺ مئة مرة في يومك، وأكثِر منها يوم الجمعة.',
      zikr: 'اللهم صلِّ وسلّم على نبينا محمد'),
  Challenge('hawqala', 'الذكر', 'لا حول ولا قوة إلا بالله', '🔑', 7, 'أيام',
      'كلمة خفيفة تقولها عند كل همّ وكل عمل. قلها مئة مرة في يومك.',
      zikr: 'لا حول ولا قوة إلا بالله'),
  Challenge('subhan', 'الذكر', 'سبحان الله وبحمده', '🌸', 7, 'أيام',
      'قلها مئة مرة في يومك، في الطريق أو في انتظار شيء. دقيقتان فقط.',
      zikr: 'سبحان الله وبحمده'),
  Challenge('tahlil', 'الذكر', 'التهليل ١٠٠ مرة', '☝️', 7, 'أيام',
      'قل مئة مرة: لا إله إلا الله وحده لا شريك له، له الملك وله الحمد، وهو على كل شيء قدير.',
      zikr: 'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد، وهو على كل شيء قدير'),
  // الصيام
  Challenge('fast', 'الصيام', 'صيام الاثنين والخميس', '🌙', 8, 'أيام',
      'صُم يومي الاثنين والخميس. نذكّرك في الليلة التي قبلها لتتسحّر.',
      when: _monThu),
  Challenge('bidh', 'الصيام', 'صيام الأيام البيض', '🌕', 6, 'أيام',
      'صُم الأيام ١٣ و١٤ و١٥ من كل شهر هجري، حين يكتمل القمر. شهران متتاليان يكملان التحدي.',
      when: _whiteDay),
  Challenge('nophone', 'اللسان والأخلاق', 'ساعتان بلا سوشيال ميديا', '📵', 7, 'مرات',
      'ابدأ المؤقّت واترك المنصات ساعتين: لا تمرير ولا مقاطع. اقضها مع أهلك أو في قراءة أو ذكر.',
      hours: 2),
  Challenge('eyes', 'اللسان والأخلاق', 'غُضّ بصرك', '👁️', 7, 'أيام',
      'يوم كامل تحفظ فيه عينيك عمّا لا يحلّ، في الشارع وعلى الشاشة. وإن وقعت نظرة فاصرف بصرك فوراً.'),
  Challenge('kindword', 'اللسان والأخلاق', 'كلمة طيبة كل يوم', '🌷', 7, 'أيام',
      'قل كلمة طيبة لثلاثة أشخاص: شكر، أو مدح صادق، أو تشجيع، أو دعاء في وجههم.'),
  // اللسان والأخلاق
  Challenge('tongue', 'اللسان والأخلاق', '٤ ساعات بلا كلمة سيئة', '🤐', 7, 'مرات',
      'ابدأ المؤقّت والتزم أربع ساعات: لا شتيمة، لا سبّ للدين، لا كلمة جارحة. وحين ينتهي نسألك: هل التزمت؟',
      hours: 4),
  Challenge('noswear', 'اللسان والأخلاق', 'يوم بلا سبّ ولا لعن', '🚫', 7, 'أيام',
      'يوم كامل لا تسبّ فيه أحداً ولا تلعن، حتى في الزحمة والغضب والمزاح.'),
  Challenge('gossip', 'اللسان والأخلاق', 'يوم بلا غيبة ولا نميمة', '🙊', 7, 'أيام',
      'لا تذكر غائباً بما يكره، ولا تنقل كلاماً بين الناس. وإن بدأ أحد الغيبة فغيِّر الموضوع بلطف.'),
  Challenge('patience', 'اللسان والأخلاق', '٣ ساعات بلا شكوى', '⏳', 7, 'مرات',
      'ابدأ المؤقّت ولا تتذمّر ثلاث ساعات: لا من الحر ولا من الزحمة ولا من الناس. قل «الحمد لله» مكان الشكوى.',
      hours: 3),
  Challenge('anger', 'اللسان والأخلاق', 'يوم بلا غضب', '🧊', 7, 'أيام',
      'إن غضبت فاسكت، وتوضّأ، وغيِّر جلستك. يوم كامل بلا صراخ ولا كلمة تندم عليها.'),
  Challenge('truth', 'اللسان والأخلاق', 'يوم بلا كذبة', '✅', 7, 'أيام',
      'يوم كامل لا تكذب فيه أبداً، ولا حتى كذبة صغيرة أو في المزاح.'),
  Challenge('smile', 'اللسان والأخلاق', 'ابتسم وسلّم', '😊', 7, 'أيام',
      'ابتسم في وجه من تقابله، وابدأ بالسلام على ثلاثة أشخاص على الأقل اليوم.'),
  Challenge('harm', 'اللسان والأخلاق', 'أمِط الأذى عن الطريق', '🧹', 7, 'أيام',
      'أزِل من الطريق ما يؤذي الناس: حجراً أو شوكة أو زجاجاً أو قمامة. عمل صغير وأجره عظيم.'),
  // الأسرة والناس
  Challenge('parents', 'الأسرة والناس', 'برّ الوالدين', '👨‍👩‍👧', 7, 'أيام',
      'كل يوم شيء لوالديك: اتصال، أو زيارة، أو خدمة، أو دعاء لهما إن كانا قد رحلا.'),
  Challenge('rahim', 'الأسرة والناس', 'صِل رحمك', '📞', 7, 'أيام',
      'اتصل كل يوم بقريب لم تكلّمه من مدة: عمّ أو خال أو عمّة أو خالة أو ابن عم. سلّم واسأل عن حاله.'),
  Challenge('sadaqa', 'الأسرة والناس', 'صدقة ولو قليلة', '🤝', 7, 'أيام',
      'تصدّق كل يوم ولو بالقليل: مال، أو طعام، أو شربة ماء، أو مساعدة لمحتاج.'),
  Challenge('duaothers', 'الأسرة والناس', 'ادعُ لثلاثة بظهر الغيب', '💌', 7, 'أيام',
      'ادعُ كل يوم لثلاثة أشخاص بأسمائهم دون أن يعلموا: صديق، وقريب، ومريض أو محتاج.'),
  Challenge('gratitude', 'الأسرة والناس', 'عُدّ ثلاث نعم', '🌾', 7, 'أيام',
      'قبل النوم تذكّر ثلاث نعم من يومك، وقل عن كل واحدة: الحمد لله.'),
  Challenge('forgive', 'الأسرة والناس', 'سامِح أحداً', '🕊️', 7, 'أيام',
      'كل يوم سامِح شخصاً أساء إليك، ولو في سرّك، وادعُ له. وإن استطعت فابدأه بالسلام.'),
  Challenge('feed', 'الأسرة والناس', 'أطعِم طعاماً', '🍲', 7, 'أيام',
      'أطعم أحداً كل يوم: صحن لجارك، أو وجبة لمحتاج، أو ضيافة لزائر، أو طعام للطير والحيوان.'),
  Challenge('neighbor', 'الأسرة والناس', 'أحسِن إلى جارك', '🏡', 7, 'أيام',
      'كل يوم شيء لجارك: سلام، أو سؤال عن حاله، أو هدية صغيرة، أو مساعدة.'),
  Challenge('secret', 'الأسرة والناس', 'عمل في السرّ', '🤫', 7, 'أيام',
      'عمل خير واحد كل يوم لا يعلمه أحد غير الله: صدقة خفية، أو دعاء، أو مساعدة بلا اسم.'),
];

Challenge challengeById(String id) => challenges.firstWhere((c) => c.id == id);

/// Consecutive counted days ending at the latest counted day.
/// Today not done yet does not break the streak: the user still has today.
int streakOf(Set<String> done, DateTime now, bool Function(DateTime) counts) {
  var d = DateTime(now.year, now.month, now.day);
  DateTime prev(DateTime x) {
    do {
      x = DateTime(x.year, x.month, x.day - 1);
    } while (!counts(x));
    return x;
  }

  if (!counts(d)) d = prev(d);
  if (!done.contains(dayKey(d))) d = prev(d);
  var n = 0;
  while (done.contains(dayKey(d))) {
    n++;
    d = prev(d);
  }
  return n;
}

/// Records [best] and returns the challenges whose target was just reached.
List<Challenge> newlyCompleted() {
  final out = <Challenge>[];
  for (final c in challenges) {
    final s = c.streak();
    if (s > c.best) prefs.setInt('best_${c.id}', s);
    final key = 'badge_${c.id}';
    if (s >= c.target && !(prefs.getBool(key) ?? false)) {
      prefs.setBool(key, true);
      prefs.setString('badge_day_${c.id}', dayKey(DateTime.now()));
      out.add(c);
    }
  }
  return out;
}

bool hasBadge(Challenge c) => prefs.getBool('badge_${c.id}') ?? false;
DateTime? badgeDay(Challenge c) {
  final s = prefs.getString('badge_day_${c.id}');
  return s == null ? null : parseDay(s);
}
