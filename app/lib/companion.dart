import 'challenges.dart';
import 'hifz.dart';
import 'messages.dart' show g;
import 'prayer.dart';
import 'store.dart';

/// "رفيقك": picks the one most useful thing to do right now, on the phone, from the time, prayers,
/// unfinished azkar, review due and running challenges. Rules, not a model: instant and offline.
class Suggestion {
  final String id, emoji, text, action;
  final Challenge? challenge;
  final int prayer;
  const Suggestion(this.id, this.emoji, this.text, this.action, {this.challenge, this.prayer = -1});
}

Suggestion suggest(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  bool did(String log) => S.log(log).contains(dayKey(today));
  final t = timesFor(today);
  final h = now.hour;

  // Just after a prayer time and not logged yet.
  for (var i = 4; i >= 0; i--) {
    final since = now.difference(t.prayers[i]);
    if (!since.isNegative && since.inMinutes < 40 && !did('p$i')) {
      return Suggestion('prayed', '🕌', '${g('صلّيت', 'صلّيتي')} ${prayerName(i)}؟ ${g('سجّلها', 'سجّليها')} لتحدّي الصلاة', 'صلّيت ✓', prayer: i);
    }
  }
  for (final c in challenges.where((c) => c.timerEnd != null)) {
    final left = c.timerEnd!.difference(now);
    return Suggestion('challenge', c.emoji, left.isNegative ? 'انتهى مؤقّت «${c.title}»، ${g('التزمت', 'التزمتي')}؟' : '«${c.title}» شغّال، فاضل ${left.inHours} س و${left.inMinutes % 60} د. اثبت 💪', 'افتح', challenge: c);
  }
  final due = Hifz.due(now).length;
  if (due > 0) return Suggestion('review', '🧠', 'عندك $due ${due == 1 ? 'آية' : 'آيات'} للمراجعة، دقيقتين وتثبت', 'راجع');
  if (now.isAfter(t.prayers[0]) && h < 11 && !did('azkar_m')) return Suggestion('azkar', '☀️', 'أذكار الصباح لسه ما ${g('قريتها', 'قريتيها')}', 'اقرأ');
  if (now.isAfter(t.prayers[2]) && now.isBefore(t.prayers[4]) && !did('azkar_e')) return Suggestion('azkar', '🌇', 'وقت أذكار المساء', 'اقرأ');
  if (now.weekday == DateTime.friday && !did('kahf')) return Suggestion('kahf', '🕋', 'اليوم جمعة، سورة الكهف ${g('مستنياك', 'مستنياكي')}', 'اقرأ');
  if (h >= 21 && !did('azkar_s')) return Suggestion('azkar', '🌌', 'قبل النوم: أذكار النوم وسورة الملك', 'اقرأ');
  if ((now.weekday == DateTime.sunday || now.weekday == DateTime.wednesday) && h >= 17) {
    return Suggestion('fast', '🌙', 'بكرة ${now.weekday == DateTime.sunday ? 'الاثنين' : 'الخميس'}، رأيك ${g('تصوم', 'تصومي')}؟', 'التحدي', challenge: challengeById('fast'));
  }
  final running = challenges.where((c) => !hasBadge(c) && c.streak() > 0 && c.counts(today) && !c.doneOn(today)).toList()
    ..sort((a, b) => b.streak().compareTo(a.streak()));
  if (running.isNotEmpty) {
    final c = running.first;
    return Suggestion('challenge', c.emoji, '${g('إنت', 'إنتِ')} في اليوم ${c.streak() + 1} من «${c.title}»، لا ${g('تكسر', 'تكسري')} السلسلة', 'أكمل', challenge: c);
  }
  final zikr = challengeById('istighfar');
  if (zikr.todayCount < zikr.count) return Suggestion('challenge', '🌿', 'الاستغفار اليوم: ${zikr.todayCount} من ${zikr.count}', 'استغفر', challenge: zikr);
  final fresh = challenges.where((c) => c.streak() == 0 && !hasBadge(c)).toList();
  final c = fresh.isEmpty ? challenges.first : fresh[now.day % fresh.length];
  return Suggestion('challenge', c.emoji, 'تحدّي اليوم: «${c.title}». ${g('جاهز', 'جاهزة')}؟', 'ابدأ', challenge: c);
}
