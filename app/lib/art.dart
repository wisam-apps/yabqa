import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

// Everything here is drawn in code: sharp on any screen, zero bytes of images, cheap on weak phones.

const _goldGrad = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFFFE7B8), C.gold, Color(0xFFB07A3C), Color(0xFFF1C98C)],
  stops: [0, .4, .75, 1],
);

// ---------------------------------------------------------------- glyphs

/// A gold symbol: either a Material icon or one of our own drawings (100×100 box).
class Glyph {
  final IconData? icon;
  final void Function(Canvas, Paint)? draw;
  const Glyph.icon(IconData this.icon) : draw = null;
  const Glyph.custom(void Function(Canvas, Paint) this.draw) : icon = null;
}

const gMosque = Glyph.custom(_mosque);
const gQuran = Glyph.custom(_quran);
const gBeads = Glyph.custom(_beads);
const gKaaba = Glyph.custom(_kaaba);
const gScroll = Glyph.custom(_scroll);
const gLantern = Glyph.custom(_lantern);
const gCrescent = Glyph.custom(_crescent);

Paint get _clear => Paint()..blendMode = BlendMode.clear;

void _mosque(Canvas c, Paint p) {
  c.drawRect(const Rect.fromLTRB(20, 62, 80, 90), p);
  c.drawPath(
      Path()
        ..moveTo(26, 64)
        ..cubicTo(26, 42, 44, 38, 50, 24)
        ..cubicTo(56, 38, 74, 42, 74, 64)
        ..close(),
      p);
  c.drawRect(const Rect.fromLTRB(49, 14, 51, 26), p);
  _moon(c, p, const Offset(50, 11), 5);
  for (final x in [12.0, 88.0]) {
    c.drawRect(Rect.fromLTRB(x - 4, 34, x + 4, 90), p);
    c.drawRect(Rect.fromLTRB(x - 6.5, 46, x + 6.5, 50), p);
    c.drawPath(Path()..moveTo(x - 5, 35)..lineTo(x, 20)..lineTo(x + 5, 35)..close(), p);
  }
  // door and windows cut out
  c.drawPath(_arch(const Rect.fromLTRB(44, 72, 56, 90)), _clear);
  for (final x in [30.0, 64.0]) {
    c.drawPath(_arch(Rect.fromLTRB(x, 70, x + 6, 80)), _clear);
  }
}

Path _arch(Rect r) => Path()
  ..moveTo(r.left, r.bottom)
  ..lineTo(r.left, r.top + r.width / 2)
  ..arcToPoint(Offset(r.right, r.top + r.width / 2), radius: Radius.circular(r.width / 2))
  ..lineTo(r.right, r.bottom)
  ..close();

void _moon(Canvas c, Paint p, Offset o, double r) {
  c.drawCircle(o, r, p);
  c.drawCircle(o + Offset(r * .45, -r * .2), r * .85, _clear);
}

void _crescent(Canvas c, Paint p) {
  _moon(c, p, const Offset(46, 52), 34);
  _star(c, p, const Offset(70, 34), 9);
}

void _star(Canvas c, Paint p, Offset o, double r) {
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final a = i * pi / 5 - pi / 2, rr = i.isEven ? r : r * .45;
    final q = o + Offset(cos(a) * rr, sin(a) * rr);
    i == 0 ? path.moveTo(q.dx, q.dy) : path.lineTo(q.dx, q.dy);
  }
  c.drawPath(path..close(), p);
}

void _quran(Canvas c, Paint p) {
  final leg = Paint()
    ..shader = p.shader
    ..style = PaintingStyle.stroke
    ..strokeWidth = 6
    ..strokeCap = StrokeCap.round;
  c.drawLine(const Offset(28, 92), const Offset(74, 58), leg);
  c.drawLine(const Offset(72, 92), const Offset(26, 58), leg);
  for (final s in [-1.0, 1.0]) {
    c.drawPath(
        Path()
          ..moveTo(50, 64)
          ..quadraticBezierTo(50 + 16 * s, 54, 50 + 38 * s, 58)
          ..lineTo(50 + 34 * s, 26)
          ..quadraticBezierTo(50 + 16 * s, 22, 50, 34)
          ..close(),
        p);
    for (var i = 0; i < 4; i++) {
      final y = 33.0 + i * 6;
      c.drawLine(Offset(50 + 8 * s, y + 3), Offset(50 + 28 * s, y - 1), _clear..strokeWidth = 1.6);
    }
  }
  c.drawLine(const Offset(50, 34), const Offset(50, 64), _clear..strokeWidth = 1.4);
}

