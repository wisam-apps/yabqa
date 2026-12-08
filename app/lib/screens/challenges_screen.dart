import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../challenges.dart';
import '../data.dart';
import '../messages.dart';
import '../notify.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'certificate.dart';

/// A challenge was just finished: open its certificate with confetti.
void celebrate(BuildContext context, Challenge c) {
  HapticFeedback.heavyImpact();
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => CertificatePage(c, confetti: true)));
}

/// Marks or unmarks [log] on [day], then celebrates a finished challenge or comforts a broken streak.
Future<void> toggleLog(BuildContext context, String log, DateTime day, {bool? on}) async {
  final was = S.log(log).contains(dayKey(day));
  final before = {for (final c in challenges) c.id: c.streak()};
  await S.mark(log, day, on ?? !was);
  final prayer = RegExp(r'^p([0-4])$').firstMatch(log);
  if (prayer != null && dayKey(day) == dayKey(DateTime.now())) cancelCheckin(int.parse(prayer[1]!));
  final done = newlyCompleted();
  if (!context.mounted) return;
  if (done.isNotEmpty) return celebrate(context, done.first);
  if (challenges.any((c) => (before[c.id] ?? 0) > 1 && c.streak() == 0)) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(brokenStreak())));
  }
}

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});
  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  Future<void> open(Challenge c) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChallengePage(c)));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final streaks = {for (final c in challenges) c.id: c.streak()};
    final active = streaks.values.where((s) => s > 0).length;
    final badges = challenges.where(hasBadge).length;
    var i = 0;
    return Scaffold(
      appBar: AppBar(title: const Text('تحدياتي')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        Panel(
          child: Row(children: [
            _Stat('$active', 'تحدٍّ جارٍ'),
            _Stat('$badges', 'شهادة'),
            _Stat('${challenges.length}', 'تحدّياً'),
          ]),
        ).animate().fadeIn(duration: 400.ms).slideY(begin: .1),
        const SizedBox(height: 6),
        const Text('اختر تحدياً واقرأ لماذا هو مهم، ثم ابدأ. التسجيل أمانة بينك وبين الله 🤍', style: TextStyle(color: C.muted, height: 1.6)),
        for (final (cat, emoji) in categories) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
            child: Text('$emoji  $cat', style: const TextStyle(fontFamily: 'Amiri', fontSize: 21, fontWeight: FontWeight.bold, color: C.gold)),
          ),
          for (final c in challenges.where((c) => c.cat == cat))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _Tile(c, streaks[c.id]!, () => open(c)).animate(delay: (40 * i++).clamp(0, 600).ms).fadeIn(duration: 350.ms).slideX(begin: .06),
            ),
        ],
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  final String n, label;
  const _Stat(this.n, this.label);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Text(n, style: const TextStyle(fontFamily: 'Amiri', fontSize: 28, fontWeight: FontWeight.bold, color: C.gold, height: 1.2)),
          Text(label, style: const TextStyle(color: C.muted, fontSize: 13)),
        ]),
      );
}

class _Tile extends StatelessWidget {
  final Challenge c;
  final int streak;
  final VoidCallback onTap;
  const _Tile(this.c, this.streak, this.onTap);

  @override
  Widget build(BuildContext context) => Panel(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          ProgressMedal(c.emoji, (streak / c.target).clamp(0, 1).toDouble(), size: 54),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(
                hasBadge(c) ? 'حصلت على الشهادة ✓' : streak > 0 ? '$streak من ${c.target} ${c.unit}' : _kind(c),
                style: TextStyle(color: hasBadge(c) ? C.gold : C.muted, fontSize: 13),
              ),
            ]),
          ),
          Icon(hasBadge(c) ? Icons.workspace_premium_rounded : Icons.chevron_left_rounded, color: hasBadge(c) ? C.gold : C.muted),
        ]),
      );

  String _kind(Challenge c) => c.zikr != null
      ? 'عدّاد ${c.count} مرة يومياً'
      : c.hours > 0
          ? 'مؤقّت ${c.hours} ساعات'
          : '${c.target} ${c.unit} متتالية';
}

