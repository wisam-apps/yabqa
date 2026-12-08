import 'dart:math';

import 'package:flutter/material.dart';

import 'art.dart';
import 'theme.dart';

/// Night sky with stars, crescent and a mosque skyline, drawn in code (no image assets).
class NightSky extends StatelessWidget {
  final Widget child;
  final bool mosque, moon;
  const NightSky({super.key, required this.child, this.mosque = true, this.moon = true});

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _SkyPainter(mosque, moon), child: child);
}

class _SkyPainter extends CustomPainter {
  final bool mosque, moon;
  _SkyPainter(this.mosque, this.moon);

  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.drawRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.bgTop, C.bg, Color(0xFF1E3B32)]).createShader(r));
    // soft glow behind the skyline
    c.drawCircle(Offset(s.width * .5, s.height * .95), s.width * .7, Paint()..shader = RadialGradient(colors: [C.gold.withValues(alpha: .16), Colors.transparent]).createShader(Rect.fromCircle(center: Offset(s.width * .5, s.height * .95), radius: s.width * .7)));
    final rnd = Random(7);
    final star = Paint()..color = C.cream;
    for (var i = 0; i < 60; i++) {
      star.color = C.cream.withValues(alpha: .15 + rnd.nextDouble() * .6);
      c.drawCircle(Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height * .55), rnd.nextDouble() * 1.3 + .3, star);
    }
    if (moon) _moon(c, s);
    if (mosque) _mosque(c, s);
  }

  void _moon(Canvas c, Size s) {
    final r = Offset.zero & s;
    final mc = Offset(s.width * .22, s.height * .16);
    final mr = min(s.width, s.height) * .07;
    c.saveLayer(r, Paint());
    c.drawCircle(mc, mr, Paint()..color = C.cream.withValues(alpha: .9));
    c.drawCircle(mc + Offset(mr * .45, -mr * .2), mr * .88, Paint()..blendMode = BlendMode.clear);
    c.restore();
  }

  void _mosque(Canvas c, Size s) {
    final base = s.height;
    final w = s.width;
    final p = Paint()..color = const Color(0xFF0B1A15).withValues(alpha: .85);
    final glow = Paint()..color = C.gold.withValues(alpha: .55);
    final h = min(s.height * .2, w * .3); // minarets sit at ±1.15h, so keep 2.3h inside the width
    final cx = w / 2;
    // body
    c.drawRect(Rect.fromLTRB(cx - h * .9, base - h * .42, cx + h * .9, base), p);
    // main dome
    final dome = Path()
      ..moveTo(cx - h * .45, base - h * .42)
      ..quadraticBezierTo(cx - h * .48, base - h * .95, cx, base - h * 1.02)
      ..quadraticBezierTo(cx + h * .48, base - h * .95, cx + h * .45, base - h * .42)
      ..close();
    c.drawPath(dome, p);
    c.drawRect(Rect.fromCenter(center: Offset(cx, base - h * 1.08), width: 2, height: h * .12), glow);
    // side domes
    for (final dx in [-.62, .62]) {
      c.drawCircle(Offset(cx + h * dx, base - h * .42), h * .17, p);
    }
    // minarets
    for (final dx in [-1.15, 1.15]) {
      final x = cx + h * dx;
      c.drawRect(Rect.fromLTRB(x - h * .05, base - h * 1.05, x + h * .05, base), p);
      c.drawPath(Path()..moveTo(x - h * .07, base - h * 1.05)..lineTo(x, base - h * 1.25)..lineTo(x + h * .07, base - h * 1.05)..close(), p);
      c.drawRect(Rect.fromLTRB(x - h * .07, base - h * .8, x + h * .07, base - h * .76), glow);
    }
    // lit windows
    for (var i = -3; i <= 3; i++) {
      final x = cx + i * h * .2;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - h * .035, base - h * .3, h * .07, h * .16), Radius.circular(h * .035)), glow);
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.mosque != mosque || old.moon != moon;
}

/// The "يبقى" logo: crescent over the word, Yabqa underneath.
class Logo extends StatelessWidget {
  final double size;
  final bool latin;
  const Logo({super.key, this.size = 64, this.latin = true});

  @override
  Widget build(BuildContext context) {
    final gold = TextStyle(
      fontFamily: 'Amiri',
      fontWeight: FontWeight.bold,
      fontSize: size,
      height: 1.1,
      foreground: Paint()..shader = const LinearGradient(colors: [Color(0xFFF6D9A8), C.gold, C.goldDeep]).createShader(Rect.fromLTWH(0, 0, size * 2, size)),
    );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.nightlight_round, color: C.gold, size: size * .38),
      Text('يبقى', style: gold),
      if (latin) Text('Yabqa', style: TextStyle(fontFamily: 'Amiri', fontSize: size * .3, letterSpacing: 3, color: C.cream)),
    ]);
  }
}

