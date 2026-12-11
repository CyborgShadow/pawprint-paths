import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../art.dart';
import '../engine.dart';
import '../game.dart';
import 'theme.dart';

/// The park: grass tiles, flower beds, fences, the trail and the corgi.
class BoardView extends StatefulWidget {
  final Game g;
  const BoardView(this.g, {super.key});
  @override
  State<BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<BoardView> with TickerProviderStateMixin {
  Game get g => widget.g;
  late final shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  late final party = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  int _bump = 0, _cheer = 0;
  bool dragging = false;
  Offset? last;
  double tile = 1;

  @override
  void initState() {
    super.initState();
    _bump = g.bump;
    _cheer = g.cheer;
  }

  @override
  void dispose() {
    shake.dispose();
    party.dispose();
    super.dispose();
  }

  int? cellAt(Offset o) {
    final pz = g.w!.pz;
    final x = (o.dx / tile).floor(), y = (o.dy / tile).floor();
    if (x < 0 || y < 0 || x >= pz.w || y >= pz.h) return null;
    return y * pz.w + x;
  }

  void _down(Offset o) {
    final s = g.w;
    final c = cellAt(o);
    dragging = false;
    if (s == null || c == null || s.done) return;
    last = o;
    if (c == s.head) {
      dragging = true;
    } else if (s.path.contains(c)) {
      g.rewindTo(c);
      dragging = true;
    } else if (s.pz.canStep(s.head, c)) {
      dragging = g.step(c);
    }
  }

  void _move(Offset o) {
    if (!dragging || last == null) return;
    final from = last!;
    final d = o - from;
    final n = math.max(1, (d.distance / (tile / 4)).ceil());
    for (var k = 1; k <= n; k++) {
      final c = cellAt(from + d * (k / n));
      final s = g.w;
      if (c == null || s == null || s.done) break;
      if (c == s.head) continue;
      // only switch tiles once the finger is well inside the new one
      final cx = (c % s.pz.w + .5) * tile, cy = (c ~/ s.pz.w + .5) * tile;
      final p = from + d * (k / n);
      if ((p.dx - cx).abs() > tile * .42 || (p.dy - cy).abs() > tile * .42) continue;
      if (s.path.length >= 2 && c == s.path[s.path.length - 2]) {
        g.step(c);
      } else if (s.pz.canStep(s.head, c) && !s.path.contains(c)) {
        if (!g.step(c)) break;
      }
    }
    last = o;
  }

  @override
  Widget build(BuildContext context) {
    final s = g.w!;
    final pz = s.pz;
    final p = Pal.of(context);
    if (g.bump != _bump) {
      _bump = g.bump;
      shake.forward(from: 0);
    }
    if (g.cheer != _cheer) {
      _cheer = g.cheer;
      party.forward(from: 0);
    }
    return LayoutBuilder(builder: (context, box) {
      tile = math.min(box.maxWidth / pz.w, box.maxHeight / pz.h).floorToDouble();
      final bw = tile * pz.w, bh = tile * pz.h;
      final head = s.head;
      final hx = (head % pz.w) * tile, hy = (head ~/ pz.w) * tile;
      final dir = s.path.length >= 2 ? head - s.path[s.path.length - 2] : 0;
      final flip = dir == -1;
      final board = SizedBox(
        width: bw,
        height: bh,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(child: CustomPaint(painter: _ParkPainter(pz, s.path, p, tile))),
          for (var i = 0; i < pz.size; i++)
            if (pz.hole[i])
              Positioned(
                left: (i % pz.w) * tile + tile * .06,
                top: (i ~/ pz.w) * tile + tile * .06,
                child: ExcludeSemantics(child: Svg(flowersSvg(i * 7 + pz.w), size: tile * .88)),
              ),
          Positioned(
            left: (pz.end % pz.w) * tile + tile * .04,
            top: (pz.end ~/ pz.w) * tile + tile * .08,
            child: ExcludeSemantics(child: Svg(bedSvg, size: tile * .92)),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOut,
            left: hx + tile * .07,
            top: hy - tile * (s.done ? -.02 : .06),
            child: IgnorePointer(
              child: Transform.flip(
                flipX: flip,
                child: Corgi(g.pup, size: tile * .86, mood: s.done ? 'sleepy' : 'happy', tongue: !s.done),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: party,
                builder: (_, _) => party.value == 0 || party.value == 1
                    ? const SizedBox()
                    : CustomPaint(painter: _Confetti(party.value, Offset(hx + tile / 2, hy + tile / 2), tile)),
              ),
            ),
          ),
        ]),
      );
      return Center(
        child: Semantics(
          container: true,
          identifier: 'board',
          label: '${g.modeLabel} board, ${pz.w} by ${pz.h}. ${s.path.length} of ${pz.open} tiles walked.',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (d) => _down(d.localPosition),
            onPanUpdate: (d) => _move(d.localPosition),
            onPanEnd: (_) => dragging = false,
            onTapDown: (d) => _down(d.localPosition),
            child: AnimatedBuilder(
              animation: shake,
              child: board,
              builder: (_, child) {
                final t = shake.value;
                final x = t == 0 || t == 1 ? 0.0 : math.sin(t * math.pi * 5) * 7 * (1 - t);
                return Transform.translate(offset: Offset(x, 0), child: child);
              },
            ),
          ),
        ),
      );
    });
  }
}

class _ParkPainter extends CustomPainter {
  final Puzzle pz;
  final List<int> path;
  final Pal p;
  final double t;
  _ParkPainter(this.pz, List<int> path, this.p, this.t) : path = List.of(path);

