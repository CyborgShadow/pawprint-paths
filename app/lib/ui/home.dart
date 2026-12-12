import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../art.dart';
import '../game.dart';
import 'board.dart';
import 'sheets.dart';
import 'theme.dart';
import 'widgets.dart';

class Home extends StatefulWidget {
  final Game g;
  const Home(this.g, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  Game get g => widget.g;
  final focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    g.addListener(_changed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    g.removeListener(_changed);
    focus.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => g.lifecycle(state == AppLifecycleState.resumed);

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.escape) {
      if (g.sheet == Sheet.start) {
        g.playPressed();
      } else if (g.sheet != Sheet.none) {
        g.close();
      } else {
        g.toMenu();
      }
      return KeyEventResult.handled;
    }
    final s = g.w;
    if (g.sheet != Sheet.none || s == null) return KeyEventResult.ignored;
    final pz = s.pz, h = s.head, x = h % pz.w, y = h ~/ pz.w;
    int? to;
    if (k == LogicalKeyboardKey.arrowUp && y > 0) to = h - pz.w;
    if (k == LogicalKeyboardKey.arrowDown && y < pz.h - 1) to = h + pz.w;
    if (k == LogicalKeyboardKey.arrowLeft && x > 0) to = h - 1;
    if (k == LogicalKeyboardKey.arrowRight && x < pz.w - 1) to = h + 1;
    if (to != null) {
      g.step(to);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.keyZ || k == LogicalKeyboardKey.backspace) {
      g.undo();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.keyH) {
      g.hint();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final mq = MediaQuery.of(context);
    final w = mq.size.width, h = mq.size.height;
    final pad = mq.padding;
    final narrow = w < 700;
    final wide = w > h * 1.15 && w >= 600;
    final edge = narrow ? 10.0 : 18.0;
    final s = g.w;

    final header = Row(children: [
      BackPill('Menu', label: 'Back to menu', onTap: g.toMenu),
      SizedBox(width: narrow ? 6 : 10),
      Corgi(g.pup, size: narrow ? 38 : 48),
      const SizedBox(width: 8),
      Expanded(
        // The name shows only when it fits next to the Menu button (it's on the title screen anyway).
        child: LayoutBuilder(builder: (context, box) {
          final style = fredoka(narrow ? (w <= 360 ? 22 : 25) : 34, p.ink, weight: 700, height: 1.05);
          final tp = TextPainter(
            text: TextSpan(text: 'Pawprint Paths', style: style),
            textDirection: TextDirection.ltr,
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          final fits = tp.width <= box.maxWidth;
          tp.dispose();
          if (!fits) return const SizedBox();
          return Text('Pawprint Paths', maxLines: 1, softWrap: false, style: style);
        }),
      ),
      IcoBtn(g.soundOn ? 'soundOn' : 'soundOff',
          label: g.soundOn ? 'Mute sound' : 'Turn sound on', size: narrow ? 40 : 44, onTap: g.toggleSound),
      const SizedBox(width: 8),
      IcoBtn('menu', label: 'Open menu', size: narrow ? 40 : 44, onTap: () {
        g.click();
        g.open(Sheet.drawer);
      }),
    ]);

    final chips = s == null
        ? const SizedBox()
        : Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Pill(dark: true, child: Text(g.modeLabel)),
            Pill(child: Text(fmt(s.secs))),
            Semantics(
              label: '${s.path.length} of ${s.pz.open} tiles walked',
              excludeSemantics: true,
              child: Pill(child: Text('${s.path.length}/${s.pz.open}')),
            ),
          ]);

    final bubble = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: p.surf, borderRadius: BorderRadius.circular(16)),
      child: Semantics(liveRegion: true, child: Text(g.msg, style: nunito(narrow ? 14 : 15, p.ink, height: 1.3))),
    );

    final tools = Row(children: [
      Expanded(child: _Tool('undo', 'Undo', g.undo)),
      const SizedBox(width: 8),
      Expanded(child: _Tool('restart', 'Restart', g.restart)),
      const SizedBox(width: 8),
      Expanded(child: _Tool('hint', 'Hint', g.hint, hot: true)),
    ]);

    final boardArea = s == null ? const SizedBox() : BoardView(g);

    Widget body;
    if (wide) {
      body = Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: Padding(padding: const EdgeInsets.all(8), child: boardArea)),
        const SizedBox(width: 16),
        SizedBox(
          width: math.min(360, w * .36),
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              header,
              const SizedBox(height: 12),
              chips,
              const SizedBox(height: 10),
              bubble,
              const SizedBox(height: 12),
              tools,
            ]),
          ),
        ),
      ]);
    } else {
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        header,
        const SizedBox(height: 8),
        chips,
        const SizedBox(height: 8),
        bubble,
        const SizedBox(height: 10),
        Expanded(child: boardArea),
        const SizedBox(height: 10),
        tools,
      ]);
    }

    return Focus(
      focusNode: focus,
      autofocus: true,
      onKeyEvent: _key,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.bg, p.bg2]),
        ),
        child: Stack(children: [
          Positioned.fill(child: _Clouds(p)),
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.fromLTRB(math.max(edge, pad.left), math.max(edge, pad.top + 4),
                  math.max(edge, pad.right), math.max(edge, pad.bottom + 6)),
              child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1200), child: body)),
            ),
          ),
          if (g.sheet != Sheet.none) Positioned.fill(child: BlockSemantics(child: SheetHost(g))),
        ]),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  final String icon, label;
  final VoidCallback onTap;
  final bool hot;
  const _Tool(this.icon, this.label, this.onTap, {this.hot = false});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final fg = hot ? navy : p.ink;
    return Press(
      onTap: onTap,
      color: hot ? sun : p.surf,
      shadow: p.line,
      label: label,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Ico(icon, color: fg, size: 22),
        const SizedBox(height: 2),
        Text(label, textAlign: TextAlign.center, style: fredoka(15, fg)),
      ]),
    );
  }
}

/// Puffy clouds drifting by in the sky.
class _Clouds extends StatefulWidget {
  final Pal p;
  const _Clouds(this.p);
  @override
  State<_Clouds> createState() => _CloudsState();
}

class _CloudsState extends State<_Clouds> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(seconds: 90))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: c,
          builder: (_, _) => CustomPaint(painter: _CloudPainter(still ? .3 : c.value, widget.p)),
        ),
      ),
    );
  }
}

class _CloudPainter extends CustomPainter {
  final double t;
  final Pal p;
  _CloudPainter(this.t, this.p);
  @override
  void paint(Canvas c, Size s) {
    final dark = p == Pal.dark;
    final paint = Paint()..color = dark ? const Color(0x14FFFFFF) : const Color(0x8CFFFFFF);
    for (var k = 0; k < 4; k++) {
      final speed = .6 + k * .25;
      final x = ((t * speed + k * .29) % 1.3 - .15) * s.width;
      final y = s.height * (.08 + k * .23);
      final r = 22.0 + k * 6;
      for (final (dx, dy, rr) in [(0.0, 0.0, 1.0), (1.1, .25, .8), (-1.0, .3, .75), (.4, -.45, .8)]) {
        c.drawCircle(Offset(x + dx * r, y + dy * r), r * rr, paint);
      }
    }
    if (dark) {
      final star = Paint()..color = const Color(0x66FFF3B0);
      for (var k = 0; k < 24; k++) {
        c.drawCircle(Offset((k * 137.5) % s.width, (k * 89.3) % (s.height * .9)), 1.2 + (k % 3) * .5, star);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CloudPainter old) => old.t != t || old.p != p;
}