class GoldDivider extends StatelessWidget {
  final String text;
  const GoldDivider(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Divider(color: C.gold.withValues(alpha: .4))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(text, style: const TextStyle(fontFamily: 'Amiri', fontSize: 18, color: C.cream))),
        Expanded(child: Divider(color: C.gold.withValues(alpha: .4))),
      ]);
}

/// A rounded card with the gold hairline used across the design.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color});

  @override
  Widget build(BuildContext context) => Card(
        color: color,
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

/// Ring of prayer beads; [filled] of [total] are gold.
class Beads extends CustomPainter {
  final int filled, total;
  Beads(this.filled, this.total);

  @override
  void paint(Canvas c, Size s) {
    final center = s.center(Offset.zero);
    final radius = s.shortestSide / 2 - 10;
    c.drawCircle(center, radius, Paint()
      ..color = C.gold.withValues(alpha: .35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    for (var i = 0; i < total; i++) {
      final a = -pi / 2 + 2 * pi * i / total;
      final o = center + Offset(cos(a), sin(a)) * radius;
      final on = i < filled;
      c.drawCircle(o, 8, Paint()..shader = RadialGradient(colors: on ? [const Color(0xFFF8E2BC), C.gold, C.goldDeep] : [C.cardHi, C.card]).createShader(Rect.fromCircle(center: o, radius: 8)));
    }
  }

  @override
  bool shouldRepaint(Beads old) => old.filled != filled || old.total != total;
}

/// Simple Kaaba for the qibla compass.
class KaabaPainter extends CustomPainter {
  const KaabaPainter();
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromCenter(center: s.center(Offset.zero), width: s.width * .8, height: s.height * .8);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)), Paint()..color = const Color(0xFF111111));
    c.drawRect(Rect.fromLTWH(r.left, r.top + r.height * .22, r.width, r.height * .12), Paint()..color = C.gold);
  }

  @override
  bool shouldRepaint(_) => false;
}

/// One of the art backgrounds in assets/img, darkened toward [C.bg] so text stays readable.
/// [align] picks which part of the picture shows; [fade] is where the dark gradient starts.
class Backdrop extends StatelessWidget {
  final String image;
  final Widget child;
  final Alignment align;
  final double fade, dim;
  const Backdrop(this.image, {super.key, required this.child, this.align = Alignment.center, this.fade = .45, this.dim = .25});

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.passthrough, children: [
        Positioned.fill(
          child: Image.asset('assets/img/$image.jpg', fit: BoxFit.cover, alignment: align, gaplessPlayback: true),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black.withValues(alpha: dim + .2), Colors.black.withValues(alpha: dim), C.bg],
                stops: [0, fade, 1],
              ),
            ),
          ),
        ),
        child,
      ]);
}

/// Section icon: the gold tile with a Material icon. Use [GoldTile] directly for our own glyphs.
class IconBadge extends StatelessWidget {
  final IconData icon;
  final double size;
  const IconBadge(this.icon, {super.key, this.size = 56});

  @override
  Widget build(BuildContext context) => GoldTile(Glyph.icon(icon), size: size);
}

/// Eight-pointed star (rub el hizb) centred at [c].
Path octagram(Offset c, double r) {
  final p = Path();
  for (var i = 0; i < 16; i++) {
    final a = i * pi / 8 - pi / 2, rr = i.isEven ? r : r * .76;
    final o = c + Offset(cos(a) * rr, sin(a) * rr);
    i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

/// Every pushed page rises in: fade, a small slide up and a slight zoom. The page underneath dims back.
/// Transforms only (no blur), so it stays smooth on weak phones.
class FadeSlideTransitions extends PageTransitionsBuilder {
  const FadeSlideTransitions();
  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> a, Animation<double> b, Widget child) {
    final inn = CurvedAnimation(parent: a, curve: Curves.easeOutQuart, reverseCurve: Curves.easeInCubic);
    final out = CurvedAnimation(parent: b, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: Tween(begin: 1.0, end: .55).animate(out),
      child: ScaleTransition(
        scale: Tween(begin: 1.0, end: .96).animate(out),
        child: FadeTransition(
          opacity: inn,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, .06), end: Offset.zero).animate(inn),
            child: ScaleTransition(scale: Tween(begin: .97, end: 1.0).animate(inn), child: child),
          ),
        ),
      ),
    );
  }
}
