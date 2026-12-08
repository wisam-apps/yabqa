import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../challenges.dart' show hijri;
import '../notify.dart';
import '../prayer.dart';
import '../store.dart';
import '../art.dart';
import '../theme.dart';
import '../widgets.dart';
import 'azkar_screen.dart';
import 'challenges_screen.dart';
import 'hifz_screen.dart';
import 'smart_screens.dart';
import 'tools_screens.dart';

/// The sadaqah jariyah words on the About page. Add the family's names here when they are ready.
const sadaqahText = '''هذا التطبيق صدقة جارية
أرجو أن يتقبّلها الله مني أنا وسام
وعن أهلي جميعًا وأصدقائي
وكل من أعرف وكل من كان له أثرٌ طيّب في حياتي

اللهم اجعل هذا العمل خالصًا لوجهك الكريم
واجعل كل آية تُتلى وكل ذكر يُقال
وكل دعاء يُرفع وكل خير يُعمل من خلاله
في ميزان حسناتنا

اللهم اجعله بابًا للخير والهداية
وانفع به كل من يستخدمه
واكتب لنا أجر كل من اهتدى أو تعلّم أو ذكرك بسببه

اللهم اغفر لنا ولوالدينا وأهلنا وأحبابنا
ولجميع المسلمين والمسلمات الأحياء منهم والأموات
واجعل لنا نصيبًا من دعاء كل من انتفع بهذا العمل

اللهم اجعل أثره باقيًا ونفعه متواصلًا وأجره جاريًا
واجعله نورًا لنا في الدنيا والآخرة''';
const sadaqahMotto = '''يبقى أثري ويبقى عملي
ويجري أجري ما بقي النفع''';
const sadaqahEnd = 'ما دام الخير باقيًا فالأجر جارٍ بإذن الله 🤍';
const instagram = 'https://www.instagram.com/wisam_app7/';
const facebook = 'https://www.facebook.com/wisam.app7';

final _pages = <String, (Glyph, String, Widget Function())>{
  'azkar': (gLantern, 'الأذكار', () => const AzkarScreen()),
  'hadith': (gScroll, 'الأحاديث', () => const HadithScreen()),
  'duas': (Glyph.icon(Icons.volunteer_activism_rounded), 'الأدعية', () => const DuasScreen()),
  'tasbeeh': (gBeads, 'المسبحة', () => const TasbeehScreen()),
  'dhikr': (const Glyph.icon(Icons.touch_app_rounded), 'عدّاد الأذكار', () => const DhikrScreen()),
  'qibla': (gKaaba, 'اتجاه القبلة', () => const QiblaScreen()),
  'mood': (const Glyph.icon(Icons.sentiment_satisfied_alt_rounded), 'كيف حالك؟', () => const MoodScreen()),
  'khatma': (gQuran, 'ختمتي', () => const KhatmaScreen()),
  'hifz': (const Glyph.icon(Icons.psychology_rounded), 'احفظ القرآن', () => const HifzScreen()),
  'week': (const Glyph.icon(Icons.insights_rounded), 'تقرير أسبوعك', () => const WeekScreen()),
  'settings': (Glyph.icon(Icons.tune_rounded), 'الإعدادات', () => const SettingsScreen()),
  'about': (gCrescent, 'عن التطبيق', () => const AboutScreen()),
};

