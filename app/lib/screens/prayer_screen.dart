import 'dart:async';

import 'package:flutter/material.dart';

import '../challenges.dart' show prayerNames;
import '../notify.dart';
import '../prayer.dart';
import '../store.dart';
import '../art.dart';
import '../theme.dart';
import '../widgets.dart';

Future<void> refreshAndSchedule() async {
  await refreshLocation(ask: false);
  await scheduleAll();
}

/// After a time-zone change: offer the method used where the user is now. Never switches silently.
void travelPrompt(BuildContext context) {
  final suggested = methodForTimezone(S.tz);
  if (suggested == S.method) return;
  showDialog(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: C.card,
      title: const Text('شكلك سافرت ✈️'),
      content: Text('حدّثنا مواقيت الصلاة لموقعك الجديد.\nنغيّر طريقة الحساب إلى «${methods[suggested]}» المعتمدة هناك؟'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('لا')),
        FilledButton(
          onPressed: () {
            S.method = suggested;
            scheduleAll();
            Navigator.pop(c);
          },
          child: const Text('نعم غيّرها'),
        ),
      ],
    ),
  );
}

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});
  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  late Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final t = timesFor(now);
    final (next, _) = nextPrayer(now);
    final rows = <(String, DateTime, IconData, int?)>[
      (prayerNames[0], t.prayers[0], Icons.wb_twilight_rounded, 0),
      ('الشروق', t.sunrise, Icons.wb_sunny_rounded, null),
      (prayerNames[1], t.prayers[1], Icons.light_mode_rounded, 1),
      (prayerNames[2], t.prayers[2], Icons.brightness_5_rounded, 2),
      (prayerNames[3], t.prayers[3], Icons.nights_stay_rounded, 3),
      (prayerNames[4], t.prayers[4], Icons.dark_mode_rounded, 4),
    ];
    return ListView(padding: EdgeInsets.zero, children: [
      SizedBox(
        height: 320,
        child: LivingScene(
          Scene.mosque,
          child: SafeArea(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: DayArc(t.prayers, now, next)),
              const Text('مواقيت الصلاة', style: TextStyle(fontFamily: 'Amiri', fontSize: 32, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 12)])),
              TextButton.icon(
                onPressed: () async {
                  final ok = await refreshLocation();
                  if (!ok && context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ما قدرنا نحدد موقعك. فعّل الموقع وحاول تاني')));
                  await scheduleAll();
                  if (mounted) setState(() {});
                },
                icon: const Icon(Icons.location_on_rounded, color: C.gold, size: 18),
                label: Text(S.city, style: const TextStyle(color: C.cream, fontSize: 16)),
              ),
              const SizedBox(height: 12),
            ]),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(children: [
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              for (final (name, time, icon, idx) in rows)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: idx == next ? BoxDecoration(color: C.gold.withValues(alpha: .14), borderRadius: BorderRadius.circular(14), border: Border.all(color: C.gold.withValues(alpha: .5))) : null,
                  child: Row(children: [
                    Icon(icon, color: C.gold),
                    const SizedBox(width: 12),
                    Expanded(child: Text(name, style: TextStyle(fontSize: 18, fontWeight: idx == next ? FontWeight.bold : FontWeight.w500))),
                    Text(fmtTime(time), style: const TextStyle(fontSize: 18, fontFeatures: [FontFeature.tabularFigures()])),
                    if (idx != null)
                      IconButton(
                        tooltip: 'تنبيه $name',
                        icon: Icon(S.prayerOn(idx) ? Icons.notifications_active : Icons.notifications_off_outlined, color: S.prayerOn(idx) ? C.gold : C.muted),
                        onPressed: () async {
                          await S.setPrayerOn(idx, !S.prayerOn(idx));
                          await scheduleAll();
                          if (mounted) setState(() {});
                        },
                      )
                    else
                      const SizedBox(width: 48),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.record_voice_over_rounded, color: C.gold),
                title: const Text('الأذان بصوت المؤذن'),
                subtitle: const Text('بدل نغمة الإشعار العادية', style: TextStyle(color: C.muted, fontSize: 12)),
                value: S.adhanVoice,
                onChanged: (v) async {
                  S.adhanVoice = v;
                  await scheduleAll();
                  if (mounted) setState(() {});
                },
              ),
              const Divider(),
              const Row(children: [
                Icon(Icons.alarm_rounded, color: C.gold),
                SizedBox(width: 12),
                Expanded(child: Text('منبّه الصلاة', style: TextStyle(fontSize: 16))),
              ]),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text('يرنّ كالمنبّه بصوت «حيّ على الصلاة، حيّ على الفلاح» ويظهر فوق قفل الشاشة حتى تصحى. اختر الصلوات:',
                    style: TextStyle(color: C.muted, fontSize: 12, height: 1.6)),
              ),
              Wrap(spacing: 8, runSpacing: 6, children: [
                for (var i = 0; i < 5; i++)
                  FilterChip(
                    label: Text(prayerNames[i]),
                    selected: S.alarmOn(i),
                    selectedColor: C.gold,
                    checkmarkColor: C.ink,
                    labelStyle: TextStyle(color: S.alarmOn(i) ? C.ink : C.text),
                    onSelected: (v) async {
                      await S.setAlarmOn(i, v);
                      if (v) await askFullScreenPermission();
                      await scheduleAll();
                      if (mounted) setState(() {});
                    },
                  ),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          Center(
            child: ActionChip(
              avatar: const Icon(Icons.notifications, color: C.ink, size: 18),
              backgroundColor: C.gold,
              label: Text(S.remindBefore == 0 ? 'تنبيه قبل الصلاة: متوقف' : 'تنبيه قبل الصلاة بـ ${S.remindBefore} دقيقة', style: const TextStyle(color: C.ink, fontWeight: FontWeight.bold)),
              onPressed: () async {
                const opts = [0, 5, 10, 15, 20, 30];
                S.remindBefore = opts[(opts.indexOf(S.remindBefore) + 1) % opts.length];
                await scheduleAll();
                if (mounted) setState(() {});
              },
            ),
          ),
        ]),
      ),
    ]);
  }
}
