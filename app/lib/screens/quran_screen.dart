import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../data.dart';
import '../downloads.dart';
import '../store.dart';
import '../art.dart';
import '../theme.dart';
import '../widgets.dart';
import 'hifz_screen.dart';

/// The four Sudanese reciters (MP3Quran). The mushaf text follows each one's riwaya.
class Reciter {
  final String name, riwaya, server;
  const Reciter(this.name, this.riwaya, this.server);
  String get riwayaName => riwaya == 'doori' ? 'الدوري عن أبي عمرو' : 'حفص عن عاصم';
  String url(int sura) => '$server${sura.toString().padLeft(3, '0')}.mp3';
}

const reciters = [
  Reciter('نورين محمد صديق', 'doori', 'https://cdn.mp3quran.net/audio/noreen-siddiq/r1/'),
  Reciter('الفاتح محمد الزبير', 'doori', 'https://cdn.mp3quran.net/audio/fateh-zubair/r1/'),
  Reciter('الزين محمد أحمد', 'hafs', 'https://cdn.mp3quran.net/audio/zain-ahmad/r1/'),
  Reciter('محمد عبدالكريم', 'hafs', 'https://cdn.mp3quran.net/audio/muhammad-abdulkareem/r1/'),
];

Reciter get currentReciter => reciters[S.reciter.clamp(0, reciters.length - 1)];

/// Set in main() after the first frame; the player may only be created once it is done.
late Future<void> audioReady;
final player = AudioPlayer();

/// Quran tab: two doors. Reading works offline; listening streams the Sudanese reciters.
class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});
  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  @override
  Widget build(BuildContext context) => ListView(padding: EdgeInsets.zero, children: [
        SizedBox(
          height: 300,
          child: LivingScene(
            Scene.mihrab,
            sky: const [Color(0xFF06130F), Color(0xFF0E2A22), Color(0xFF17332B)],
            child: SafeArea(
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                const Text('القرآن الكريم', style: TextStyle(fontFamily: 'Amiri', fontSize: 36, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 12)])),
                // Al-Muzzammil 73:4, read from the mushaf data rather than typed
                FutureBuilder(
                  future: quran('hafs'),
                  builder: (_, s) => Text(s.hasData ? s.data![72].ayat[3] : '', style: const TextStyle(fontFamily: 'hafs', fontSize: 22, color: C.gold)),
                ),
                const SizedBox(height: 18),
              ]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(children: [
            _Door(
              icon: gQuran,
              title: 'اقرأ من المصحف',
              sub: 'المصحف كاملاً بين يديك، بروايتَي حفص والدوري',
              tag: 'يعمل بدون إنترنت',
              tagIcon: Icons.offline_bolt_rounded,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SuraIndex(listen: false))).then((_) => setState(() {})),
            ),
            const SizedBox(height: 12),
            _Door(
              icon: const Glyph.icon(Icons.headphones_rounded),
              title: 'استمع إلى التلاوة',
              sub: 'بأصوات قرّاء من السودان',
              tag: 'يحتاج اتصالاً بالإنترنت',
              tagIcon: Icons.wifi_rounded,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecitersPage())).then((_) => setState(() {})),
            ),
            const SizedBox(height: 12),
            _Door(
              icon: const Glyph.icon(Icons.psychology_rounded),
              title: 'احفظ القرآن',
              sub: 'آية آية، مع مراجعة ذكية تثبّت ما حفظت',
              tag: 'يعمل بدون إنترنت',
              tagIcon: Icons.offline_bolt_rounded,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HifzScreen())).then((_) => setState(() {})),
            ),
            const SizedBox(height: 12),
            FutureBuilder(
              future: quran(S.riwaya),
              builder: (_, s) => !s.hasData
                  ? const SizedBox()
                  : Panel(
                      onTap: () => openSura(context, S.lastSura, listen: false).then((_) => setState(() {})),
                      child: Row(children: [
                        const Icon(Icons.bookmark_rounded, color: C.gold),
                        const SizedBox(width: 10),
                        Expanded(child: Text('أكمل القراءة: سورة ${s.data![S.lastSura - 1].name}', style: const TextStyle(fontSize: 16))),
                        const Icon(Icons.chevron_left_rounded, color: C.muted),
                      ]),
                    ),
            ),
          ]),
        ),
      ]);
}

class _Door extends StatelessWidget {
  final Glyph icon;
  final IconData tagIcon;
  final String title, sub, tag;
  final VoidCallback onTap;
  const _Door({required this.icon, required this.title, required this.sub, required this.tag, required this.tagIcon, required this.onTap});

