import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hijri/hijri_calendar.dart';

import '../challenges.dart';
import '../companion.dart';
import '../insights.dart';
import '../seasons.dart';
import '../data.dart';
import '../main.dart';
import '../messages.dart';
import '../prayer.dart';
import '../art.dart';
import '../theme.dart';
import '../widgets.dart';
import 'challenges_screen.dart';
import 'azkar_screen.dart';
import 'hifz_screen.dart';
import 'smart_screens.dart';
import 'quran_screen.dart' show openSura;
import 'more_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Timer timer;
  final hello = greeting(DateTime.now());

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final (i, at) = nextPrayer(now);
    HijriCalendar.setLocal('ar');
    final h = hijri(now);
    final note = dayNote(now);
    final tip = suggest(now);
    final occasion = occasionOn(now);
    final active = challenges.where((c) => c.streak() > 0).toList();

    return ListView(padding: EdgeInsets.zero, children: [
      SizedBox(
        height: 360,
        child: Backdrop(
          'mosque',
          align: const Alignment(0, .25),
          fade: .5,
          dim: .1,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Logo(size: 30, latin: false),
                  const Spacer(),
                  Text('${h.toFormat('dd MMMM yyyy')} هـ', style: const TextStyle(color: C.muted)),
                ]),
                const SizedBox(height: 18),
                Text(hello, style: const TextStyle(fontFamily: 'Amiri', fontSize: 24, height: 1.5, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 10)]))
                    .animate()
                    .fadeIn(duration: 700.ms)
                    .slideX(begin: .08, curve: Curves.easeOutCubic),
              ]),
            ),
          ),
        ),
      ),
      Transform.translate(
        offset: const Offset(0, -40),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(children: [
            Panel(
              onTap: () => ShellState.of(context)?.go(2),
              color: C.cardHi,
              child: Row(children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('الصلاة القادمة', style: TextStyle(color: C.muted)),
                  Text(prayerName(i), style: const TextStyle(fontFamily: 'Amiri', fontSize: 30, fontWeight: FontWeight.bold, color: C.gold)),
                  Text(fmtTime(at)),
                ]),
                const Spacer(),
                Column(children: [
                  _Countdown(at, onDone: () => setState(() {})),
                  const Text('متبقي', style: TextStyle(color: C.muted)),
                ]),
              ]),
            ).animate().fadeIn(duration: 450.ms).slideY(begin: .2, curve: Curves.easeOutCubic).then().shimmer(duration: 1400.ms, color: C.gold.withValues(alpha: .18)),
            const SizedBox(height: 12),
            _companion(tip),
            // shown in its own card: over the photo it could not be read
            if (note != null && tip.id != 'fast') ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: C.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: C.gold.withValues(alpha: .5)),
                ),
                child: Text(note, style: const TextStyle(fontSize: 15, height: 1.5)),
              ).animate().fadeIn(duration: 500.ms),
            ],
            if (occasion != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(colors: [C.gold.withValues(alpha: .28), C.card]),
                  border: Border.all(color: C.gold.withValues(alpha: .6)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(occasion.title, style: const TextStyle(fontFamily: 'Amiri', fontSize: 22, fontWeight: FontWeight.bold, color: C.gold)),
                  Text(occasion.note, style: const TextStyle(height: 1.6)),
                ]),
              ).animate().fadeIn(duration: 600.ms).shimmer(delay: 600.ms, duration: 1800.ms, color: C.gold.withValues(alpha: .25)),
            ],
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 3,
              padding: EdgeInsets.zero, // otherwise it adds the status-bar inset as a gap
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.3,
              children: [
                _tile(gQuran, 'القرآن', () => ShellState.of(context)?.go(1)),
                _tile(gLantern, 'الأذكار', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AzkarScreen()))),
                _tile(gScroll, 'الأحاديث', () => openPage(context, 'hadith')),
                _tile(Glyph.icon(Icons.volunteer_activism_rounded), 'الأدعية', () => openPage(context, 'duas')),
                _tile(gBeads, 'المسبحة', () => openPage(context, 'tasbeeh')),
                _tile(gKaaba, 'القبلة', () => openPage(context, 'qibla')),
              ],
            ),
            const SizedBox(height: 14),
            Row(children: [
              _smart(const Glyph.icon(Icons.sentiment_satisfied_alt_rounded), 'كيف حالك؟', const MoodScreen()),
              const SizedBox(width: 10),
              _smart(gQuran, 'ختمتي', const KhatmaScreen()),
              const SizedBox(width: 10),
              _smart(const Glyph.icon(Icons.insights_rounded), 'تقرير أسبوعك', const WeekScreen()),
            ]),
            const SizedBox(height: 14),
            FutureBuilder(
              future: quran('hafs'),
              builder: (_, s) {
                if (!s.hasData) return const SizedBox();
                final r = ayaOfDay(now);
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [C.cardHi, C.bgTop]),
                    border: Border.all(color: C.gold.withValues(alpha: .4)),
                  ),
                  child: Column(children: [
                    const Text('آية اليوم', style: TextStyle(color: C.gold, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(ayatText(s.data!, r), textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'hafs', fontSize: 22, height: 2)),
                    Text(ayatRef(s.data!, r), style: const TextStyle(color: C.muted, fontSize: 12)),
                  ]),
                );
              },
            ),
            const SizedBox(height: 14),
            Panel(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChallengesScreen())).then((_) => setState(() {})),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [Icon(Icons.emoji_events, color: C.gold), SizedBox(width: 8), Text('تحدياتي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), Spacer(), Icon(Icons.chevron_left, color: C.muted)]),
                const SizedBox(height: 8),
                if (active.isEmpty)
                  const Text('ابدأ تحدي الفجر: 14 يوماً متتالية 🌅', style: TextStyle(color: C.muted))
                else
                  for (final c in active)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        Text(c.emoji),
                        const SizedBox(width: 8),
                        Expanded(child: Text(c.title)),
                        Text('${c.streak()} / ${c.target}', style: const TextStyle(color: C.gold, fontWeight: FontWeight.bold)),
                      ]),
                    ),
              ]),
            ),
            const SizedBox(height: 14),
            FutureBuilder(
              future: azkar(),
              builder: (_, s) {
                if (!s.hasData) return const SizedBox();
                final all = s.data!.expand((g) => g.items).where((z) => z.text.length < 220).toList();
                final z = all[now.difference(DateTime(2026)).inDays % all.length];
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [C.cardHi, C.bgTop]),
                    border: Border.all(color: C.gold.withValues(alpha: .4)),
                  ),
                  child: Column(children: [
                    const Text('ذكر اليوم', style: TextStyle(color: C.gold, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(z.text, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Amiri', fontSize: 20, height: 1.8)),
                    if (z.note.isNotEmpty) Text(z.note, textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 13)),
                  ]),
                );
              },
            ),
          ]),
        ),
      ),
    ]);
  }

  Widget _smart(Glyph g, String label, Widget page) => Expanded(
        child: Panel(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)).then((_) => setState(() {})),
          child: Column(children: [
            GoldTile(g, size: 36),
            const SizedBox(height: 8),
            Text(label, maxLines: 1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          ]),
        ),
      );

  Future<void> _act(Suggestion x) async {
    final nav = Navigator.of(context);
    switch (x.id) {
      case 'prayed':
        await toggleLog(context, 'p${x.prayer}', DateTime.now(), on: true);
      case 'azkar':
        await nav.push(MaterialPageRoute(builder: (_) => const AzkarScreen()));
      case 'kahf':
        await openSura(context, 18, listen: false);
      case 'review':
        await nav.push(MaterialPageRoute(builder: (_) => const HifzScreen()));
      default:
        await nav.push(MaterialPageRoute(builder: (_) => ChallengePage(x.challenge!)));
    }
    if (mounted) setState(() {});
  }

  /// "رفيقك": one suggestion for right now, worked out on the phone.
  Widget _companion(Suggestion x) => Container(
        key: ValueKey(x.text),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: C.card,
          border: Border.all(color: C.gold.withValues(alpha: .35)),
        ),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: C.bgTop, border: Border.all(color: C.gold.withValues(alpha: .5))),
            child: Text(x.emoji, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                // plays once: a forever-repeating sparkle kept the whole home screen redrawing 60 times a second
                const Icon(Icons.auto_awesome_rounded, size: 14, color: C.gold)
                    .animate()
                    .scale(begin: const Offset(.6, .6), duration: 900.ms, curve: Curves.elasticOut),
                const SizedBox(width: 4),
                const Text('رفيقك يقترح', style: TextStyle(color: C.gold, fontSize: 12)),
              ]),
              const SizedBox(height: 2),
              Text(x.text, style: const TextStyle(height: 1.5)),
            ]),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () => _act(x),
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
            child: Text(x.action),
          ),
        ]),
      ).animate().fadeIn(duration: 500.ms).slideY(begin: .15, curve: Curves.easeOutCubic);

  int _tiles = 0;
  Widget _tile(Glyph g, String label, VoidCallback onTap) =>
      GoldTile(g, label: label, size: 32, onTap: onTap).animate(delay: (70 * (_tiles++ % 6)).ms).fadeIn(duration: 450.ms).scale(begin: const Offset(.85, .85), curve: Curves.easeOutBack);
}

/// The only part of the home page that changes every second.
class _Countdown extends StatefulWidget {
  final DateTime at;
  final VoidCallback onDone;
  const _Countdown(this.at, {required this.onDone});
  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  late final Timer t;

  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (DateTime.now().isAfter(widget.at)) widget.onDone(); // the next prayer takes over
      setState(() {});
    });
  }

  @override
  void dispose() {
    t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.at.difference(DateTime.now());
    String two(int v) => v.clamp(0, 99).toString().padLeft(2, '0');
    return Text('${two(left.inHours)}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}',
        textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, fontFeatures: [FontFeature.tabularFigures()]));
  }
}
