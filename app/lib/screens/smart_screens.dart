import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../art.dart';
import '../challenges.dart';
import '../data.dart';
import '../insights.dart';
import '../messages.dart';
import '../notify.dart';
import '../prayer.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'azkar_screen.dart';
import 'challenges_screen.dart';
import 'quran_screen.dart';

/// Verses for (sura, from, to), read from the mushaf.
String ayatText(List<Sura> q, (int, int, int) r) => q[r.$1 - 1].ayat.sublist(r.$2 - 1, r.$3).join(' ');
String ayatRef(List<Sura> q, (int, int, int) r) => 'سورة ${q[r.$1 - 1].name} ${r.$2 == r.$3 ? r.$2 : '${r.$2}-${r.$3}'}';

class _AyaBox extends StatelessWidget {
  final List<Sura> q;
  final (int, int, int) r;
  const _AyaBox(this.q, this.r);
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.gold, width: 1.2)),
        child: Column(children: [
          Text(ayatText(q, r), textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'hafs', fontSize: 22, height: 2, color: C.ink)),
          Text(ayatRef(q, r), style: const TextStyle(color: C.goldDeep, fontSize: 12)),
        ]),
      );
}

// ---------------------------------------------------------------- كيف حالك؟

class MoodScreen extends StatelessWidget {
  const MoodScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('كيف حالك؟')),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
          Text('${S.name.isEmpty ? '' : '${S.name}، '}${g('قول', 'قولي')} لي كيف ${g('حاسّ', 'حاسّة')} الآن، ونجيب لك من القرآن والأذكار ما يناسبك',
              textAlign: TextAlign.center, style: const TextStyle(color: C.muted, height: 1.7)),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.2,
            children: [
              for (final (i, m) in moods.indexed)
                Panel(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MoodPage(m))),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(children: [
                    Text(m.emoji, style: const TextStyle(fontSize: 28)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(m.label, style: const TextStyle(fontWeight: FontWeight.bold, height: 1.3))),
                  ]),
                ).animate(delay: (50 * i).ms).fadeIn(duration: 350.ms).scale(begin: const Offset(.9, .9)),
            ],
          ),
        ]),
      );
}

class MoodPage extends StatelessWidget {
  final Mood m;
  const MoodPage(this.m, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${m.emoji}  ${m.label}')),
        body: FutureBuilder(
          future: Future.wait([quran('hafs'), azkar()]),
          builder: (_, s) {
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final q = s.data![0] as List<Sura>;
            final groups = {for (final g in s.data![1] as List<ZikrGroup>) g.title: g};
            final c = m.challenge == null ? null : challengeById(m.challenge!);
            return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
              Text(m.word, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Amiri', fontSize: 20, height: 1.7)),
              const SizedBox(height: 12),
              for (final (i, r) in m.ayat.indexed) _AyaBox(q, r).animate(delay: (120 * i).ms).fadeIn(duration: 450.ms).slideY(begin: .1),
              const SizedBox(height: 6),
              for (final t in m.duas)
                if (groups[t] != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Panel(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ZikrPage(groups[t]!))),
                      child: Row(children: [
                        const GoldTile(gLantern, size: 40),
                        const SizedBox(width: 12),
                        Expanded(child: Text(t, style: const TextStyle(fontSize: 16))),
                        const Icon(Icons.chevron_left_rounded, color: C.muted),
                      ]),
                    ),
                  ),
              if (c != null) ...[
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChallengePage(c))),
                  icon: Text(c.emoji),
                  label: Text(c.zikr != null ? 'ابدأ عدّاد: ${c.title}' : 'تحدّي: ${c.title}'),
                ),
              ],
            ]);
          },
        ),
      );
}

// ---------------------------------------------------------------- ختمتي

class KhatmaScreen extends StatefulWidget {
  const KhatmaScreen({super.key});
  @override
  State<KhatmaScreen> createState() => _KhatmaScreenState();
}

