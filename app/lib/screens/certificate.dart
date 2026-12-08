import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../challenges.dart';
import '../data.dart';
import '../messages.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

/// The certificate for a finished challenge. Drawn at 360×640 and exported ×3 = 1080×1920 (a WhatsApp status).
/// [preview] shows what it will look like before the challenge is done.
class CertificatePage extends StatefulWidget {
  final Challenge c;
  final bool preview, confetti;
  const CertificatePage(this.c, {super.key, this.preview = false, this.confetti = false});
  @override
  State<CertificatePage> createState() => _CertificatePageState();
}

class _CertificatePageState extends State<CertificatePage> with SingleTickerProviderStateMixin {
  final _key = GlobalKey();
  late final _fall = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  bool busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.confetti) _fall.forward();
  }

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  Future<Uint8List> _png() async {
    final b = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 1080 / b.size.width);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  Future<void> _run(Future<String?> Function(Uint8List) job) async {
    setState(() => busy = true);
    try {
      final msg = await job(await _png());
      if (msg != null && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذّر الحفظ: $e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<String?> _save(Uint8List png) async {
    if (!await Gal.hasPermission()) await Gal.requestPermission();
    await Gal.putImageBytes(png, name: 'yabqa_${widget.c.id}_${DateTime.now().millisecondsSinceEpoch}');
    return 'حُفظت الشهادة في معرض الصور ✓';
  }

  Future<String?> _share(Uint8List png) async {
    final f = File('${(await getTemporaryDirectory()).path}/yabqa_${widget.c.id}.png');
    await f.writeAsBytes(png);
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path)], text: 'أتممت تحدي «${widget.c.title}» مع تطبيق يبقى 🤍'));
    return null;
  }

  Future<void> _askName() async {
    final ctl = TextEditingController(text: S.name);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('الاسم على الشهادة'),
        content: TextField(controller: ctl, autofocus: true, decoration: const InputDecoration(hintText: 'اسمك')),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, ctl.text), child: const Text('حفظ'))],
      ),
    );
    if (v != null && v.trim().isNotEmpty) setState(() => S.name = v);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return Scaffold(
      backgroundColor: C.bgTop,
      appBar: AppBar(title: Text(widget.preview ? 'شكل الشهادة' : 'شهادتك')),
      body: Stack(children: [
        Column(children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: FittedBox(
                child: RepaintBoundary(
                  key: _key,
                  child: SizedBox(width: 360, height: 640, child: Certificate(c, preview: widget.preview)),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: widget.preview
                ? Text('أكمل ${c.target} ${c.unit} متتالية لتحصل عليها باسمك، وتحفظها أو تنشرها في حالتك.',
                    textAlign: TextAlign.center, style: const TextStyle(color: C.muted, height: 1.6))
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    if (S.name.isEmpty) TextButton.icon(onPressed: _askName, icon: const Icon(Icons.edit_rounded), label: const Text('اكتب اسمك على الشهادة')),
                    Row(children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: busy ? null : () => _run(_share),
                          icon: const Icon(Icons.ios_share_rounded),
                          label: const Text('شارك في الحالة'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.outlined(
                        onPressed: busy ? null : () => _run(_save),
                        icon: const Icon(Icons.download_rounded, color: C.gold),
                        tooltip: 'حفظ في المعرض',
                      ),
                    ]),
                  ]),
          ),
        ]),
        if (widget.confetti) IgnorePointer(child: AnimatedBuilder(animation: _fall, builder: (_, __) => CustomPaint(size: Size.infinite, painter: _Confetti(_fall.value)))),
      ]),
    );
  }
}

/// The certificate itself, laid out for 360×640.
class Certificate extends StatelessWidget {
  final Challenge c;
  final bool preview;
  const Certificate(this.c, {super.key, this.preview = false});

