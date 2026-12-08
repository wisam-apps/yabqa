import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notify.dart';
import 'screens/challenges_screen.dart';
import 'screens/home_screen.dart';
import 'screens/more_screen.dart';
import 'screens/onboarding.dart';
import 'screens/prayer_screen.dart';
import 'screens/quran_screen.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  runApp(const YabqaApp());
  // Off the first frame: the app shows at once, these finish in the background.
  notifReady = initNotifications();
  audioReady = JustAudioBackground.init(androidNotificationChannelId: 'app.yabqa.audio', androidNotificationChannelName: 'تلاوة القرآن', androidNotificationOngoing: true);
}

class YabqaApp extends StatelessWidget {
  const YabqaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'يبقى',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: S.onboarded ? const Shell() : const Onboarding(),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => ShellState();
}

class ShellState extends State<Shell> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  int tab = 0;
  final _opened = {0}; // tabs are built the first time they are opened, not all at launch
  int _challengeVisits = 0;
  late final fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 260), value: 1);
  late final fadeCurve = CurvedAnimation(parent: fade, curve: Curves.easeOut);
  static ShellState? of(BuildContext c) => c.findAncestorStateOfType<ShellState>();
  void go(int i) {
    if (i == tab) return;
    setState(() {
      tab = i;
      _opened.add(i);
      if (i == 3) _challengeVisits++; // fresh streaks every time the tab is opened
    });
    fade.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    notifReady.then((travelled) {
      scheduleAll();
      if (travelled && mounted) travelPrompt(context);
      _wakeUp();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    fade.dispose();
    super.dispose();
  }

  // Coming back to the app: the user may have moved, so refresh place and notifications.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) async {
    if (s != AppLifecycleState.resumed) return;
    await prefs.reload(); // a notification button may have saved something while the app was closed
    _wakeUp();
    final tzChanged = await initNotifications();
    await refreshAndSchedule();
    if (tzChanged && mounted) travelPrompt(context);
    if (mounted) setState(() {});
  }

  bool _wakeShown = false;

  /// Opened by a ringing prayer alarm (often over the lock screen): a big button to stop it.
  Future<void> _wakeUp() async {
    final a = await ringingAlarm();
    if (a == null || _wakeShown || !mounted) return;
    _wakeShown = true;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.alarm_on_rounded, size: 56, color: C.gold),
        title: Text(a.title ?? 'حان وقت الصلاة', textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Amiri', fontSize: 28)),
        content: Text(a.body ?? '', textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(220, 56)),
            onPressed: () => Navigator.pop(c),
            child: const Text('صحيت ✓', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (a.id != null) await fln.cancel(id: a.id!);
    _wakeShown = false;
  }

  @override
  Widget build(BuildContext context) {
    final pages = [const HomeScreen(), const QuranScreen(), const PrayerScreen(), ChallengesScreen(key: ValueKey(_challengeVisits)), const MoreScreen()];
    return Scaffold(
      // IndexedStack keeps each tab's state; hidden tabs stop animating (TickerMode)
      body: FadeTransition(
        opacity: fadeCurve,
        child: IndexedStack(index: tab, children: [for (final (i, p) in pages.indexed) _opened.contains(i) ? TickerMode(enabled: i == tab, child: p) : const SizedBox.shrink()]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: go,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories), label: 'القرآن'),
          NavigationDestination(icon: Icon(Icons.mosque_outlined), selectedIcon: Icon(Icons.mosque_rounded), label: 'الصلاة'),
          NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events_rounded), label: 'التحديات'),
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'المزيد'),
        ],
      ),
    );
  }
}