  @override
  Widget build(BuildContext context) => Panel(
        onTap: onTap,
        padding: const EdgeInsets.all(18),
        child: Row(children: [
          GoldTile(icon, size: 62),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontFamily: 'Amiri', fontSize: 24, fontWeight: FontWeight.bold)),
              Text(sub, style: const TextStyle(color: C.muted, height: 1.4)),
              const SizedBox(height: 6),
              Row(children: [
                Icon(tagIcon, size: 14, color: C.gold),
                const SizedBox(width: 4),
                Text(tag, style: const TextStyle(color: C.gold, fontSize: 12)),
              ]),
            ]),
          ),
          const Icon(Icons.chevron_left_rounded, color: C.muted),
        ]),
      );
}

/// Step 1 of listening: pick one of the Sudanese reciters.
class RecitersPage extends StatelessWidget {
  const RecitersPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('اختر القارئ')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('قرّاء من السودان 🇸🇩', style: TextStyle(color: C.muted)),
          const SizedBox(height: 10),
          for (var i = 0; i < reciters.length; i++) ...[
            Panel(
              color: S.reciter == i ? C.cardHi : null,
              onTap: () {
                S.reciter = i;
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SuraIndex(listen: true)));
              },
              child: Row(children: [
                const IconBadge(Icons.mic_rounded, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(reciters[i].name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text('رواية ${reciters[i].riwayaName}', style: const TextStyle(color: C.muted)),
                  ]),
                ),
                const Icon(Icons.play_circle_fill_rounded, color: C.gold, size: 32),
              ]),
            ),
            const SizedBox(height: 10),
          ],
        ]),
      );
}

/// The 114 suras. [listen]: opened from a reciter, text follows the reciter's riwaya.
class SuraIndex extends StatefulWidget {
  final bool listen;
  const SuraIndex({super.key, required this.listen});
  @override
  State<SuraIndex> createState() => _SuraIndexState();
}

class _SuraIndexState extends State<SuraIndex> {
  String q = '';
  Set<int> saved = {};

  @override
  void initState() {
    super.initState();
    if (widget.listen) downloaded(currentReciter.server).then((v) => mounted ? setState(() => saved = v) : null);
  }

  // Normalized ayat per riwaya, built once: word search across the whole mushaf, offline.
  static final Map<String, List<(int, int, String)>> _norm = {};

  @override
  Widget build(BuildContext context) {
    final riwaya = widget.listen ? currentReciter.riwaya : S.riwaya;
    return Scaffold(
      appBar: AppBar(title: Text(widget.listen ? currentReciter.name : 'المصحف')),
      body: FutureBuilder(
        future: quran(riwaya),
        builder: (_, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator());
          final suras = s.data!.where((x) => q.isEmpty || normalize(x.name).contains(normalize(q)) || '${x.n}' == q).toList();
          final nq = normalize(q);
          final hits = widget.listen || nq.length < 3
              ? const <(int, int, String)>[]
              : (_norm[riwaya] ??= [for (final x in s.data!) for (var i = 0; i < x.ayat.length; i++) (x.n, i + 1, normalize(x.ayat[i]))])
                  .where((e) => e.$3.contains(nq))
                  .take(60)
                  .toList();
          return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
            if (!widget.listen)
              SegmentedButton<String>(
                segments: const [ButtonSegment(value: 'hafs', label: Text('حفص عن عاصم')), ButtonSegment(value: 'doori', label: Text('الدوري عن أبي عمرو'))],
                selected: {riwaya},
                onSelectionChanged: (v) => setState(() => S.riwaya = v.first),
              )
            else
              Text('رواية ${currentReciter.riwayaName}، اختر السورة', style: const TextStyle(color: C.muted)),
            const SizedBox(height: 10),
            TextField(decoration: InputDecoration(hintText: widget.listen ? 'ابحث عن سورة بالاسم أو الرقم' : 'ابحث عن سورة أو كلمة في القرآن', prefixIcon: Icon(Icons.search_rounded)), onChanged: (v) => setState(() => q = v.trim())),
            const SizedBox(height: 6),
            for (final x in suras)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: _SuraNumber(x.n),
                title: Text('سورة ${x.name}', style: const TextStyle(fontFamily: 'Amiri', fontSize: 20)),
                subtitle: Text('${x.ayat.length} آية', style: const TextStyle(color: C.muted)),
                trailing: widget.listen ? Icon(saved.contains(x.n) ? Icons.download_done_rounded : Icons.play_arrow_rounded, color: C.gold) : null,
                onTap: () => openSura(context, x.n, listen: widget.listen).then((_) => setState(() {})),
              ),
            if (hits.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                child: Text('في الآيات (${hits.length == 60 ? 'أول 60' : hits.length})', style: const TextStyle(color: C.gold, fontWeight: FontWeight.bold)),
              ),
              for (final (n, a, _) in hits)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    onTap: () => openSura(context, n, listen: false).then((_) => setState(() {})),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.data![n - 1].ayat[a - 1], style: TextStyle(fontFamily: riwaya, fontSize: 19, height: 1.9)),
                      Text('سورة ${s.data![n - 1].name}، الآية $a', style: const TextStyle(color: C.muted, fontSize: 12)),
                    ]),
                  ),
                ),
            ],
          ]);
        },
      ),
    );
  }
}

