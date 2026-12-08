import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../challenges.dart';
import '../data.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'challenges_screen.dart';

const _icons = {
  'أذكار الصباح': Icons.wb_sunny,
  'أذكار المساء': Icons.nights_stay,
  'أذكار النوم': Icons.bedtime,
  'أذكار الاستيقاظ من النوم': Icons.alarm,
  'الأذكار بعد السلام من الصلاة': Icons.mosque,
  'أذكار الأذان': Icons.campaign,
};

class AzkarScreen extends StatelessWidget {
  const AzkarScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الأذكار')),
        body: FutureBuilder(
          future: azkar(),
          builder: (_, s) {
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final groups = [for (final t in mainAzkar) ...s.data!.where((g) => g.title == t)];
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: groups.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => Panel(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ZikrPage(groups[i]))),
                child: Row(children: [
                  Icon(_icons[groups[i].title] ?? Icons.auto_awesome, color: C.gold),
                  const SizedBox(width: 14),
                  Expanded(child: Text(groups[i].title, style: const TextStyle(fontSize: 18))),
                  Text('${groups[i].items.length}', style: const TextStyle(color: C.muted)),
                  const Icon(Icons.chevron_left, color: C.muted),
                ]),
              ),
            );
          },
        ),
      );
}

/// One zikr at a time; tapping the card counts down its repetitions.
class ZikrPage extends StatefulWidget {
  final ZikrGroup group;
  const ZikrPage(this.group, {super.key});
  @override
  State<ZikrPage> createState() => _ZikrPageState();
}

class _ZikrPageState extends State<ZikrPage> {
  final page = PageController();
  late final left = [for (final z in widget.group.items) z.count];
  int at = 0;

  Future<void> tap() async {
    if (left[at] == 0) return;
    HapticFeedback.lightImpact();
    setState(() => left[at]--);
    if (left[at] > 0) return;
    if (at < left.length - 1) {
      page.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    } else {
      await _done();
    }
  }

  Future<void> _done() async {
    final t = widget.group.title;
    final today = DateTime.now();
    if (t == 'أذكار الصباح') await S.mark('azkar_m', today);
    if (t == 'أذكار المساء') await S.mark('azkar_e', today);
    if (t == 'أذكار النوم') await S.mark('azkar_s', today);
    final done = newlyCompleted();
    if (!mounted) return;
    if (done.isNotEmpty) {
      celebrate(context, done.first);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('أتممت $t، تقبّل الله منك 🤍')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.group.title)),
        body: Column(children: [
          LinearProgressIndicator(value: (at + 1) / left.length, color: C.gold, backgroundColor: C.card),
          Expanded(
            child: PageView.builder(
              controller: page,
              itemCount: widget.group.items.length,
              onPageChanged: (i) => setState(() => at = i),
              itemBuilder: (_, i) {
                final z = widget.group.items[i];
                return GestureDetector(
                  onTap: tap,
                  child: ListView(padding: const EdgeInsets.all(16), children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(20), border: Border.all(color: C.gold, width: 1.5)),
                      child: Text(z.text, style: const TextStyle(fontFamily: 'Amiri', fontSize: 22, height: 1.9, color: C.ink)),
                    ),
                    if (z.note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(z.note, style: const TextStyle(color: C.muted, height: 1.6))),
                    if (z.ref.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(z.ref, style: const TextStyle(color: C.gold, fontSize: 12))),
                  ]),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 28, top: 8),
            child: GestureDetector(
              onTap: tap,
              child: Container(
                width: 110,
                height: 110,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: left[at] == 0 ? C.gold : C.card, border: Border.all(color: C.gold, width: 2)),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(left[at] == 0 ? '✓' : '${left[at]}', style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: left[at] == 0 ? C.ink : C.gold)),
                  Text('${at + 1} من ${left.length}', style: TextStyle(fontSize: 12, color: left[at] == 0 ? C.ink : C.muted)),
                ]),
              ),
            ),
          ),
        ]),
      );
}