/// The challenge emoji in a ring that fills with progress.
class ProgressMedal extends StatelessWidget {
  final String emoji;
  final double value;
  final double size;
  const ProgressMedal(this.emoji, this.value, {super.key, this.size = 56});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => CustomPaint(
          painter: _Ring(v),
          child: SizedBox(width: size, height: size, child: Center(child: Text(emoji, style: TextStyle(fontSize: size * .42)))),
        ),
      );
}

class _Ring extends CustomPainter {
  final double v;
  _Ring(this.v);
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero), r = s.width / 2 - 3;
    canvas.drawCircle(c, r + 3, Paint()..shader = const RadialGradient(colors: [C.cardHi, C.bgTop]).createShader(Rect.fromCircle(center: c, radius: r)));
    canvas.drawCircle(c, r, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = C.bg);
    if (v > 0) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), -pi / 2, 2 * pi * v, false,
          Paint()..style = PaintingStyle.stroke..strokeWidth = 3.5..strokeCap = StrokeCap.round..color = C.gold);
    }
  }

  @override
  bool shouldRepaint(_Ring o) => o.v != v;
}

/// One challenge: why (verse or hadith from the books), what to do, progress, and how to log it.
class ChallengePage extends StatefulWidget {
  final Challenge c;
  const ChallengePage(this.c, {super.key});
  @override
  State<ChallengePage> createState() => _ChallengePageState();
}

class _ChallengePageState extends State<ChallengePage> {
  Timer? _tick;
  Challenge get c => widget.c;

