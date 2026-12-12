import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../art.dart';
import '../game.dart';
import 'theme.dart';
import 'widgets.dart';

/// Shows the "All games" link on the title screen. Only the web version links
/// back to the website; tests can turn it on to check the layout.
bool showAllGames = kIsWeb;

/// Every pop-up card: title screen, menu, how to play, stats, pups, and the win.
class SheetHost extends StatelessWidget {
  final Game g;
  const SheetHost(this.g, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final mq = MediaQuery.of(context);
    final start = g.sheet == Sheet.start;
    final dismissable = !start && g.sheet != Sheet.win;
    final content = switch (g.sheet) {
      Sheet.start => _start(context, p),
      Sheet.drawer => _drawer(context, p),
      Sheet.how => _how(context, p),
      Sheet.stats => _stats(context, p),
      Sheet.pups => _pups(context, p),
      Sheet.win => _win(context, p),
      Sheet.none => const SizedBox(),
    };
    return Stack(children: [
      Positioned.fill(
        child: GestureDetector(
          onTap: dismissable ? g.close : null,
          child: Container(color: start ? Pal.of(context).bg : const Color(0x8C0B1030)),
        ),
      ),
      Positioned.fill(
        child: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (start && showAllGames)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: BackPill('All games', label: 'Back to all games on cyborgshadow.com', onTap: () {
                  g.click();
                  launchUrl(Uri.parse('https://cyborgshadow.com/'), webOnlyWindowName: '_self');
                }),
              ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: mq.size.height < 500 ? 8 : 20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                      decoration: BoxDecoration(
                        color: start ? const Color(0x00000000) : p.surf,
                        borderRadius: BorderRadius.circular(24),
                        border: start ? null : Border.all(color: p.line, width: 3),
                        boxShadow:
                            start ? null : [BoxShadow(color: p.line.withValues(alpha: .5), offset: const Offset(0, 6))],
                      ),
                      child: DefaultTextStyle(style: nunito(16, p.ink), child: content),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }

  Widget _title(Pal p, String t, {bool close = true}) => Row(children: [
        Expanded(child: Text(t, style: fredoka(26, p.ink, weight: 700))),
        if (close) IcoBtn('close', label: 'Close', size: 40, onTap: () {
          g.click();
          g.close();
        }),
      ]);

  Widget _gap([double h = 10]) => SizedBox(height: h);

  Widget _start(BuildContext context, Pal p) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Center(child: Bob(child: Corgi(g.pup, size: 150))),
      _gap(8),
      Text('Pawprint Paths', textAlign: TextAlign.center, style: fredoka(42, p.ink, weight: 700)),
      _gap(4),
      Text('A cozy corgi walking puzzle', textAlign: TextAlign.center, style: nunito(18, p.soft)),
      _gap(22),
      Btn(_playLabel, hot: true, fontSize: 22, minHeight: 58, onTap: g.playPressed),
      _gap(14),
      Text('No ads. No tracking. Just a good pup.', textAlign: TextAlign.center, style: nunito(14, p.soft, weight: 600)),
    ]);
  }

  String get _playLabel {
    final s = g.w;
    if (s != null && !s.done && s.kind != 'level') return 'Continue ${g.modeLabel.toLowerCase()}';
    return g.level > 1 ? 'Play Level ${g.level}' : 'Let\'s walk!';
  }