  Offset center(int i) => Offset((i % pz.w + .5) * t, (i ~/ pz.w + .5) * t);

  @override
  void paint(Canvas c, Size size) {
    final r = Radius.circular(t * .22);
    final whole = RRect.fromRectAndRadius(Offset.zero & size, r);
    // soft shadow and outline
    c.drawRRect(whole.shift(const Offset(0, 5)), Paint()..color = const Color(0x33000000));
    c.save();
    c.clipRRect(whole);
    final index = {for (var k = 0; k < path.length; k++) path[k]: k};
    for (var i = 0; i < pz.size; i++) {
      final rect = Rect.fromLTWH((i % pz.w) * t, (i ~/ pz.w) * t, t, t);
      final even = (i % pz.w + i ~/ pz.w).isEven;
      c.drawRect(rect, Paint()..color = pz.hole[i] ? p.soil : (even ? p.grassA : p.grassB));
      final k = index[i];
      if (k != null) {
        c.drawRect(rect, Paint()..color = p.walked.withValues(alpha: .55));
        c.drawRect(rect, Paint()..color = trail(k, pz.open).withValues(alpha: .16));
      }
      // a few blades of grass for texture
      if (!pz.hole[i] && k == null) {
        final g = Paint()
          ..color = const Color(0x22FFFFFF)
          ..strokeWidth = math.max(1, t * .025)
          ..strokeCap = StrokeCap.round;
        final seed = (i * 37) % 11;
        final bx = rect.left + t * (.2 + seed * .05), by = rect.top + t * (.25 + (seed % 5) * .1);
        c.drawLine(Offset(bx, by), Offset(bx - t * .03, by - t * .08), g);
        c.drawLine(Offset(bx + t * .05, by), Offset(bx + t * .07, by - t * .09), g);
      }
    }
    c.restore();
    c.drawRRect(whole.deflate(1.5), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = p.line);

    // trail ribbon
    final w = t * .3;
    for (var k = 1; k < path.length; k++) {
      final a = center(path[k - 1]), b = center(path[k]);
      c.drawLine(a, b, Paint()
        ..color = trail(k, pz.open)
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round);
    }
    // start mat
    c.drawCircle(center(pz.start), t * .2, Paint()..color = trail(0, pz.open));
    // paw prints along the trail
    for (var k = 0; k < path.length - 1; k++) {
      final a = center(path[k]), b = center(path[k + 1]);
      final ang = math.atan2(b.dy - a.dy, b.dx - a.dx) + math.pi / 2;
      _paw(c, a, t * .12, ang, const Color(0xEEFFFFFF));
    }

    // fences
    for (final f in pz.fences) {
      final a = f >> 12, b = f & 0xFFF;
      final ax = a % pz.w, ay = a ~/ pz.w;
      Offset s, e;
      if (b == a + 1) {
        s = Offset((ax + 1) * t, ay * t + t * .1);
        e = Offset((ax + 1) * t, (ay + 1) * t - t * .1);
      } else {
        s = Offset(ax * t + t * .1, (ay + 1) * t);
        e = Offset((ax + 1) * t - t * .1, (ay + 1) * t);
      }
      final th = math.max(4.0, t * .11);
      c.drawLine(s, e, Paint()
        ..color = const Color(0xFF5A3714)
        ..strokeWidth = th + 3
        ..strokeCap = StrokeCap.round);
      c.drawLine(s, e, Paint()
        ..color = const Color(0xFFC98A4B)
        ..strokeWidth = th
        ..strokeCap = StrokeCap.round);
      for (final q in [s, e, Offset.lerp(s, e, .5)!]) {
        c.drawCircle(q, th * .78, Paint()..color = const Color(0xFF5A3714));
        c.drawCircle(q, th * .55, Paint()..color = const Color(0xFFE0A866));
      }
    }
  }

  void _paw(Canvas c, Offset at, double r, double ang, Color color) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(ang);
    final paint = Paint()..color = color;
    c.drawOval(Rect.fromCenter(center: Offset(0, r * .35), width: r * 1.3, height: r * 1.05), paint);
    for (final (x, y) in [(-.72, -.35), (-.26, -.8), (.26, -.8), (.72, -.35)]) {
      c.drawOval(Rect.fromCenter(center: Offset(x * r, y * r), width: r * .48, height: r * .58), paint);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _ParkPainter old) =>
      old.pz != pz || old.p != p || old.t != t || old.path.length != path.length || !_eq(old.path, path);

  static bool _eq(List<int> a, List<int> b) {
    for (var k = 0; k < a.length; k++) {
      if (a[k] != b[k]) return false;
    }
    return true;
  }
}

class _Confetti extends CustomPainter {
  final double v;
  final Offset at;
  final double t;
  _Confetti(this.v, this.at, this.t);
  static const colors = [coral, sun, Color(0xFF3BCEAC), Color(0xFF4EA8DE), Color(0xFF9B5DE5), Color(0xFFFF9F1C)];
  @override
  void paint(Canvas c, Size size) {
    final rnd = math.Random(3);
    for (var k = 0; k < 46; k++) {
      final a = rnd.nextDouble() * math.pi * 2, sp = (.8 + rnd.nextDouble() * 1.8) * t * 2.2;
      final pos = at + Offset(math.cos(a) * sp * v, math.sin(a) * sp * v + v * v * t * 2.5);
      final paint = Paint()..color = colors[k % colors.length].withValues(alpha: 1 - v * v);
      c.save();
      c.translate(pos.dx, pos.dy);
      c.rotate(v * 8 + k);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: t * .14, height: t * .08), const Radius.circular(2)), paint);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _Confetti old) => old.v != v;
}