  @override
  void initState() {
    super.initState();
    if (c.hours > 0) _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _toggle(String log, DateTime day, {bool? on}) async {
    await toggleLog(context, log, day, on: on);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final streak = c.streak();
    return Scaffold(
      appBar: AppBar(title: Text(c.cat)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
        Center(child: ProgressMedal(c.emoji, (streak / c.target).clamp(0, 1).toDouble(), size: 110)).animate().scale(begin: const Offset(.8, .8), duration: 500.ms, curve: Curves.easeOutBack),
        const SizedBox(height: 12),
        Text(c.title, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Amiri', fontSize: 28, fontWeight: FontWeight.bold)),
        Text('$streak من ${c.target} ${c.unit}  ·  أفضل سلسلة: ${c.best}', textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
        const SizedBox(height: 18),
        _why().animate().fadeIn(delay: 150.ms, duration: 500.ms).slideY(begin: .08),
        const SizedBox(height: 12),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('ما المطلوب؟', style: TextStyle(color: C.gold, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(c.how, style: const TextStyle(height: 1.7, fontSize: 15)),
          ]),
        ).animate().fadeIn(delay: 250.ms, duration: 500.ms).slideY(begin: .08),
        const SizedBox(height: 12),
        (c.zikr != null ? ZikrCounter(c, onDone: () => setState(() {})) : c.hours > 0 ? _timer() : _checkIns())
            .animate()
            .fadeIn(delay: 350.ms, duration: 500.ms),
        const SizedBox(height: 12),
        _lastDays(),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CertificatePage(c, preview: !hasBadge(c)))),
          icon: const Icon(Icons.workspace_premium_rounded, color: C.gold),
          label: Text(hasBadge(c) ? 'شهادتك' : 'شكل الشهادة'),
          style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(14), side: BorderSide(color: C.gold.withValues(alpha: .5))),
        ),
      ]),
    );
  }

  Widget _why() => FutureBuilder(
        future: motivations(),
        builder: (_, s) {
          final m = s.data?[c.id];
          if (m == null) return const SizedBox(height: 80);
          return Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [C.cardHi, C.card]),
              border: Border.all(color: C.gold.withValues(alpha: .35)),
            ),
            child: Column(children: [
              Text(m.quran ? 'قال الله تعالى' : 'قال رسول الله ﷺ', style: const TextStyle(color: C.gold, fontSize: 13)),
              const SizedBox(height: 8),
              Text(m.quran ? '﴿${m.text}﴾' : '«${m.text}»', textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Amiri', fontSize: 21, height: 1.8)),
              const SizedBox(height: 6),
              Text(m.ref, style: const TextStyle(color: C.muted, fontSize: 12)),
            ]),
          );
        },
      );

  Widget _checkIns() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = [today, today.subtract(const Duration(days: 1))].where(c.counts).toList();
    if (days.isEmpty) return Panel(child: Text(_nextDayNote(), style: const TextStyle(color: C.muted, height: 1.6)));
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('سجّل', style: TextStyle(color: C.gold, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final log in c.logIds)
            for (final day in days)
              FilterChip(
                label: Text('${_label(log)}${day == today ? '' : ' (أمس)'}'),
                selected: S.log(log).contains(dayKey(day)),
                selectedColor: C.gold,
                checkmarkColor: C.ink,
                labelStyle: TextStyle(color: S.log(log).contains(dayKey(day)) ? C.ink : C.text),
                onSelected: (_) => _toggle(log, day),
              ),
        ]),
      ]),
    );
  }

  String _nextDayNote() => c.id == 'bidh'
      ? 'الأيام البيض هي ١٣ و١٤ و١٥ من الشهر الهجري. اليوم ${hijri(DateTime.now()).hDay} منه.'
      : 'هذا التحدي في أيام محددة، نذكّرك بها في وقتها.';

  Widget _timer() {
    final end = c.timerEnd;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (c.doneOn(today) && end == null) {
      return Panel(child: Row(children: [
        const Icon(Icons.check_circle_rounded, color: C.gold),
        const SizedBox(width: 10),
        const Expanded(child: Text('أنجزته اليوم، بارك الله فيك. عُد غداً.')),
      ]));
    }
    if (end == null) {
      return FilledButton.icon(
        onPressed: () async {
          await c.startTimer();
          await scheduleTimerEnd(c);
          setState(() {});
        },
        icon: const Icon(Icons.play_arrow_rounded),
        label: Text('ابدأ ${c.hours} ساعات الآن'),
      );
    }
    final left = end.difference(now);
    if (left.isNegative) {
      return Panel(
        child: Column(children: [
          Text('انتهت ${c.hours} ساعات. هل التزمت؟', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: FilledButton(
                onPressed: () async {
                  await c.stopTimer();
                  if (mounted) await _toggle(c.id, today, on: true);
                },
                child: const Text('نعم، الحمد لله'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  await c.stopTimer();
                  if (!mounted) return;
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(brokenStreak())));
                },
                child: const Text('لا، سأحاول مجدداً'),
              ),
            ),
          ]),
        ]),
      );
    }
    final total = Duration(hours: c.hours).inSeconds;
    String two(int n) => n.toString().padLeft(2, '0');
    return Panel(
      child: Column(children: [
        SizedBox(
          width: 150,
          height: 150,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox.expand(child: CircularProgressIndicator(value: 1 - left.inSeconds / total, strokeWidth: 6, color: C.gold, backgroundColor: C.bg)),
            Text('${left.inHours}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, fontFeatures: [FontFeature.tabularFigures()])),
          ]),
        ),
        const SizedBox(height: 10),
        const Text('اثبت، ونحن ننبّهك حين ينتهي الوقت 🤍', style: TextStyle(color: C.muted)),
        TextButton(
          onPressed: () async {
            await c.stopTimer();
            await cancelTimerEnd(c);
            setState(() {});
          },
          child: const Text('إلغاء المؤقّت', style: TextStyle(color: C.muted)),
        ),
      ]),
    );
  }

  /// The last 7 counted days as dots.
  Widget _lastDays() {
    final done = c.doneDays();
    final days = <DateTime>[];
    for (var d = DateTime.now(); days.length < 7; d = DateTime(d.year, d.month, d.day - 1)) {
      if (c.counts(d)) days.add(DateTime(d.year, d.month, d.day));
    }
    const wd = ['', 'اثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت', 'أحد'];
    return Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      for (final d in days.reversed)
        Column(children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done.contains(dayKey(d)) ? C.gold : Colors.transparent,
              border: Border.all(color: C.gold.withValues(alpha: .5)),
            ),
            child: done.contains(dayKey(d)) ? const Icon(Icons.check_rounded, size: 18, color: C.ink) : null,
          ),
          const SizedBox(height: 4),
          Text(wd[d.weekday], style: const TextStyle(color: C.muted, fontSize: 11)),
        ]),
    ]);
  }

  String _label(String log) => switch (log) {
        'p0' || 'p1' || 'p2' || 'p3' || 'p4' => 'صلّيت ${prayerNames[int.parse(log.substring(1))]}',
        'azkar_m' => 'أذكار الصباح',
        'azkar_e' => 'أذكار المساء',
        'azkar_s' => 'قرأت أذكار النوم',
        _ => 'أنجزته اليوم',
      };
}