void _beads(Canvas c, Paint p) {
  for (var i = 0; i < 15; i++) {
    final a = pi / 2 + .45 + i * (2 * pi - .9) / 14;
    c.drawCircle(Offset(50 + cos(a) * 28, 40 + sin(a) * 26), 5.2, p);
  }
  c.drawCircle(const Offset(50, 70), 6.5, p);
  c.drawCircle(const Offset(50, 79), 3.5, p);
  c.drawPath(Path()..moveTo(50, 81)..lineTo(42, 97)..lineTo(58, 97)..close(), p);
  for (var i = 0; i < 15; i++) {
    final a = pi / 2 + .45 + i * (2 * pi - .9) / 14;
    c.drawCircle(Offset(50 + cos(a) * 28 - 1.6, 40 + sin(a) * 26 - 1.6), 1.4, _clear); // shine
  }
}

void _kaaba(Canvas c, Paint p) {
  final front = Path()..moveTo(18, 38)..lineTo(58, 44)..lineTo(58, 92)..lineTo(18, 86)..close();
  final side = Path()..moveTo(58, 44)..lineTo(84, 35)..lineTo(84, 83)..lineTo(58, 92)..close();
  final top = Path()..moveTo(18, 38)..lineTo(44, 30)..lineTo(84, 35)..lineTo(58, 44)..close();
  c.drawPath(top, p);
  c.drawPath(front, Paint()..shader = p.shader..color = const Color(0x55000000));
  c.drawPath(side, Paint()..shader = p.shader..color = const Color(0x33000000));
  final line = Paint()..shader = p.shader..style = PaintingStyle.stroke..strokeWidth = 2.4..strokeJoin = StrokeJoin.round;
  c.drawPath(front, line);
  c.drawPath(side, line);
  // the gold band of the kiswa
  c.drawPath(Path()..moveTo(18, 47)..lineTo(58, 53)..lineTo(58, 60)..lineTo(18, 54)..close(), p);
  c.drawPath(Path()..moveTo(58, 53)..lineTo(84, 44)..lineTo(84, 51)..lineTo(58, 60)..close(), p);
  c.drawPath(Path()..moveTo(38, 66)..lineTo(48, 67.5)..lineTo(48, 88)..lineTo(38, 86.5)..close(), p); // door
}

void _scroll(Canvas c, Paint p) {
  c.drawRect(const Rect.fromLTRB(22, 22, 70, 82), p);
  c.drawOval(const Rect.fromLTRB(16, 14, 76, 28), p);
  c.drawOval(const Rect.fromLTRB(16, 76, 76, 90), p);
  c.drawOval(const Rect.fromLTRB(22, 17, 70, 25), _clear);
  for (var i = 0; i < 6; i++) {
    final y = 35.0 + i * 7;
    c.drawLine(Offset(30, y), Offset(i.isEven ? 62 : 56, y), _clear..strokeWidth = 2);
  }
  // quill
  c.drawPath(
      Path()
        ..moveTo(92, 8)
        ..quadraticBezierTo(70, 18, 62, 50)
        ..lineTo(60, 60)
        ..lineTo(66, 52)
        ..quadraticBezierTo(84, 36, 92, 8)
        ..close(),
      p);
}

void _lantern(Canvas c, Paint p) {
  c.drawCircle(const Offset(50, 9), 5, Paint()..shader = p.shader..style = PaintingStyle.stroke..strokeWidth = 2.5);
  c.drawPath(Path()..moveTo(32, 28)..lineTo(50, 13)..lineTo(68, 28)..close(), p);
  c.drawRect(const Rect.fromLTRB(30, 28, 70, 33), p);
  final body = Path()..moveTo(32, 33)..lineTo(68, 33)..lineTo(74, 52)..lineTo(66, 76)..lineTo(34, 76)..lineTo(26, 52)..close();
  c.drawPath(body, p);
  for (final x in [37.0, 46.0, 55.0]) {
    c.drawPath(_arch(Rect.fromLTRB(x, 40, x + 7, 70)), _clear);
  }
  c.drawRect(const Rect.fromLTRB(34, 76, 66, 80), p);
  c.drawPath(Path()..moveTo(38, 80)..lineTo(62, 80)..lineTo(50, 94)..close(), p);
}

