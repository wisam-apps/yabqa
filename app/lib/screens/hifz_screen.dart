import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../challenges.dart';
import '../data.dart';
import '../hifz.dart';
import '../messages.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'challenges_screen.dart';

// shortcut: keys are aya positions in the reading riwaya (S.riwaya); switching riwaya can shift a few ayat. Store the riwaya per key if users mix them.

/// "ب‍ـ ا‍ـ ..." : the first letter of every word, to recite from memory with a small hint.
String hintOf(String aya) => aya.split(RegExp(r'\s+')).where((w) => normalize(w).isNotEmpty).map((w) => '${normalize(w)[0]}ـ').join('  ');

class HifzScreen extends StatefulWidget {
  const HifzScreen({super.key});
  @override
  State<HifzScreen> createState() => _HifzScreenState();
}

class _HifzScreenState extends State<HifzScreen> {
  Future<void> go(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('احفظ القرآن')),
        body: FutureBuilder(
          future: quran(S.riwaya),
          builder: (_, s) {
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final suras = s.data!;
            final due = Hifz.due();
            final started = suras.where((x) => Hifz.countIn(x.n) > 0).toList();
            return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
              Panel(
                color: C.cardHi,
                child: Column(children: [
                  Row(children: [
                    _num('${Hifz.total}', 'آية حفظتها'),
                    _num('${due.length}', 'للمراجعة اليوم'),
                    _num('${challengeById('hifz').streak()}', 'يوماً متتالية'),
                  ]),
                  if (due.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => go(ReviewPage(suras, due)),
                        icon: const Icon(Icons.replay_rounded),
                        label: Text('راجع الآن (${due.length})'),
                      ),
                    ),
                  ],
                ]),
              ).animate().fadeIn(duration: 400.ms).slideY(begin: .1),
              const SizedBox(height: 10),
              const Text('اختر سورة ونأخذك آية آية: اقرأها وكرّرها، ثم اختبر نفسك بأول حرف من كل كلمة. وما تحفظه نعيده عليك بعد يوم، ثم ٣ أيام، ثم أسبوع… حتى يثبت.',
                  style: TextStyle(color: C.muted, height: 1.7)),
              if (started.isNotEmpty) ...[
                const _Head('سُوَرك'),
                for (final x in started) _sura(x),
              ],
              const _Head('من قِصار السور'),
              for (final x in [suras[0], ...suras.reversed.take(113)]) if (Hifz.countIn(x.n) == 0) _sura(x),
            ]);
          },
        ),
      );

  Widget _num(String n, String label) => Expanded(
        child: Column(children: [
          Text(n, style: const TextStyle(fontFamily: 'Amiri', fontSize: 28, fontWeight: FontWeight.bold, color: C.gold, height: 1.2)),
          Text(label, style: const TextStyle(color: C.muted, fontSize: 12)),
        ]),
      );

  Widget _sura(Sura x) {
    final done = Hifz.countIn(x.n), all = x.ayat.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Panel(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        onTap: () => go(LearnPage(x)),
        child: Row(children: [
          SizedBox(
            width: 44,
            height: 44,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox.expand(child: CircularProgressIndicator(value: done / all, strokeWidth: 3, color: C.gold, backgroundColor: C.bg)),
              Text('${x.n}', style: const TextStyle(fontSize: 13)),
            ]),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text('سورة ${x.name}', style: const TextStyle(fontFamily: 'Amiri', fontSize: 20))),
          Text(done == all ? 'حفظتها ✓' : '$done / $all', style: TextStyle(color: done == all ? C.gold : C.muted)),
        ]),
      ),
    );
  }
}

class _Head extends StatelessWidget {
  final String text;
  const _Head(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Text(text, style: const TextStyle(fontFamily: 'Amiri', fontSize: 21, fontWeight: FontWeight.bold, color: C.gold)),
      );
}

/// The aya on a cream page, either in full or as first-letter hints.
class AyaCard extends StatelessWidget {
  final String text;
  final int number;
  final bool hint;
  const AyaCard(this.text, this.number, {super.key, this.hint = false});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 180),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: hint ? C.card : C.cream,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: C.gold.withValues(alpha: .6), width: 1.2),
          boxShadow: [BoxShadow(color: C.gold.withValues(alpha: .12), blurRadius: 18)],
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Text(
              hint ? hintOf(text) : '$text ﴿$number﴾',
              key: ValueKey(hint),
              textAlign: TextAlign.center,
              style: hint
                  ? const TextStyle(fontFamily: 'Amiri', fontSize: 26, color: C.gold, height: 1.9, letterSpacing: 2)
                  : TextStyle(fontFamily: S.riwaya, fontSize: 26, height: 2.1, color: C.ink),
            ),
          ),
        ]),
      );
}

/// Learn a sura aya by aya: read and repeat, then recite from the hints, then reveal and judge yourself.
class LearnPage extends StatefulWidget {
  final Sura sura;
  const LearnPage(this.sura, {super.key});
  @override
  State<LearnPage> createState() => _LearnPageState();
}

enum _Step { read, test, check }

class _LearnPageState extends State<LearnPage> {
  static const reps = 5;
  late int? aya = Hifz.nextNew(widget.sura.n, widget.sura.ayat.length);
  int count = 0;
  _Step step = _Step.read;

