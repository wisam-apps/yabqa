import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:share_plus/share_plus.dart';

import '../challenges.dart';
import '../data.dart';
import '../prayer.dart';
import '../store.dart';
import '../art.dart';
import '../theme.dart';
import '../widgets.dart';
import 'challenges_screen.dart';

// ---------------- Hadith ----------------
class HadithScreen extends StatefulWidget {
  const HadithScreen({super.key});
  @override
  State<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends State<HadithScreen> {
  String id = 'bukhari', q = '';
  Timer? debounce;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الأحاديث')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(children: [
              SegmentedButton<String>(
                segments: [for (final e in books.entries) ButtonSegment(value: e.key, label: Text(e.value))],
                selected: {id},
                onSelectionChanged: (s) => setState(() => id = s.first),
              ),
              const SizedBox(height: 10),
              TextField(
                decoration: const InputDecoration(hintText: 'ابحث بكلمة تتذكرها، مثلاً: أمك ثلاث مرات', prefixIcon: Icon(Icons.search)),
                onChanged: (v) {
                  debounce?.cancel();
                  debounce = Timer(const Duration(milliseconds: 350), () => setState(() => q = v.trim()));
                },
              ),
            ]),
          ),
          Expanded(
            child: FutureBuilder(
              future: book(id),
              builder: (_, s) {
                if (s.hasError) return Center(child: Text('تعذّر فتح الكتاب: ${s.error}', style: const TextStyle(color: C.muted)));
                if (!s.hasData) return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(), SizedBox(height: 12), Text('جاري تحميل الكتاب...', style: TextStyle(color: C.muted))]));
                final b = s.data!;
                final res = b.search(q);
                if (res.isEmpty) return const Center(child: Text('ما لقينا حديث بالكلمات دي. جرّب كلمة تانية', style: TextStyle(color: C.muted)));
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: res.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _HadithCard(res[i], b.title),
                );
              },
            ),
          ),
        ]),
      );
}

class _HadithCard extends StatelessWidget {
  final Hadith h;
  final String source;
  const _HadithCard(this.h, this.source);

  @override
  Widget build(BuildContext context) {
    final ref = '$source - رقم ${h.n}';
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(h.text, style: const TextStyle(fontFamily: 'Amiri', fontSize: 19, height: 1.9)),
        const SizedBox(height: 8),
        Row(children: [
          Text(ref, style: const TextStyle(color: C.gold, fontSize: 13)),
          const Spacer(),
          IconButton(tooltip: 'نسخ', icon: const Icon(Icons.copy, size: 20, color: C.muted), onPressed: () => Clipboard.setData(ClipboardData(text: '${h.text}\n[$ref]'))),
          IconButton(tooltip: 'مشاركة', icon: const Icon(Icons.share, size: 20, color: C.muted), onPressed: () => SharePlus.instance.share(ShareParams(text: '${h.text}\n\n[$ref]\nمن تطبيق يبقى'))),
        ]),
      ]),
    );
  }
}

// ---------------- Duas ----------------
class DuasScreen extends StatelessWidget {
  const DuasScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('الأدعية'),
            bottom: const TabBar(indicatorColor: C.gold, labelColor: C.gold, unselectedLabelColor: C.muted, tabs: [Tab(text: 'من القرآن'), Tab(text: 'من السنة')]),
          ),
          body: TabBarView(children: [
            FutureBuilder(
              future: quran('hafs'),
              builder: (_, s) {
                if (!s.hasData) return const Center(child: CircularProgressIndicator());
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: quranDuas.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final (su, a, b) = quranDuas[i];
                    final sura = s.data![su - 1];
                    final text = sura.ayat.sublist(a - 1, b).join(' ');
                    return _DuaCard(text, 'سورة ${sura.name} ${a == b ? a : '$a-$b'}', quranic: true);
                  },
                );
              },
            ),
            FutureBuilder(
              future: azkar(),
              builder: (_, s) {
                if (!s.hasData) return const Center(child: CircularProgressIndicator());
                final groups = s.data!.where((g) => !mainAzkar.contains(g.title)).toList();
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: groups.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Panel(
                      padding: EdgeInsets.zero,
                      child: ExpansionTile(
                        iconColor: C.gold,
                        collapsedIconColor: C.muted,
                        shape: const Border(),
                        title: Text(groups[i].title),
                        children: [
                          for (final z in groups[i].items) Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: _DuaCard(z.text, z.ref.isEmpty ? 'حصن المسلم' : z.ref)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ]),
        ),
      );
}