  @override
  Widget build(BuildContext context) {
    final day = (preview ? null : badgeDay(c)) ?? DateTime.now();
    HijriCalendar.setLocal('ar');
    final name = S.name.isEmpty ? (preview ? 'اسمك هنا' : g('أخي الكريم', 'أختي الكريمة')) : S.name;
    const gold = TextStyle(fontFamily: 'Amiri', color: C.gold);
    return CustomPaint(
      painter: const _Frame(),
      child: Stack(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(40, 46, 40, 40),
          child: Column(children: [
            const Logo(size: 34, latin: false),
            const SizedBox(height: 10),
            Text('شهادة إتمام', style: gold.copyWith(fontSize: 34, fontWeight: FontWeight.bold, height: 1.2)),
            const _Ornament(),
            const SizedBox(height: 14),
            const Text('يشهد تطبيق يبقى أنّ', style: TextStyle(color: C.muted, fontSize: 13)),
            const SizedBox(height: 4),
            Text(name, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'Amiri', fontSize: 34, fontWeight: FontWeight.bold, color: C.cream, height: 1.3)),
            Text('${g('أتمّ', 'أتمّت')} بفضل الله تحدّي', style: const TextStyle(color: C.muted, fontSize: 13)),
            const SizedBox(height: 14),
            _Medal(c.emoji),
            const SizedBox(height: 10),
            Text(c.title, textAlign: TextAlign.center, style: gold.copyWith(fontSize: 25, fontWeight: FontWeight.bold, height: 1.3)),
            Text('${c.target} ${c.unit} متتالية', style: const TextStyle(color: C.cream, fontSize: 13)),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder(
                future: motivations(),
                builder: (_, s) {
                  final m = s.data?[c.id];
                  if (m == null || m.text.length > 150) return const SizedBox();
                  return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(m.quran ? '﴿${m.text}﴾' : '«${m.text}»', textAlign: TextAlign.center, maxLines: 4, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontFamily: 'Amiri', fontSize: 14, color: C.cream, height: 1.7)),
                    Text(m.ref, style: const TextStyle(color: C.muted, fontSize: 10)),
                  ]);
                },
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _Date(hijri(day).toFormat('dd MMMM yyyy هـ')),
              _Date('${day.day}/${day.month}/${day.year} م'),
            ]),
            const SizedBox(height: 10),
            Text('تقبّل الله ${g('منك', 'منكِ')} ونفع بك', style: gold.copyWith(fontSize: 16)),
            const Text('يبقى · صدقة جارية', style: TextStyle(color: C.muted, fontSize: 10, letterSpacing: .5)),
          ]),
        ),
        if (preview)
          Center(
            child: Transform.rotate(
              angle: -pi / 6,
              child: Text('معاينة', style: TextStyle(fontFamily: 'Amiri', fontSize: 76, fontWeight: FontWeight.bold, color: C.cream.withValues(alpha: .1))),
            ),
          ),
      ]),
    );
  }
}

class _Date extends StatelessWidget {
  final String text;
  const _Date(this.text);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: C.gold.withValues(alpha: .4))),
        child: Text(text, style: const TextStyle(color: C.cream, fontSize: 11)),
      );
}

/// Gold line with a diamond in the middle.
class _Ornament extends StatelessWidget {
  const _Ornament();
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 180,
        child: Row(children: [
          Expanded(child: Container(height: 1, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, C.gold])))),
          Transform.rotate(angle: pi / 4, child: Container(width: 7, height: 7, margin: const EdgeInsets.symmetric(horizontal: 6), color: C.gold)),
          Expanded(child: Container(height: 1, decoration: const BoxDecoration(gradient: LinearGradient(colors: [C.gold, Colors.transparent])))),
        ]),
      );
}

/// The challenge emoji inside a glowing eight-pointed star.
class _Medal extends StatelessWidget {
  final String emoji;
  const _Medal(this.emoji);
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 92,
        height: 92,
        child: CustomPaint(painter: const _Star(), child: Center(child: Text(emoji, style: const TextStyle(fontSize: 38)))),
      );
}