  Widget _drawer(BuildContext context, Pal p) {
    final s = g.w;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(p, 'Menu'),
      _gap(),
      if (s != null && s.kind != 'level')
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Btn('Back to Level ${g.level}', onTap: () {
            g.click();
            g.sheet = Sheet.none;
            g.startLevel();
          }),
        ),
      Btn(g.dailyDone ? 'Daily walk (done today!)' : 'Daily walk', hot: !g.dailyDone, onTap: () {
        g.click();
        g.sheet = Sheet.none;
        g.startDaily();
      }),
      _gap(),
      Btn(g.solved >= 10 ? 'Free walk (random park)' : 'Free walk (after Level 10)', onTap: g.solved >= 10
          ? () {
              g.sheet = Sheet.none;
              g.click();
              g.startFree();
            }
          : null),
      _gap(),
      Btn('Choose your pup', onTap: () {
        g.click();
        g.open(Sheet.pups);
      }),
      _gap(),
      Btn('How to play', onTap: () {
        g.click();
        g.open(Sheet.how);
      }),
      _gap(),
      Btn('Stats', onTap: () {
        g.click();
        g.open(Sheet.stats);
      }),
      _gap(16),
      Toggle('Music', 'A gentle lo-fi loop', value: g.music, onChanged: g.setMusic),
      _gap(8),
      Toggle('Sound effects', 'Steps, sniffs and happy barks', value: g.sfx, onChanged: g.setSfx),
      _gap(8),
      Toggle('Vibration', 'A little tap with every step', value: g.haptics, onChanged: g.setHaptics),
      _gap(16),
      Text('No ads, no accounts, no tracking. Your progress stays on this device.',
          textAlign: TextAlign.center, style: nunito(13.5, p.soft, weight: 600)),
      _gap(6),
      Wrap(alignment: WrapAlignment.center, spacing: 16, children: [
        _Link('Privacy', 'https://cyborgshadow.com/privacy.html'),
        _Link('Terms', 'https://cyborgshadow.com/terms.html'),
        _Link('More games', 'https://cyborgshadow.com/'),
      ]),
    ]);
  }

  Widget _how(BuildContext context, Pal p) {
    Widget row(Widget art, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 52, height: 52, child: art),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: nunito(16, p.ink, height: 1.35))),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(p, 'How to play'),
      _gap(12),
      row(Corgi(g.pup, size: 52), '${pups[g.pup].name} wants a walk! Drag from the pup (or tap the next tile) to walk.'),
      row(_MiniPaws(), 'Visit every grass tile exactly once. No tile twice!'),
      row(const Svg(bedSvg, size: 52), 'Finish on the cozy bed. It only opens once every tile is walked.'),
      row(Svg(flowersSvg(1), size: 52), 'Walk around flower beds, and never through a fence.'),
      row(Center(child: Ico('undo', color: p.ink, size: 30)),
          'Drag back to retrace, or tap any walked tile to rewind to it. Hints show the way when you\'re stuck.'),
      _gap(4),
      Text('Every park has exactly one route. A new level appears every time you finish, and a daily walk waits each morning.',
          style: nunito(14.5, p.soft, weight: 600)),
      _gap(14),
      Btn('Got it!', hot: true, onTap: () {
        g.click();
        g.close();
      }),
    ]);
  }

  Widget _stats(BuildContext context, Pal p) {
    Widget stat(String label, String v) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: p.bg.withValues(alpha: .22), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Expanded(child: Text(label, style: nunito(16, p.ink))),
              const SizedBox(width: 8),
              Text(v, style: fredoka(20, p.ink)),
            ]),
          ),
        );
    final sizes = g.best.keys.toList()..sort((a, b) => _area(a).compareTo(_area(b)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(p, 'Stats'),
      _gap(12),
      stat('Levels finished', '${g.solved}'),
      stat('Walks finished', '${g.wins}'),
      stat('Tiles sniffed', '${g.tiles}'),
      stat('Daily streak', '${g.streak}'),
      stat('Best streak', '${g.bestStreak}'),
      stat('Hints used', '${g.hintsUsed}'),
      if (sizes.isNotEmpty) ...[
        _gap(6),
        Text('Fastest walks', style: fredoka(19, p.ink)),
        _gap(8),
        for (final k in sizes) stat('${k.replaceAll('x', ' × ')} park', fmt(g.best[k]!)),
      ],
    ]);
  }

  static int _area(String k) {
    final parts = k.split('x');
    return int.parse(parts[0]) * int.parse(parts[1]);
  }

  Widget _pups(BuildContext context, Pal p) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(p, 'Choose your pup'),
      _gap(12),
      Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
        for (var i = 0; i < pups.length; i++)
          SizedBox(
            width: 120,
            child: Press(
              onTap: g.unlocked(i) ? () => g.choosePup(i) : null,
              color: g.pup == i ? sun : p.surf,
              shadow: p.line,
              selected: g.pup == i,
              label: g.unlocked(i) ? pups[i].name : '${pups[i].name}, locked',
              border: Border.all(color: p.line.withValues(alpha: .25), width: 2),
              padding: const EdgeInsets.all(8),
              child: Column(children: [
                Opacity(
                  opacity: g.unlocked(i) ? 1 : .35,
                  child: Corgi(i, size: 70, mood: g.unlocked(i) ? 'happy' : 'sleepy', tongue: g.unlocked(i)),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(pups[i].name, maxLines: 1, style: fredoka(17, g.pup == i ? navy : p.ink)),
                ),
                if (!g.unlocked(i))
                  Text('Finish ${pups[i].unlock} levels',
                      textAlign: TextAlign.center, style: nunito(12.5, p.soft, height: 1.2)),
              ]),
            ),
          ),
      ]),
    ]);
  }

  Widget _win(BuildContext context, Pal p) {
    final s = g.w!;
    final daily = s.kind == 'daily';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Center(child: Bob(child: Corgi(g.pup, size: 110, mood: 'wow'))),
      _gap(6),
      Text('Home sweet home!', textAlign: TextAlign.center, style: fredoka(30, p.ink, weight: 700)),
      _gap(4),
      Text(
          daily
              ? 'Daily walk done in ${fmt(s.secs)}. Streak: ${g.streak} ${g.streak == 1 ? 'day' : 'days'}.'
              : '${pups[g.pup].name} walked all ${s.pz.open} tiles in ${fmt(s.secs)}.',
          textAlign: TextAlign.center,
          style: nunito(16, p.soft)),
      _gap(10),
      Semantics(
        label: '${g.paws} of 3 paws',
        excludeSemantics: true,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var k = 0; k < 3; k++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Opacity(opacity: k < g.paws ? 1 : .2, child: const _Paw(size: 38, color: coral)),
            ),
        ]),
      ),
      if (g.paws < 3)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text('Finish without hints for 3 paws.', textAlign: TextAlign.center, style: nunito(13.5, p.soft)),
        ),
      if (g.lastNewPup != null) ...[
        _gap(12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: sun.withValues(alpha: .35), borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            Corgi(g.lastNewPup!, size: 54),
            const SizedBox(width: 10),
            Expanded(
                child: Text('New pup! ${pups[g.lastNewPup!].name} wants to join your walks. Pick them in the menu.',
                    style: nunito(15, p.ink, height: 1.3))),
          ]),
        ),
      ],
      _gap(18),
      Btn(daily ? 'Back to Level ${g.level}' : s.kind == 'free' ? 'Another park' : 'Next: Level ${g.level}',
          hot: true, fontSize: 20, minHeight: 54, onTap: g.next),
      if (!daily && !g.dailyDone) ...[
        _gap(10),
        Btn('Daily walk', onTap: () {
          g.click();
          g.sheet = Sheet.none;
          g.startDaily();
        }),
      ],
    ]);
  }
}

class _Link extends StatelessWidget {
  final String text, url;
  const _Link(this.text, this.url);
  @override
  Widget build(BuildContext context) => Semantics(
        link: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => launchUrl(Uri.parse(url)),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(text,
                  style: nunito(14, Pal.of(context).ink, weight: 800).copyWith(decoration: TextDecoration.underline)),
            ),
          ),
        ),
      );
}

class _Paw extends StatelessWidget {
  final double size;
  final Color color;
  const _Paw({required this.size, required this.color});
  @override
  Widget build(BuildContext context) {
    final c = '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    return Svg(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 40 40" fill="$c"><ellipse cx="20" cy="26" rx="10" ry="8.5"/>'
        '<ellipse cx="8" cy="15" rx="4" ry="5"/><ellipse cx="15.5" cy="8" rx="4" ry="5"/><ellipse cx="24.5" cy="8" rx="4" ry="5"/><ellipse cx="32" cy="15" rx="4" ry="5"/></svg>',
        size: size);
  }
}

class _MiniPaws extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
        child: Wrap(spacing: 2, runSpacing: 2, children: [
          for (var k = 0; k < 4; k++) _Paw(size: 22, color: trail(k, 4)),
        ]),
      );
}