class _DuaCard extends StatelessWidget {
  final String text, ref;
  final bool quranic;
  const _DuaCard(this.text, this.ref, {this.quranic = false});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text, style: TextStyle(fontFamily: quranic ? 'hafs' : 'Amiri', fontSize: quranic ? 22 : 20, height: 1.9, color: C.ink)),
          Row(children: [
            Expanded(child: Text(ref, style: const TextStyle(color: C.goldDeep, fontSize: 12))),
            IconButton(tooltip: 'نسخ', icon: const Icon(Icons.copy, size: 18, color: C.goldDeep), onPressed: () => Clipboard.setData(ClipboardData(text: '$text\n[$ref]'))),
            IconButton(tooltip: 'مشاركة', icon: const Icon(Icons.share, size: 18, color: C.goldDeep), onPressed: () => SharePlus.instance.share(ShareParams(text: '$text\n\n[$ref]\nمن تطبيق يبقى'))),
          ]),
        ]),
      );
}

// ---------------- Tasbeeh ----------------
const _tahlil = 'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد، وهو على كل شيء قدير';
const _steps = ['سبحان الله', 'الحمد لله', 'الله أكبر', _tahlil];
const _tasbeehHadith = 1352; // Sahih Muslim (hadith-api numbering): tasbeeh after every prayer

/// The words of the Prophet ﷺ inside the narration's quote marks, without the isnad.
String matnOf(String t) => (RegExp(r'"([^"]+)"').firstMatch(t)?.group(1) ?? t).replaceAll(RegExp('[‎‏]'), '').trim();

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});
  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  int target = prefs.getInt('tasbeeh_target') ?? 33, step = 0, count = 0;
  int total = prefs.getInt('tasbeeh') ?? 0; // lifetime count
  late final hadith = book('muslim').then((b) => b.items.firstWhere((h) => h.n == _tasbeehHadith));

  bool get done => step >= _steps.length;
  int get goal => step == _steps.length - 1 ? 1 : target; // the tahlil completes the hundred, said once

  void tap() {
    if (done) return;
    setState(() {
      count++;
      total++;
    });
    prefs.setInt('tasbeeh', total);
    if (count < goal) {
      HapticFeedback.selectionClick();
      return;
    }
    HapticFeedback.heavyImpact();
    setState(() {
      step++;
      count = 0;
    });
    if (done) {
      S.mark('tasbeeh', DateTime.now()).then((_) {
        final c = newlyCompleted();
        if (c.isNotEmpty && mounted) celebrate(context, c.first);
      });
    }
  }

  void restart() => setState(() {
        step = 0;
        count = 0;
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('المسبحة')),
        body: NightSky(
          mosque: false,
          child: Column(children: [
            const SizedBox(height: 4),
            // where you are in the sequence; tap a step to jump to it
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(children: [
                for (var i = 0; i < _steps.length; i++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        step = i;
                        count = 0;
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: i == step ? C.gold : (i < step ? C.gold.withValues(alpha: .2) : C.card),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          if (i < step) const Padding(padding: EdgeInsetsDirectional.only(end: 3), child: Icon(Icons.check_rounded, size: 14, color: C.gold)),
                          Flexible(
                            child: Text(i == 3 ? 'التهليل' : _steps[i], overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: i == step ? C.ink : C.text, fontWeight: FontWeight.w600)),
                          ),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (c, a) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .92, end: 1.0).animate(a), child: c)),
                child: done ? _finish() : _counter(),
              ),
            ),
            if (!done) ...[
              SegmentedButton<int>(
                segments: const [ButtonSegment(value: 33, label: Text('33')), ButtonSegment(value: 99, label: Text('99')), ButtonSegment(value: 100, label: Text('100'))],
                selected: {target},
                onSelectionChanged: (s) {
                  setState(() => target = s.first);
                  prefs.setInt('tasbeeh_target', target);
                },
              ),
              const SizedBox(height: 10),
              Text('مجموع تسبيحك: $total', style: const TextStyle(color: C.muted, fontSize: 13)),
              const SizedBox(height: 24),
            ],
          ]),
        ),
      );

  Widget _counter() => GestureDetector(
        key: ValueKey('c$step'),
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: Center(
          child: SizedBox(
            width: 290,
            height: 290,
            child: CustomPaint(
              painter: Beads((count * 33 / goal).round(), 33),
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('$count', style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold, color: C.gold, height: 1.1)),
                  Text(_steps[step], textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Amiri', fontSize: step == 3 ? 16 : 24, height: 1.5)),
                  Text('من $goal', style: const TextStyle(color: C.muted, fontSize: 13)),
                ]),
              ),
            ),
          ),
        ),
      );

  Widget _finish() => ListView(key: const ValueKey('done'), padding: const EdgeInsets.fromLTRB(20, 24, 20, 24), children: [
        const Center(child: IconBadge(Icons.volunteer_activism_rounded, size: 72)),
        const SizedBox(height: 12),
        const Text('تقبّل الله منك', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Amiri', fontSize: 28, fontWeight: FontWeight.bold, color: C.gold)),
        const SizedBox(height: 16),
        FutureBuilder(
          future: hadith,
          builder: (_, s) => s.hasData
              ? Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(18)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('قال رسول الله ﷺ:', style: TextStyle(color: C.goldDeep, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(matnOf(s.data!.text), style: const TextStyle(fontFamily: 'Amiri', fontSize: 20, height: 1.9, color: C.ink)),
                    Text('صحيح مسلم - رقم ${s.data!.n}', style: const TextStyle(color: C.goldDeep, fontSize: 12)),
                  ]),
                )
              : const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
        ),
        const SizedBox(height: 22),
        Panel(
          child: Column(children: const [
            Text('🤲', style: TextStyle(fontSize: 36)),
            SizedBox(height: 6),
            Text('الآن ادعُ الله بما تحب', style: TextStyle(fontFamily: 'Amiri', fontSize: 24, fontWeight: FontWeight.bold)),
            SizedBox(height: 4),
            Text('لنفسك ولأهلك ولكل من تحب', style: TextStyle(color: C.muted)),
          ]),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(onPressed: restart, icon: const Icon(Icons.replay_rounded), label: const Text('ابدأ من جديد')),
      ]);
}