void openPage(BuildContext context, String id) => Navigator.push(context, MaterialPageRoute(builder: (_) => _pages[id]!.$3()));

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('المزيد')),
        body: GridView.count(
          padding: const EdgeInsets.all(16),
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.05,
          children: [
            for (final (i, e) in _pages.entries.indexed)
              GoldTile(e.value.$1, label: e.value.$2, size: 30, onTap: () => openPage(context, e.key))
                  .animate(delay: (35 * i).ms)
                  .fadeIn(duration: 400.ms)
                  .scale(begin: const Offset(.88, .88), curve: Curves.easeOutBack),
          ],
        ),
      );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final name = TextEditingController(text: S.name);

  Future<void> save(VoidCallback f) async {
    setState(f);
    await scheduleAll();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الإعدادات')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('الاسم', style: TextStyle(color: C.muted)),
          const SizedBox(height: 6),
          TextField(controller: name, decoration: const InputDecoration(hintText: 'اسمك (اختياري)'), onChanged: (v) => S.name = v),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [ButtonSegment(value: false, label: Text('أخي')), ButtonSegment(value: true, label: Text('أختي'))],
            selected: {S.female},
            onSelectionChanged: (s) => save(() => S.female = s.first),
          ),
          const Divider(height: 32),
          const Text('التذكيرات اليومية (غير الأذان)', style: TextStyle(color: C.muted)),
          const SizedBox(height: 6),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('قليلة')),
              ButtonSegment(value: 1, label: Text('متوسطة')),
              ButtonSegment(value: 2, label: Text('كثيرة')),
            ],
            selected: {S.nudges},
            onSelectionChanged: (s) => save(() => S.nudges = s.first),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('حتى ${nudgeCaps[S.nudges]} في اليوم: أذكار، صيام، أهلك، تحدياتك، ومناسبات السنة', style: const TextStyle(color: C.muted, fontSize: 12)),
          ),
          const Divider(height: 32),
          const Text('طريقة حساب المواقيت', style: TextStyle(color: C.muted)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: S.method,
            isExpanded: true,
            items: [for (final e in methods.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
            onChanged: (v) => save(() => S.method = v!),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('العصر على المذهب الحنفي'),
            value: S.hanafi,
            onChanged: (v) => save(() => S.hanafi = v),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.my_location, color: C.gold),
            title: const Text('تحديث الموقع'),
            subtitle: Text(S.city),
            onTap: () async {
              final ok = await refreshLocation();
              await scheduleAll();
              setState(() {});
              if (!ok && context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فعّل إذن الموقع من إعدادات الجوال')));
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_month_rounded, color: C.gold),
            title: const Text('تصحيح التاريخ الهجري'),
            subtitle: Text('${hijri(DateTime.now()).toFormat('dd MMMM yyyy')} هـ  ·  عدّله ليطابق رؤية الهلال في بلدك'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: S.hijriOffset > -2 ? () => save(() => S.hijriOffset = S.hijriOffset - 1) : null),
              Text('${S.hijriOffset > 0 ? '+' : ''}${S.hijriOffset}'),
              IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: S.hijriOffset < 2 ? () => save(() => S.hijriOffset = S.hijriOffset + 1) : null),
            ]),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.notifications_active, color: C.gold),
            title: const Text('إذن الإشعارات والتنبيه الدقيق'),
            subtitle: const Text('لو الأذان ما بيجي في وقته، فعّل الإذن واستثنِ يبقى من توفير البطارية'),
            onTap: askNotificationPermission,
          ),
        ]),
      );
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: ListView(padding: EdgeInsets.zero, children: [
          SizedBox(
            height: 360,
            child: Backdrop(
              'mosque',
              align: const Alignment(0, -.1),
              fade: .55,
              dim: .15,
              child: SafeArea(
                child: Stack(children: [
                  Align(alignment: AlignmentDirectional.topStart, child: BackButton(onPressed: () => Navigator.pop(context))),
                  Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    const Logo(size: 70).animate().fadeIn(duration: 700.ms).scale(begin: const Offset(.85, .85), curve: Curves.easeOutBack),
                    const SizedBox(height: 8),
                    const GoldDivider('رفيقك في طريق الإيمان'),
                    const SizedBox(height: 18),
                  ]),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [C.cardHi, C.bgTop]),
                  border: Border.all(color: C.gold.withValues(alpha: .6), width: 1.2),
                  boxShadow: [BoxShadow(color: C.gold.withValues(alpha: .15), blurRadius: 24)],
                ),
                child: Column(children: [
                  const GoldTile(gCrescent, size: 54),
                  const SizedBox(height: 10),
                  const Text('بسم الله الرحمن الرحيم', style: TextStyle(fontFamily: 'ArefRuqaa', fontSize: 24, color: C.gold)),
                  const SizedBox(height: 14),
                  const Text(sadaqahText, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'ArefRuqaa', fontSize: 19, height: 1.75)),
                  const SizedBox(height: 18),
                  const Text(sadaqahMotto, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'ArefRuqaa', fontSize: 23, height: 1.6, color: C.gold)),
                  const SizedBox(height: 10),
                  const Text(sadaqahEnd, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'ArefRuqaa', fontSize: 18, color: C.muted)),
                ]),
              ).animate().fadeIn(delay: 200.ms, duration: 600.ms).slideY(begin: .08),
              const SizedBox(height: 16),
              Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                for (final (i, (icon, label)) in const [
                  (Icons.volunteer_activism_rounded, 'مجاني بالكامل'),
                  (Icons.block_rounded, 'بلا إعلانات'),
                  (Icons.wifi_off_rounded, 'يعمل بدون إنترنت'),
                  (Icons.lock_rounded, 'بياناتك في جوالك فقط'),
                  (Icons.person_off_rounded, 'بلا تسجيل حساب'),
                  (Icons.code_rounded, 'مفتوح المصدر'),
                ].indexed)
                  Chip(
                    avatar: Icon(icon, size: 16, color: C.gold),
                    label: Text(label),
                    backgroundColor: C.card,
                    side: BorderSide(color: C.gold.withValues(alpha: .3)),
                  ).animate(delay: (300 + 60 * i).ms).fadeIn().scale(begin: const Offset(.8, .8)),
              ]),
              const SizedBox(height: 16),
              Panel(
                child: Column(children: [
                  const Text('صُمّم وطُوّر بواسطة وسام', style: TextStyle(fontFamily: 'Amiri', fontSize: 22, fontWeight: FontWeight.bold, color: C.gold)),
                  const SizedBox(height: 6),
                  const Text('واجهتك مشكلة في التطبيق، أو عندك اقتراح يحسّنه؟ يسعدنا تواصلك هنا:', textAlign: TextAlign.center, style: TextStyle(color: C.muted, height: 1.6)),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _social(context, 'إنستغرام', '@wisam_app7', Icons.camera_alt_rounded, instagram)),
                    const SizedBox(width: 10),
                    Expanded(child: _social(context, 'فيسبوك', 'wisam.app7', Icons.facebook_rounded, facebook)),
                  ]),
                ]),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => SharePlus.instance.share(ShareParams(text: 'تطبيق يبقى: قرآن وأذكار ومواقيت صلاة وتحديات، مجاني وبدون إعلانات ويعمل بدون إنترنت 🤍\nشاركه مع من تحب')),
                icon: const Icon(Icons.share_rounded),
                label: const Text('شارك التطبيق مع أحبابك'),
              ),
              const SizedBox(height: 20),
              Panel(
                color: C.bgTop,
                child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('المصادر', style: TextStyle(color: C.gold, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text(
                    '• نص المصحف وخطّه (حفص والدوري): مجمع الملك فهد لطباعة المصحف الشريف\n'
                    '• التلاوات: موقع MP3Quran.net\n'
                    '• صحيح البخاري وصحيح مسلم: مشروع hadith-api المفتوح\n'
                    '• الأذكار والأدعية: حصن المسلم\n'
                    '• الأذان: بصوت الشيخ نورين محمد صدّيق رحمه الله، بإذن من أصحاب التسجيل\n'
                    '• كل الآيات والأحاديث في التطبيق منقولة من هذه المصادر حرفياً',
                    style: TextStyle(color: C.muted, height: 1.9, fontSize: 13),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              const Text('يبقى · الإصدار 1.0.0', textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontSize: 12)),
            ]),
          ),
        ]),
      );

  Widget _social(BuildContext context, String name, String handle, IconData icon, String url) => OutlinedButton(
        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), side: BorderSide(color: C.gold.withValues(alpha: .5)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
        onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
        child: Column(children: [
          Icon(icon, color: C.gold),
          const SizedBox(height: 4),
          Text(name, style: const TextStyle(color: C.text, fontWeight: FontWeight.bold)),
          Text(handle, textDirection: TextDirection.ltr, style: const TextStyle(color: C.muted, fontSize: 11)),
        ]),
      );
}