class _GlyphPainter extends CustomPainter {
  final void Function(Canvas, Paint) draw;
  const _GlyphPainter(this.draw);
  @override
  void paint(Canvas canvas, Size s) {
    canvas.saveLayer(Offset.zero & s, Paint());
    canvas.scale(s.width / 100, s.height / 100);
    draw(canvas, Paint()..shader = _goldGrad.createShader(const Rect.fromLTWH(0, 0, 100, 100)));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter o) => o.draw != draw;
}

/// Draws a [Glyph] in gold with a soft glow.
class GlyphView extends StatelessWidget {
  final Glyph g;
  final double size;
  const GlyphView(this.g, {super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final shadow = [Shadow(color: C.gold.withValues(alpha: .55), blurRadius: size * .3)];
    final Widget child = g.icon != null
        ? ShaderMask(
            shaderCallback: (r) => _goldGrad.createShader(r),
            blendMode: BlendMode.srcIn,
            child: Icon(g.icon, size: size, color: Colors.white, shadows: shadow),
          )
        : CustomPaint(size: Size.square(size), painter: _GlyphPainter(g.draw!));
    return SizedBox.square(dimension: size, child: Center(child: child));
  }
}

// ---------------------------------------------------------------- tiles

/// The app's icon: a green tile with a bevelled gold rim (like a jewel box), gold glyph inside.
/// With [label] it is a full grid tile; without, a small badge.
class GoldTile extends StatefulWidget {
  final Glyph glyph;
  final String? label;
  final double size;
  final VoidCallback? onTap;
  const GoldTile(this.glyph, {super.key, this.label, this.size = 56, this.onTap});

  @override
  State<GoldTile> createState() => _GoldTileState();
}

class _GoldTileState extends State<GoldTile> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final radius = label == null ? widget.size * .3 : 18.0;
    final tile = Container(
      width: label == null ? widget.size : null,
      height: label == null ? widget.size : null,
      padding: const EdgeInsets.all(1.8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: _goldGrad,
        boxShadow: [
          BoxShadow(color: C.gold.withValues(alpha: down ? .45 : .2), blurRadius: down ? 22 : 14, spreadRadius: -2),
          const BoxShadow(color: Color(0x88000000), blurRadius: 10, offset: Offset(0, 6)),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius - 1.8),
          gradient: const RadialGradient(center: Alignment(0, -.35), radius: 1.05, colors: [Color(0xFF2A6150), Color(0xFF17392F), Color(0xFF0C211B)], stops: [0, .55, 1]),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius - 1.8),
          border: Border.all(color: C.gold.withValues(alpha: .28), width: .8),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [Colors.white.withValues(alpha: .09), Colors.white.withValues(alpha: 0)],
          ),
        ),
        child: label == null
            ? Center(child: GlyphView(widget.glyph, size: widget.size * .58))
            : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                GlyphView(widget.glyph, size: widget.size),
                const SizedBox(height: 5),
                Text(label, maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: C.cream)),
              ]),
      ),
    );
    if (widget.onTap == null) return tile;
    return GestureDetector(
      onTapDown: (_) => setState(() => down = true),
      onTapCancel: () => setState(() => down = false),
      onTapUp: (_) => setState(() => down = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap!();
      },
      child: AnimatedScale(scale: down ? .93 : 1, duration: const Duration(milliseconds: 140), curve: Curves.easeOut, child: tile),
    );
  }
}

// ---------------------------------------------------------------- living scenes

enum Scene { mosque, kaaba, mihrab }

enum _Layer { back, still, front }

/// Sky colours for the time of day, so the prayer page looks like the prayer it is waiting for.
List<Color> skyFor(DateTime t) {
  final h = t.hour + t.minute / 60;
  if (h < 4.5 || h >= 19.5) return const [Color(0xFF06130F), Color(0xFF0E2A22), Color(0xFF17332B)];
  if (h < 6.5) return const [Color(0xFF1B2B45), Color(0xFF4A4A6A), Color(0xFFC98E6B)]; // dawn
  if (h < 16.5) return const [Color(0xFF1F5B5A), Color(0xFF3F8A7E), Color(0xFF9CC7B2)]; // day
  return const [Color(0xFF2A2440), Color(0xFF8C4A3A), Color(0xFFE3A15C)]; // sunset
}