class _KhatmaScreenState extends State<KhatmaScreen> {
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('ختمتي')),
        body: FutureBuilder(
          future: quran(S.riwaya),
          builder: (_, s) {
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final q = s.data!;
            final days = Khatma.days;
            if (days == 0 || Khatma.done >= days) return _choose(days > 0);
            final plan = khatmaPlan(q, days);
            final ((fs, fa), (ts, ta)) = plan[Khatma.done];
            final pct = Khatma.done / days;
            return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
              Center(
                child: SizedBox(
                  width: 170,
                  height: 170,
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox.expand(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: pct),
                        duration: const Duration(milliseconds: 1200),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) => CircularProgressIndicator(value: v, strokeWidth: 9, color: C.gold, backgroundColor: C.card, strokeCap: StrokeCap.round),
                      ),
                    ),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('${(pct * 100).round()}٪', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: C.gold)),
                      Text('اليوم ${Khatma.done + 1} من $days', style: const TextStyle(color: C.muted)),
                    ]),
                  ]),
                ),
              ),
              const SizedBox(height: 18),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('وِرد اليوم', style: TextStyle(color: C.gold, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('من سورة ${q[fs - 1].name} آية $fa\nإلى سورة ${q[ts - 1].name} آية $ta', style: const TextStyle(fontFamily: 'Amiri', fontSize: 20, height: 1.7)),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: OutlinedButton.icon(onPressed: () => openSura(context, fs, listen: false), icon: const Icon(Icons.menu_book_rounded), label: const Text('اقرأ'))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          await Khatma.next();
                          final done = newlyCompleted();
                          setState(() {});
                          if (done.isNotEmpty && context.mounted) celebrate(context, done.first);
                        },
                        child: const Text('قرأته ✓'),
                      ),
                    ),
                  ]),
                ]),
              ),
              const SizedBox(height: 12),
              Text('أتممت ${Khatma.finished} ختمة مع يبقى', textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
              TextButton(onPressed: () async {
                await Khatma.stop();
                setState(() {});
              }, child: const Text('إلغاء الخطة', style: TextStyle(color: C.muted))),
            ]);
          },
        ),
      );

  Widget _choose(bool finished) => ListView(padding: const EdgeInsets.all(16), children: [
        if (finished) const Text('🎉 ما شاء الله! أتممت الختمة، تقبّل الله منك', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Amiri', fontSize: 24, color: C.gold)),
        const SizedBox(height: 8),
        const Text('في كم يوم تريد أن تختم القرآن؟ نقسّمه لك بالتساوي، ونعطيك ورد كل يوم.', textAlign: TextAlign.center, style: TextStyle(color: C.muted, height: 1.7)),
        const SizedBox(height: 16),
        for (final (d, label) in const [(7, 'أسبوع: نحو 4 أجزاء يومياً'), (15, 'نصف شهر: جزءان يومياً'), (30, 'شهر: جزء يومياً'), (60, 'شهران: نصف جزء يومياً'), (90, 'ثلاثة أشهر: ثلث جزء يومياً')])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              onTap: () async {
                await Khatma.start(d);
                setState(() {});
              },
              child: Row(children: [
                Text('$d', style: const TextStyle(fontFamily: 'Amiri', fontSize: 30, fontWeight: FontWeight.bold, color: C.gold)),
                const SizedBox(width: 14),
                Expanded(child: Text('يوماً · $label')),
                const Icon(Icons.chevron_left_rounded, color: C.muted),
              ]),
            ),
          ),
      ]);
}

// ---------------------------------------------------------------- تقرير أسبوعك

class WeekScreen extends StatefulWidget {
  const WeekScreen({super.key});
  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends State<WeekScreen> {
  @override
  Widget build(BuildContext context) {
    final w = weekOf(DateTime.now());
    final weak = w.weakest;
    return Scaffold(
      appBar: AppBar(title: const Text('تقرير أسبوعك')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: w.score.toDouble()),
            duration: const Duration(milliseconds: 1400),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => Column(children: [
              Text('${v.round()}', style: const TextStyle(fontFamily: 'Amiri', fontSize: 72, fontWeight: FontWeight.bold, color: C.gold, height: 1.1)),
              const Text('نقاط أسبوعك من 100', style: TextStyle(color: C.muted)),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('الصلوات المسجّلة في 7 أيام', style: TextStyle(color: C.gold, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            SizedBox(
              height: 130,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (var i = 0; i < 5; i++)
                  Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Text('${w.prayers[i]}', style: const TextStyle(fontSize: 12)),
                      const SizedBox(height: 4),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: w.prayers[i] / 7),
                        duration: Duration(milliseconds: 700 + 120 * i),
                        curve: Curves.easeOutBack,
                        builder: (_, v, __) => Container(
                          width: 26,
                          height: 4 + 86 * v.clamp(0, 1.1),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: i == weak ? [C.card, C.muted] : [C.goldDeep, C.gold]),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(prayerNames[i], style: const TextStyle(color: C.muted, fontSize: 12)),
                    ]),
                  ),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          _stat('${w.azkar}/7', 'أذكار الصباح والمساء'),
          const SizedBox(width: 10),
          _stat('${w.wird}/7', 'وِرد القرآن'),
          const SizedBox(width: 10),
          _stat('${w.dhikrDays}/7', 'أيام الذكر'),
        ]),
        const SizedBox(height: 12),
        Panel(
          color: C.cardHi,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [Icon(Icons.auto_awesome_rounded, color: C.gold, size: 18), SizedBox(width: 6), Text('ملاحظة رفيقك', style: TextStyle(color: C.gold, fontWeight: FontWeight.bold))]),
            const SizedBox(height: 8),
            Text(_advice(w), style: const TextStyle(height: 1.7)),
            if (w.prayers[weak] < 6 && !S.alarmOn(weak)) ...[
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () async {
                  await S.setAlarmOn(weak, true);
                  await askFullScreenPermission();
                  await scheduleAll();
                  setState(() {});
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فعّلنا منبّه ${prayerName(weak)} ⏰')));
                },
                icon: const Icon(Icons.alarm_add_rounded),
                label: Text('فعّل منبّه ${prayerName(weak)}'),
              ),
            ],
          ]),
        ),
      ]),
    );
  }

  Widget _stat(String n, String label) => Expanded(
        child: Panel(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(children: [
            Text(n, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: C.gold)),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 11)),
          ]),
        ),
      );

  String _advice(Week w) {
    final n = S.name.isEmpty ? '' : '${S.name}، ';
    if (w.prayerTotal == 0) return '$nما سجّلت صلوات هذا الأسبوع. اضغط «صلّيت ✓» في إشعار كل صلاة، ونبني معاً تقريراً يفرّحك.';
    final weak = prayerName(w.weakest);
    final best = w.best == null ? '' : ' وأحسن سلسلة عندك «${w.best!.title}» ${w.bestStreak} أيام، ما شاء الله.';
    if (w.prayerTotal >= 33) return '$nأسبوع ممتاز في الصلاة 🌟$best ${g('حافظ', 'حافظي')} عليه، وجرّب تزيد الوِرد.';
    return '$n$weak أكثر صلاة فاتك تسجيلها هذا الأسبوع (${w.prayers[w.weakest]} من 7).$best منبّه بصوت «حيّ على الصلاة» ممكن يساعدك.';
  }
}