/// Sura number inside a small gold octagram-like ring.
class _SuraNumber extends StatelessWidget {
  final int n;
  const _SuraNumber(this.n);
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 44,
        height: 44,
        child: Stack(alignment: Alignment.center, children: [
          Transform.rotate(angle: .785, child: Container(width: 32, height: 32, decoration: BoxDecoration(border: Border.all(color: C.gold.withValues(alpha: .6)), borderRadius: BorderRadius.circular(6)))),
          Container(width: 32, height: 32, decoration: BoxDecoration(border: Border.all(color: C.gold.withValues(alpha: .6)), borderRadius: BorderRadius.circular(6))),
          Text('$n', style: const TextStyle(color: C.gold, fontSize: 13, fontWeight: FontWeight.bold)),
        ]),
      );
}

Future<void> openSura(BuildContext context, int n, {required bool listen}) => Navigator.push(context, MaterialPageRoute(builder: (_) => SuraPage(n, listen: listen)));

class SuraPage extends StatefulWidget {
  final int n;
  final bool listen;
  const SuraPage(this.n, {super.key, this.listen = false});
  @override
  State<SuraPage> createState() => _SuraPageState();
}

class _SuraPageState extends State<SuraPage> {
  late int n = widget.n;
  double size = S.quranSize;

  @override
  void initState() {
    super.initState();
    S.lastSura = n;
    if (widget.listen) play();
  }

  Future<void> play() async {
    await audioReady;
    final r = currentReciter;
    final suras = await quran(r.riwaya);
    try {
      final tag = MediaItem(id: '${r.server}$n', title: 'سورة ${suras[n - 1].name}', artist: r.name);
      final file = await suraFile(r.server, n);
      await player.setAudioSource(await file.exists() ? AudioSource.file(file.path, tag: tag) : AudioSource.uri(Uri.parse(r.url(n)), tag: tag));
      player.play();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('التلاوة تحتاج اتصال بالإنترنت')));
    }
  }

  void go(int to) {
    if (to < 1 || to > 114) return;
    setState(() => n = to);
    S.lastSura = n;
    if (player.playing) play();
  }

  @override
  Widget build(BuildContext context) {
    final r = currentReciter;
    final riwaya = widget.listen ? r.riwaya : S.riwaya;
    final font = riwaya; // the font family name matches the riwaya id
    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(actions: [
        IconButton(tooltip: 'تصغير الخط', icon: const Icon(Icons.text_decrease), onPressed: () => setState(() => S.quranSize = size = (size - 2).clamp(18, 44))),
        IconButton(tooltip: 'تكبير الخط', icon: const Icon(Icons.text_increase), onPressed: () => setState(() => S.quranSize = size = (size + 2).clamp(18, 44))),
        IconButton(
          tooltip: 'سجّل وردي اليوم',
          icon: Icon(S.log('wird').contains(dayKey(DateTime.now())) ? Icons.task_alt : Icons.check_circle_outline, color: C.gold),
          onPressed: () async {
            await S.mark('wird', DateTime.now());
            if (n == 18 && DateTime.now().weekday == DateTime.friday) await S.mark('kahf', DateTime.now());
            if (n == 67) await S.mark('mulk', DateTime.now());
            setState(() {});
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('سُجّل وردك اليوم، تقبّل الله 🤍')));
          },
        ),
      ]),
      body: FutureBuilder(
        future: quran(riwaya),
        builder: (_, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator());
          final sura = s.data![n - 1];
          return Column(children: [
            Expanded(
              child: GestureDetector(
                // swipe between suras like turning pages (RTL: swipe left = next)
                onHorizontalDragEnd: (d) => go(n + ((d.primaryVelocity ?? 0) < -300 ? -1 : (d.primaryVelocity ?? 0) > 300 ? 1 : 0)),
                child: ListView(padding: const EdgeInsets.fromLTRB(14, 0, 14, 14), children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.gold, width: 2)),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: C.goldDeep.withValues(alpha: .6))),
                      child: Column(children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(10)),
                          child: Text('سورة ${sura.name}', textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Amiri', fontSize: 24, fontWeight: FontWeight.bold, color: C.gold)),
                        ),
                        // Hafs counts the basmala as aya 1 of al-Fatiha; Doori does not
                        if (n != 9 && !(n == 1 && riwaya == 'hafs'))
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text('بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ', style: TextStyle(fontFamily: 'hafs', fontSize: size, color: C.ink)),
                          ),
                        const SizedBox(height: 10),
                        Text(
                          sura.ayat.join(' '),
                          textAlign: TextAlign.justify,
                          style: TextStyle(fontFamily: font, fontSize: size, height: 2.1, color: C.ink),
                        ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
            if (widget.listen)
              FutureBuilder(
                future: audioReady,
                builder: (_, a) => a.connectionState != ConnectionState.done
                    ? const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))
                    : _PlayerBar(onPlay: play, onPrev: () => go(n - 1), onNext: () => go(n + 1), reciter: r.name, sura: n),
              ),
          ]);
        },
      ),
    );
  }
}