/// A moving picture: twinkling stars, a glowing moon, swaying lanterns over a skyline.
/// Stops animating when the tab is hidden (TickerMode) or the phone asks for less motion.
class LivingScene extends StatefulWidget {
  final Scene scene;
  final List<Color>? sky;
  final Widget? child;
  const LivingScene(this.scene, {super.key, this.sky, this.child});
  @override
  State<LivingScene> createState() => _LivingSceneState();
}

class _LivingSceneState extends State<LivingScene> with WidgetsBindingObserver {
  // A timer, not a Ticker: a Ticker makes Flutter draw 60 frames a second for a scene that
  // changes a dozen times, which kept a one-core phone 80% busy while nobody touched the screen.
  final _t = ValueNotifier<double>(0); // 0..1 over a 6-second loop
  Timer? _timer;
  bool _visible = true, _resumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    _resumed = s == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.of(context) && !MediaQuery.of(context).disableAnimations;
    _sync();
  }

  void _sync() {
    if (!(_visible && _resumed)) {
      _timer?.cancel();
      _timer = null; // so the next show starts a fresh 20 seconds
    } else {
      // 12 frames a second: the motion is slow, so this looks the same and halves the work.
      // It moves for 20 seconds each time the screen shows, then holds still: no battery spent while the phone sits open.
      _timer ??= Timer.periodic(const Duration(milliseconds: 80), (tm) {
        _t.value = (_t.value + 80 / 6000) % 1;
        if (tm.tick >= 250) tm.cancel();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        // Moving sky behind, still buildings cached in the middle, moving lights in front:
        // the still layer is drawn once instead of every frame.
        for (final l in _Layer.values)
          RepaintBoundary(
            child: CustomPaint(painter: _ScenePainter(widget.scene, widget.sky ?? skyFor(DateTime.now()), _t, l)),
          ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.transparent, C.bg], stops: [0, .62, 1]),
          ),
        ),
        if (widget.child != null) widget.child!,
      ]);
}

class _ScenePainter extends CustomPainter {
  final Scene scene;
  final List<Color> sky;
  final ValueListenable<double> t;
  final _Layer layer;
  _ScenePainter(this.scene, this.sky, this.t, this.layer) : super(repaint: layer == _Layer.still ? null : t);

  static final _stars = List.generate(70, (i) {
    final r = Random(i * 7 + 3);
    return (r.nextDouble(), r.nextDouble() * .6, .4 + r.nextDouble() * 1.3, r.nextDouble() * 2 * pi);
  });