/// Tap counter for a dhikr challenge: [Challenge.count] taps logs today.
class ZikrCounter extends StatefulWidget {
  final Challenge c;
  final VoidCallback? onDone;
  const ZikrCounter(this.c, {super.key, this.onDone});
  @override
  State<ZikrCounter> createState() => _ZikrCounterState();
}

class _ZikrCounterState extends State<ZikrCounter> {
  late int n = widget.c.todayCount;

  Future<void> tap() async {
    final c = widget.c;
    if (n >= c.count) return;
    setState(() => n++);
    await c.setTodayCount(n);
    if (n % 33 == 0 || n == c.count) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    if (n == c.count && mounted) {
      await toggleLog(context, c.id, DateTime.now(), on: true);
      widget.onDone?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c, full = n >= c.count;
    return Column(children: [
      GestureDetector(
        onTap: tap,
        child: AspectRatio(
          aspectRatio: 1.25,
          child: CustomPaint(
            painter: Beads((n * 33 / c.count).round(), 33),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(56),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(c.zikr!, textAlign: TextAlign.center, maxLines: 4, style: TextStyle(fontFamily: 'Amiri', fontSize: c.zikr!.length > 30 ? 15 : 20, height: 1.5)),
                  const SizedBox(height: 6),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w),
                    child: Text(full ? '✓' : '$n', key: ValueKey(n), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: C.gold)),
                  ),
                  Text('من ${c.count}', style: const TextStyle(color: C.muted, fontSize: 12)),
                ]),
              ),
            ),
          ),
        ),
      ),
      Text(full ? 'أتممت ورد اليوم، تقبّل الله ${g('منك', 'منكِ')} 🤍' : 'اضغط على الدائرة مع كل مرة', style: const TextStyle(color: C.muted)),
      if (n > 0 && !full)
        TextButton(
          onPressed: () async {
            setState(() => n = 0);
            await widget.c.setTodayCount(0);
          },
          child: const Text('تصفير', style: TextStyle(color: C.muted)),
        ),
    ]);
  }
}

/// The dhikr counters (istighfar, salawat, ...): each opens its challenge page with the counter.
class DhikrScreen extends StatefulWidget {
  const DhikrScreen({super.key});
  @override
  State<DhikrScreen> createState() => _DhikrScreenState();
}

class _DhikrScreenState extends State<DhikrScreen> {
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('عدّاد الأذكار')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          for (final (i, c) in challenges.where((c) => c.zikr != null).indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChallengePage(c))).then((_) => setState(() {})),
                child: Row(children: [
                  ProgressMedal(c.emoji, c.todayCount / c.count, size: 54),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.zikr!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Amiri', fontSize: 18, height: 1.4)),
                      Text('اليوم: ${c.todayCount} من ${c.count}', style: const TextStyle(color: C.muted, fontSize: 13)),
                    ]),
                  ),
                ]),
              ).animate(delay: (60 * i).ms).fadeIn(duration: 350.ms).slideX(begin: .06),
            ),
        ]),
      );
}