class _PlayerBar extends StatelessWidget {
  final VoidCallback onPlay, onPrev, onNext;
  final String reciter;
  final int sura;
  const _PlayerBar({required this.onPlay, required this.onPrev, required this.onNext, required this.reciter, required this.sura});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        color: C.bgTop,
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            StreamBuilder<Duration>(
              stream: player.positionStream,
              builder: (_, s) {
                final total = player.duration ?? Duration.zero;
                final pos = s.data ?? Duration.zero;
                return Slider(
                  value: total.inMilliseconds == 0 ? 0 : (pos.inMilliseconds / total.inMilliseconds).clamp(0, 1),
                  onChanged: total == Duration.zero ? null : (v) => player.seek(total * v),
                );
              },
            ),
            Row(children: [
              const Icon(Icons.headphones, color: C.gold, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(reciter, style: const TextStyle(color: C.muted), overflow: TextOverflow.ellipsis)),
              _DownloadButton(sura, key: ValueKey(sura)),
              IconButton(tooltip: 'السورة السابقة', onPressed: onPrev, icon: const Icon(Icons.skip_next)),
              StreamBuilder<PlayerState>(
                stream: player.playerStateStream,
                builder: (_, s) {
                  final playing = s.data?.playing ?? false;
                  final loading = s.data?.processingState == ProcessingState.loading || s.data?.processingState == ProcessingState.buffering;
                  return IconButton.filled(
                    tooltip: playing ? 'إيقاف' : 'استماع',
                    style: IconButton.styleFrom(backgroundColor: C.gold, foregroundColor: C.ink),
                    onPressed: playing ? player.pause : onPlay,
                    icon: loading ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: C.ink)) : Icon(playing ? Icons.pause : Icons.play_arrow),
                  );
                },
              ),
              IconButton(tooltip: 'السورة التالية', onPressed: onNext, icon: const Icon(Icons.skip_previous)),
            ]),
          ]),
        ),
      );
}

/// Download this sura for listening offline; shows progress, and a tick once it is saved.
class _DownloadButton extends StatefulWidget {
  final int sura;
  const _DownloadButton(this.sura, {super.key});
  @override
  State<_DownloadButton> createState() => _DownloadButtonState();
}

class _DownloadButtonState extends State<_DownloadButton> {
  bool? saved;
  double? progress;

  @override
  void initState() {
    super.initState();
    suraFile(currentReciter.server, widget.sura).then((f) => f.exists()).then((v) => mounted ? setState(() => saved = v) : null);
  }

  Future<void> start() async {
    final r = currentReciter;
    setState(() => progress = 0);
    try {
      await downloadSura(r.url(widget.sura), r.server, widget.sura, (p) => mounted ? setState(() => progress = p) : null);
      if (mounted) {
        setState(() {
          saved = true;
          progress = null;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => progress = null);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر التحميل، تأكّد من الإنترنت وحاول تاني')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (progress != null) {
      return Padding(padding: const EdgeInsets.all(12), child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(value: progress, strokeWidth: 2.5, color: C.gold)));
    }
    return IconButton(
      tooltip: saved == true ? 'محمّلة: تعمل بدون إنترنت' : 'حمّل السورة للاستماع بدون إنترنت',
      onPressed: saved == null || saved! ? null : start,
      icon: Icon(saved == true ? Icons.download_done_rounded : Icons.download_rounded, color: C.gold),
    );
  }
}