  @override
  void paint(Canvas canvas, Size s) {
    final v = t.value * 2 * pi;
    final r = Offset.zero & s;
    canvas.clipRect(r);
    switch (layer) {
      case _Layer.back:
        canvas.drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: sky).createShader(r));
        final night = sky.first.computeLuminance() < .02;
        final star = Paint();
        for (final (x, y, size, phase) in _stars) {
          final a = (night ? .35 : .12) + .45 * (.5 + .5 * sin(v + phase));
          canvas.drawCircle(Offset(x * s.width, y * s.height), size, star..color = Colors.white.withValues(alpha: a.clamp(0, 1) * (night ? 1 : .35)));
        }
        if (scene == Scene.mosque) _moonGlow(canvas, Offset(s.width * .24, s.height * .26), s.width * .07, v);
        if (scene == Scene.kaaba) _moonGlow(canvas, Offset(s.width * .86, s.height * .25), s.width * .05, v);
      case _Layer.still:
        switch (scene) {
          case Scene.mosque:
            _skyline(canvas, s, s.height * .86);
          case Scene.kaaba:
            _haram(canvas, s);
          case Scene.mihrab:
            _mihrab(canvas, s);
        }
      case _Layer.front:
        switch (scene) {
          case Scene.mosque:
            _lanterns(canvas, s, v, [(.1, .34), (.88, .42), (.76, .22)]);
          case Scene.kaaba:
            _kiswaSweep(canvas, s, v);
            _lanterns(canvas, s, v, [(.1, .3), (.9, .3)]);
          case Scene.mihrab:
            _mihrabGlow(canvas, s, v);
            _lanterns(canvas, s, v, [(.12, .38), (.88, .38)]);
        }
    }
  }

  void _moonGlow(Canvas c, Offset o, double r, double v) {
    c.drawCircle(o, r * (3 + .2 * sin(v)), Paint()..shader = RadialGradient(colors: [C.gold.withValues(alpha: .28), Colors.transparent]).createShader(Rect.fromCircle(center: o, radius: r * 3.2)));
    c.saveLayer(Rect.fromCircle(center: o, radius: r * 1.2), Paint());
    c.drawCircle(o, r, Paint()..color = const Color(0xFFF6DDB0));
    c.drawCircle(o + Offset(r * .45, -r * .2), r * .85, Paint()..blendMode = BlendMode.clear);
    c.restore();
  }

  /// Domes and minarets with lit windows along the bottom.
  void _skyline(Canvas c, Size s, double base) {
    final w = s.width;
    final dark = Paint()..color = const Color(0xFF071510);
    final p = Path()..moveTo(0, s.height)..lineTo(0, base);
    void dome(double cx, double rw, double h) {
      p.lineTo(cx - rw, base);
      p.cubicTo(cx - rw, base - h * .7, cx - rw * .2, base - h * .8, cx, base - h);
      p.cubicTo(cx + rw * .2, base - h * .8, cx + rw, base - h * .7, cx + rw, base);
    }

    void minaret(double cx, double h) {
      p.lineTo(cx - 5, base);
      p.lineTo(cx - 5, base - h);
      p.lineTo(cx, base - h - 18);
      p.lineTo(cx + 5, base - h);
      p.lineTo(cx + 5, base);
    }

    minaret(w * .2, s.height * .34);
    dome(w * .38, w * .1, s.height * .2);
    dome(w * .58, w * .16, s.height * .3);
    minaret(w * .78, s.height * .42);
    dome(w * .9, w * .07, s.height * .14);
    p..lineTo(w, base)..lineTo(w, s.height)..close();
    c.drawPath(p, dark);
    final lit = Paint()..color = C.gold.withValues(alpha: .75);
    for (var i = 0; i < 9; i++) {
      final x = w * (.3 + i * .05);
      c.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(x, base - 14, 5, 9), topLeft: const Radius.circular(3), topRight: const Radius.circular(3)), lit);
    }
    c.drawCircle(Offset(w * .58, base - s.height * .3 - 6), 3, lit);
  }

  /// Hanging lanterns swinging gently from the top edge. (x, rope length) as fractions.
  void _lanterns(Canvas c, Size s, double v, List<(double, double)> at) {
    final gold = Paint()..shader = _goldGrad.createShader(const Rect.fromLTWH(0, 0, 100, 100));
    final rope = Paint()..color = C.gold.withValues(alpha: .6)..strokeWidth = 1;
    for (final (i, (fx, fl)) in at.indexed) {
      final top = Offset(fx * s.width, 0);
      final len = fl * s.height;
      final swing = sin(v + i * 1.7) * .06;
      c.save();
      c.translate(top.dx, top.dy);
      c.rotate(swing);
      c.drawLine(Offset.zero, Offset(0, len), rope);
      c.drawCircle(Offset(0, len + 26), 34, Paint()..shader = RadialGradient(colors: [C.gold.withValues(alpha: .35 + .08 * sin(v * 2 + i)), Colors.transparent]).createShader(Rect.fromCircle(center: Offset(0, len + 26), radius: 34)));
      c.translate(-22, len - 4);
      c.scale(.44);
      // the flame shows through the cut-out windows
      c.drawRect(const Rect.fromLTRB(37, 40, 63, 70), Paint()..color = const Color(0xFFFFD98A).withValues(alpha: .6 + .25 * sin(v * 3 + i)));
      c.saveLayer(const Rect.fromLTWH(0, 0, 100, 100), Paint());
      _lantern(c, gold);
      c.restore();
      c.restore();
    }
  }

  /// Arcades of the Haram behind a Kaaba in three-quarter view.
  void _haram(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final base = h * .9;
    // arcade
    final arc = Paint()..color = const Color(0xFF0B1E18);
    c.drawRect(Rect.fromLTRB(0, base - h * .26, w, h), arc);
    final lit = Paint()..color = C.gold.withValues(alpha: .26);
    final n = 9;
    for (var i = 0; i < n; i++) {
      final x = w * (i + .5) / n;
      c.drawPath(_arch(Rect.fromCenter(center: Offset(x, base - h * .14), width: w / n * .6, height: h * .17)), lit);
    }
    for (final x in [w * .06, w * .94, w * .3, w * .7]) {
      c.drawRect(Rect.fromLTRB(x - 6, base - h * .62, x + 6, base - h * .26), arc);
      c.drawPath(Path()..moveTo(x - 6, base - h * .62)..lineTo(x, base - h * .7)..lineTo(x + 6, base - h * .62)..close(), arc);
      c.drawCircle(Offset(x, base - h * .72), 2.5, lit);
    }
    // floor glow (the mataf)
    final floor = Rect.fromCenter(center: Offset(w / 2, base + 6), width: w * .9, height: h * .16);
    c.drawOval(floor, Paint()..shader = RadialGradient(colors: [const Color(0xFFF3E9D8).withValues(alpha: .35), Colors.transparent]).createShader(floor));
    // the Kaaba
    final k = w * .26, cx = w / 2, by = base + 2;
    final front = Path()..moveTo(cx - k * .62, by - k * .95)..lineTo(cx + k * .08, by - k * .85)..lineTo(cx + k * .08, by)..lineTo(cx - k * .62, by - k * .08)..close();
    final side = Path()..moveTo(cx + k * .08, by - k * .85)..lineTo(cx + k * .6, by - k * 1.02)..lineTo(cx + k * .6, by - k * .14)..lineTo(cx + k * .08, by)..close();
    final top = Path()..moveTo(cx - k * .62, by - k * .95)..lineTo(cx - k * .1, by - k * 1.12)..lineTo(cx + k * .6, by - k * 1.02)..lineTo(cx + k * .08, by - k * .85)..close();
    c.drawPath(top, Paint()..color = const Color(0xFF2A2A2A));
    c.drawPath(front, Paint()..color = const Color(0xFF101010));
    c.drawPath(side, Paint()..color = const Color(0xFF1C1C1C));
    final band = Paint()..shader = _goldGrad.createShader(Rect.fromLTWH(cx - k, by - k, k * 2, k));
    c.drawPath(Path()..moveTo(cx - k * .62, by - k * .76)..lineTo(cx + k * .08, by - k * .66)..lineTo(cx + k * .08, by - k * .58)..lineTo(cx - k * .62, by - k * .68)..close(), band);
    c.drawPath(Path()..moveTo(cx + k * .08, by - k * .66)..lineTo(cx + k * .6, by - k * .83)..lineTo(cx + k * .6, by - k * .75)..lineTo(cx + k * .08, by - k * .58)..close(), band);
    c.drawPath(Path()..moveTo(cx - k * .3, by - k * .42)..lineTo(cx - k * .12, by - k * .39)..lineTo(cx - k * .12, by - k * .1)..lineTo(cx - k * .3, by - k * .13)..close(), band);
  }

  // The star lattice is the same every frame; built once per size instead of a few hundred paths per frame.
  static Path? _latticePath;
  static Size? _latticeSize;
  static Path _lattice(Size s) {
    if (_latticeSize == s) return _latticePath!;
    final p = Path();
    for (var y = 0.0; y < s.height + 30; y += 30) {
      for (var x = (y ~/ 30).isEven ? 0.0 : 15.0; x < s.width + 30; x += 30) {
        for (var i = 0; i < 16; i++) {
          final a = i * pi / 8, rr = i.isEven ? 9.0 : 6.8;
          final o = Offset(x + cos(a) * rr, y + sin(a) * rr);
          i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
        }
        p.close();
      }
    }
    _latticeSize = s;
    return _latticePath = p;
  }

  /// A soft light sweeping over the kiswa.
  void _kiswaSweep(Canvas c, Size s, double v) {
    final w = s.width, h = s.height;
    final k = w * .26, cx = w / 2, by = h * .9 + 2;
    final front = Path()..moveTo(cx - k * .62, by - k * .95)..lineTo(cx + k * .08, by - k * .85)..lineTo(cx + k * .08, by)..lineTo(cx - k * .62, by - k * .08)..close();
    final sweep = (sin(v) + 1) / 2;
    c.drawPath(front, Paint()..shader = LinearGradient(colors: [Colors.transparent, Colors.white.withValues(alpha: .06), Colors.transparent], stops: [(sweep - .15).clamp(0, 1), sweep, (sweep + .15).clamp(0, 1)]).createShader(Rect.fromLTRB(cx - k * .62, by - k, cx + k * .08, by)));
  }

  /// The outline of a pointed arch, like a mihrab.
  static Path _mihrabArch(Size s) {
    final w = s.width, h = s.height;
    return Path()
      ..moveTo(w * .14, h)
      ..lineTo(w * .14, h * .48)
      ..quadraticBezierTo(w * .14, h * .14, w * .5, h * .04)
      ..quadraticBezierTo(w * .86, h * .14, w * .86, h * .48)
      ..lineTo(w * .86, h)
      ..close();
  }

  void _mihrabGlow(Canvas c, Size s, double v) {
    final w = s.width, h = s.height;
    c.save();
    c.clipPath(_mihrabArch(s));
    final glow = Rect.fromCircle(center: Offset(w / 2, h * .55), radius: w * .4);
    c.drawCircle(glow.center, glow.width / 2, Paint()..shader = RadialGradient(colors: [C.gold.withValues(alpha: .22 + .05 * sin(v)), Colors.transparent]).createShader(glow));
    c.restore();
  }

  /// The mihrab with its star lattice; drawn once into the still layer.
  void _mihrab(Canvas c, Size s) {
    final outer = _mihrabArch(s);
    c.drawPath(outer, Paint()..color = const Color(0xFF0A1C16).withValues(alpha: .85));
    c.save();
    c.clipPath(outer);
    c.drawPath(_lattice(s), Paint()..style = PaintingStyle.stroke..strokeWidth = .7..color = C.gold.withValues(alpha: .15));
    c.restore();
    c.drawPath(outer, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..shader = _goldGrad.createShader(Offset.zero & s));
  }

  @override
  bool shouldRepaint(_ScenePainter o) => o.scene != scene || o.sky != sky || o.layer != layer;
}

