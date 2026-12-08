import 'package:flutter/material.dart';

import '../main.dart';
import '../notify.dart';
import '../prayer.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

/// First launch only: welcome, then an optional name and how to address the user.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  bool welcome = true, busy = false, female = false;
  final name = TextEditingController();

  Future<void> finish({bool skip = false}) async {
    setState(() => busy = true);
    if (!skip) {
      S.name = name.text;
      S.female = female;
    }
    await refreshLocation();
    await askNotificationPermission();
    S.onboarded = true;
    if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const Shell()));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 600),
          child: welcome
              ? Backdrop('mosque', key: const ValueKey('w'), fade: .62, dim: .05, child: SizedBox.expand(child: SafeArea(child: _welcome())))
              // plain sky on the form: the keyboard would squeeze the picture
              : NightSky(key: const ValueKey('f'), mosque: false, child: SizedBox.expand(child: SafeArea(child: _form()))),
        ),
      );

  Widget _welcome() => Column(key: const ValueKey('w'), children: [
        const Spacer(flex: 3),
        const Logo(size: 84),
        const SizedBox(height: 18),
        const GoldDivider('معك .. في كل لحظة'),
        const Spacer(flex: 6),
        FilledButton.icon(
          onPressed: () => setState(() => welcome = false),
          icon: const Icon(Icons.arrow_back_ios_new, size: 16),
          label: const Text('ابدأ الآن'),
        ),
        const SizedBox(height: 56),
      ]);

  Widget _form() => SingleChildScrollView(
        key: const ValueKey('f'),
        padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Center(child: Logo(size: 48, latin: false)),
          const SizedBox(height: 28),
          const Text('بماذا نناديك؟', style: TextStyle(fontFamily: 'Amiri', fontSize: 26, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('اختياري. يبقى يسلّم عليك باسمك ويذكّرك بالصلاة.\nاسمك يُحفظ في جوالك فقط.', style: TextStyle(color: C.muted, height: 1.6)),
          const SizedBox(height: 16),
          TextField(controller: name, textInputAction: TextInputAction.done, decoration: const InputDecoration(hintText: 'اسمك', prefixIcon: Icon(Icons.person_outline))),
          const SizedBox(height: 20),
          const Text('نخاطبك بـ', style: TextStyle(color: C.muted)),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            segments: const [ButtonSegment(value: false, label: Text('أخي')), ButtonSegment(value: true, label: Text('أختي'))],
            selected: {female},
            onSelectionChanged: (s) => setState(() => female = s.first),
          ),
          const SizedBox(height: 28),
          Panel(
            child: Row(children: const [
              Icon(Icons.location_on_outlined, color: C.gold),
              SizedBox(width: 12),
              Expanded(child: Text('سنطلب موقعك لحساب مواقيت الصلاة، والإشعارات لتنبيهك بالأذان.', style: TextStyle(height: 1.5))),
            ]),
          ),
          const SizedBox(height: 28),
          FilledButton(onPressed: busy ? null : finish, child: busy ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('متابعة')),
          TextButton(onPressed: busy ? null : () => finish(skip: true), child: const Text('تخطّي', style: TextStyle(color: C.muted))),
        ]),
      );
}