/// Eight-pointed star (two squares) used as a medal.
class _Star extends CustomPainter {
  const _Star();
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero), r = s.width / 2;
    canvas.drawCircle(c, r, Paint()..color = C.gold.withValues(alpha: .25)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    final star = octagram(c, r * .92);
    canvas.drawPath(star, Paint()..shader = const RadialGradient(colors: [C.cardHi, C.bgTop]).createShader(Rect.fromCircle(center: c, radius: r)));
    canvas.drawPath(star, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6..color = C.gold);
    canvas.drawCircle(c, r * .56, Paint()..style = PaintingStyle.stroke..strokeWidth = .8..color = C.gold.withValues(alpha: .6));
  }

  @override
  bool shouldRepaint(_) => false;
}

/// Background, faint star lattice, double gold frame with stars in the corners and an arch at the top.
class _Frame extends CustomPainter {
  const _Frame();
  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.clipRect(r);
    canvas.drawRect(r, Paint()..shader = const RadialGradient(center: Alignment(0, -.35), radius: 1.1, colors: [Color(0xFF24493F), C.bg, Color(0xFF0A1A15)], stops: [0, .5, 1]).createShader(r));
    final faint = Paint()..style = PaintingStyle.stroke..strokeWidth = .6..color = C.gold.withValues(alpha: .07);
    for (var y = 0.0; y < s.height + 40; y += 40) {
      for (var x = (y ~/ 40).isEven ? 0.0 : 20.0; x < s.width + 40; x += 40) {
        canvas.drawPath(octagram(Offset(x, y), 11), faint);
      }
    }
    final gold = Paint()..style = PaintingStyle.stroke..color = C.gold;
    canvas.drawRRect(RRect.fromRectAndRadius(r.deflate(14), const Radius.circular(6)), gold..strokeWidth = 2);
    canvas.drawRRect(RRect.fromRectAndRadius(r.deflate(21), const Radius.circular(4)), gold..strokeWidth = .7);
    // arch behind the logo
    final top = 30.0, w = 150.0, cx = s.width / 2;
    final arch = Path()
      ..moveTo(cx - w / 2, top + 120)
      ..lineTo(cx - w / 2, top + 55)
      ..quadraticBezierTo(cx - w / 2, top + 8, cx, top)
      ..quadraticBezierTo(cx + w / 2, top + 8, cx + w / 2, top + 55)
      ..lineTo(cx + w / 2, top + 120);
    canvas.drawPath(arch, Paint()..style = PaintingStyle.stroke..strokeWidth = .8..color = C.gold.withValues(alpha: .35));
    final fill = Paint()..color = C.gold, ring = Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = C.gold;
    for (final o in [Offset(21, 21), Offset(s.width - 21, 21), Offset(21, s.height - 21), Offset(s.width - 21, s.height - 21)]) {
      canvas.drawPath(octagram(o, 11), Paint()..color = C.bgTop);
      canvas.drawPath(octagram(o, 11), ring);
      canvas.drawCircle(o, 2.5, fill);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

/// Gold and cream paper falling once. 60 pieces, no images: cheap on weak phones.
class _Confetti extends CustomPainter {
  final double t;
  _Confetti(this.t);
  static final _bits = List.generate(60, (i) {
    final r = Random(i);
    return (r.nextDouble(), r.nextDouble() * .4, .6 + r.nextDouble() * .8, r.nextDouble() * 6, r.nextInt(3));
  });
  static const _colors = [C.gold, C.cream, Color(0xFF6FBF8E)];

  @override
  void paint(Canvas canvas, Size s) {
    if (t == 0 || t == 1) return;
    for (final (x, delay, speed, spin, col) in _bits) {
      final p = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (p == 0) continue;
      final y = -20 + p * speed * (s.height + 40);
      final dx = x * s.width + sin(p * 10 + spin) * 18;
      canvas.save();
      canvas.translate(dx, y);
      canvas.rotate(p * 12 + spin);
      canvas.drawRect(const Rect.fromLTWH(-4, -2, 8, 4), Paint()..color = _colors[col].withValues(alpha: 1 - p * .6));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti o) => o.t != t;
}