/// The day as an arc from Fajr (right) to Isha (left), a dot per prayer and the sun or moon at "now".
class DayArc extends StatelessWidget {
  final List<DateTime> prayers;
  final DateTime now;
  final int next;
  const DayArc(this.prayers, this.now, this.next, {super.key});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: _frac(now)),
        duration: const Duration(milliseconds: 1400),
        curve: Curves.easeOutCubic,
        builder: (_, f, __) => CustomPaint(size: const Size(double.infinity, 70), painter: _ArcPainter(prayers.map(_frac).toList(), f, next)),
      );

  double _frac(DateTime t) {
    final a = prayers.first.subtract(const Duration(minutes: 40)), b = prayers.last.add(const Duration(minutes: 40));
    return (t.difference(a).inSeconds / b.difference(a).inSeconds).clamp(0.0, 1.0);
  }
}

class _ArcPainter extends CustomPainter {
  final List<double> at;
  final double now;
  final int next;
  _ArcPainter(this.at, this.now, this.next);

  Offset _p(Size s, double f) {
    final a = pi * f; // RTL: starts on the right
    return Offset(s.width / 2 + cos(a) * s.width * .42, s.height - sin(a) * s.height * .85);
  }

  @override
  void paint(Canvas canvas, Size s) {
    final path = Path();
    for (var i = 0; i <= 40; i++) {
      final o = _p(s, i / 40);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = C.cream.withValues(alpha: .35));
    for (final (i, f) in at.indexed) {
      final o = _p(s, f);
      canvas.drawCircle(o, i == next ? 5 : 3.5, Paint()..color = i == next ? C.gold : C.cream.withValues(alpha: .7));
    }
    final o = _p(s, now);
    final day = now > at[0] && now < at[3];
    canvas.drawCircle(o, 16, Paint()..shader = RadialGradient(colors: [(day ? const Color(0xFFFFE08A) : C.cream).withValues(alpha: .7), Colors.transparent]).createShader(Rect.fromCircle(center: o, radius: 16)));
    canvas.drawCircle(o, 6, Paint()..color = day ? const Color(0xFFFFE08A) : C.cream);
  }

  @override
  bool shouldRepaint(_ArcPainter o) => o.now != now || o.next != next;
}