// ---------------- Qibla ----------------
class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final qibla = qiblaDirection();
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('اتجاه القبلة')),
      body: LivingScene(
        Scene.kaaba,
        sky: const [Color(0xFF06130F), Color(0xFF0E2A22), Color(0xFF17332B)],
        child: SafeArea(child: StreamBuilder<CompassEvent>(
        stream: FlutterCompass.events,
        builder: (_, s) {
          final heading = s.data?.heading;
          if (FlutterCompass.events == null || (s.hasData && heading == null)) {
            return const Center(child: Text('جوالك ما فيه حسّاس بوصلة', style: TextStyle(color: C.muted)));
          }
          final turn = ((qibla - (heading ?? 0)) % 360 + 360) % 360;
          final aligned = heading != null && (turn < 4 || turn > 356);
          return Column(children: [
            const SizedBox(height: 24),
            Text(aligned ? 'أنت متجه للقبلة ✓' : 'لفّ الجوال حتى يتجه السهم للكعبة', style: TextStyle(fontSize: 18, color: aligned ? C.gold : C.text)),
            Expanded(
              child: Center(
                child: Transform.rotate(
                  angle: -(heading ?? 0) * pi / 180,
                  child: SizedBox(
                    width: 300,
                    height: 300,
                    child: Stack(alignment: Alignment.center, children: [
                      Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.gold, width: 2), color: C.bgTop.withValues(alpha: .8))),
                      for (final (a, l) in [(0.0, 'ش'), (90.0, 'شر'), (180.0, 'ج'), (270.0, 'غ')])
                        Transform.rotate(angle: a * pi / 180, child: Align(alignment: Alignment.topCenter, child: Padding(padding: const EdgeInsets.only(top: 10), child: Text(l, style: const TextStyle(color: C.muted))))),
                      Transform.rotate(
                        angle: qibla * pi / 180,
                        child: Column(children: [
                          const SizedBox(height: 18),
                          const SizedBox(width: 44, height: 44, child: CustomPaint(painter: KaabaPainter())),
                          Expanded(child: Container(width: 4, margin: const EdgeInsets.only(bottom: 150), color: C.gold)),
                        ]),
                      ),
                      Container(width: 14, height: 14, decoration: const BoxDecoration(color: C.gold, shape: BoxShape.circle)),
                    ]),
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
              decoration: BoxDecoration(color: C.bg.withValues(alpha: .82), borderRadius: BorderRadius.circular(20), border: Border.all(color: C.gold.withValues(alpha: .4))),
              child: Column(children: [
                Text('اتجاه القبلة ${qibla.round()}° من الشمال', style: const TextStyle(fontSize: 16)),
                Text(S.city, style: const TextStyle(color: C.muted)),
              ]),
            ),
            const SizedBox(height: 24),
          ]);
        },
      )),
      ),
    );
  }
}