  Future<void> learned() async {
    HapticFeedback.mediumImpact();
    await Hifz.learned(widget.sura.n, aya!);
    final done = newlyCompleted();
    setState(() {
      aya = Hifz.nextNew(widget.sura.n, widget.sura.ayat.length);
      count = 0;
      step = _Step.read;
    });
    if (done.isNotEmpty && mounted) celebrate(context, done.first);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sura, a = aya;
    return Scaffold(
      appBar: AppBar(title: Text('حفظ سورة ${s.name}')),
      body: a == null
          ? _finished()
          : ListView(padding: const EdgeInsets.all(16), children: [
              Text('الآية $a من ${s.ayat.length}  ·  حفظت ${Hifz.countIn(s.n)}', textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(value: Hifz.countIn(s.n) / s.ayat.length, minHeight: 6, color: C.gold, backgroundColor: C.card),
              ),
              const SizedBox(height: 16),
              AyaCard(s.ayat[a - 1], a, hint: step == _Step.test).animate(key: ValueKey(a)).fadeIn(duration: 400.ms).slideX(begin: .08),
              const SizedBox(height: 16),
              ..._controls(),
            ]),
    );
  }

  List<Widget> _controls() => switch (step) {
        _Step.read => [
            Text(count < reps ? 'اقرأها بصوت مسموع وكرّرها $reps مرات' : 'ممتاز! الآن جرّب تقرأها من حفظك',
                textAlign: TextAlign.center, style: const TextStyle(height: 1.6)),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < reps; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.all(4),
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: i < count ? C.gold : C.card, border: Border.all(color: C.gold.withValues(alpha: .5))),
                ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => count++);
                  },
                  child: Text('قرأتها مرة (${count.clamp(0, 99)})'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: FilledButton(onPressed: count == 0 ? null : () => setState(() => step = _Step.test), child: const Text('اختبر نفسي'))),
            ]),
          ],
        _Step.test => [
            const Text('اقرأها من حفظك، والحروف الأولى تساعدك', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: () => setState(() => step = _Step.check), icon: const Icon(Icons.visibility_rounded), label: const Text('أظهر الآية')),
          ],
        _Step.check => [
            const Text('هل قرأتها صحيحة كاملة؟', textAlign: TextAlign.center, style: TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => setState(() {
                    count = 0;
                    step = _Step.read;
                  }), child: const Text('أحتاج تكراراً'))),
              const SizedBox(width: 10),
              Expanded(child: FilledButton(onPressed: learned, child: const Text('حفظتها ✓'))),
            ]),
          ],
      };

  Widget _finished() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('🌟', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 8),
            Text('ما شاء الله! ${g('حفظت', 'حفظتِ')} سورة ${widget.sura.name}', textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Amiri', fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('نذكّرك بمراجعتها في وقتها حتى تثبت بإذن الله.', textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
            const SizedBox(height: 20),
            FilledButton(onPressed: () => Navigator.pop(context), child: const Text('الحمد لله')),
          ]).animate().scale(begin: const Offset(.9, .9), duration: 500.ms, curve: Curves.easeOutBack),
        ),
      );
}

/// Today's review: hints first, reveal, then "remembered" or "forgot".
class ReviewPage extends StatefulWidget {
  final List<Sura> suras;
  final List<String> keys;
  const ReviewPage(this.suras, this.keys, {super.key});
  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  int i = 0, remembered = 0;
  bool shown = false;

  Future<void> answer(bool ok) async {
    await Hifz.reviewed(widget.keys[i], ok);
    setState(() {
      if (ok) remembered++;
      i++;
      shown = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = i >= widget.keys.length;
    return Scaffold(
      appBar: AppBar(title: const Text('مراجعة اليوم')),
      body: done
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('✨', style: TextStyle(fontSize: 60)),
                Text('تذكّرت $remembered من ${widget.keys.length}', style: const TextStyle(fontFamily: 'Amiri', fontSize: 26, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('ما نسيته يرجع لك غداً، وما تذكّرته يتباعد.', style: TextStyle(color: C.muted)),
                const SizedBox(height: 20),
                FilledButton(onPressed: () => Navigator.pop(context), child: const Text('تم')),
              ]),
            )
          : Builder(builder: (_) {
              final p = widget.keys[i].split(':').map(int.parse).toList();
              final sura = widget.suras[p[0] - 1];
              return ListView(padding: const EdgeInsets.all(16), children: [
                Text('${i + 1} من ${widget.keys.length}  ·  سورة ${sura.name}، الآية ${p[1]}', textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
                const SizedBox(height: 16),
                AyaCard(sura.ayat[p[1] - 1], p[1], hint: !shown).animate(key: ValueKey(i)).fadeIn(duration: 350.ms),
                const SizedBox(height: 16),
                if (!shown)
                  FilledButton.icon(onPressed: () => setState(() => shown = true), icon: const Icon(Icons.visibility_rounded), label: const Text('أظهر الآية'))
                else
                  Row(children: [
                    Expanded(child: OutlinedButton(onPressed: () => answer(false), child: const Text('نسيتها'))),
                    const SizedBox(width: 10),
                    Expanded(child: FilledButton(onPressed: () => answer(true), child: const Text('تذكّرتها ✓'))),
                  ]),
              ]);
            }),
    );
  }
}
