// Original vector art: corgi pups, the cozy bed, flower beds and icons.
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

class Pup {
  final String name, coat, light, dark, ear, acc;
  final int unlock; // levels solved to unlock
  final bool tri;
  const Pup(this.name, this.coat, this.light, this.dark, this.ear, this.acc, this.unlock, {this.tri = false});
}

const pups = <Pup>[
  Pup('Biscuit', '#f28b3c', '#fff6ea', '#c9661f', '#ffb3a7', 'bandana', 0),
  Pup('Pepper', '#3a3140', '#fff6ea', '#221c27', '#ffb3a7', 'bow', 5, tri: true),
  Pup('Waffles', '#d08a45', '#fff3e0', '#8f5426', '#ffc1a8', 'collar', 15),
  Pup('Bluebell', '#93a6bd', '#fbfdff', '#56657a', '#f7b6c4', 'flower', 30),
  Pup('Clover', '#f2d29a', '#fffdf6', '#d9aa62', '#ffc6b5', 'leaf', 50),
  Pup('Noodle', '#e4743a', '#fff6ea', '#b2501c', '#ffb3a7', 'shades', 75),
];

const _ink = '#24161a';

String _acc(Pup p) {
  switch (p.acc) {
    case 'bandana':
      return '<path d="M30 80 Q50 90 70 80 L50 98Z" fill="#ff4f7b"/><circle cx="44" cy="86" r="1.6" fill="#fff"/><circle cx="54" cy="89" r="1.6" fill="#fff"/><circle cx="50" cy="83" r="1.4" fill="#fff"/>';
    case 'bow':
      return '<g transform="translate(74 30) rotate(18)"><path d="M0 0 L-11 -7 L-11 7Z M0 0 L11 -7 L11 7Z" fill="#ff5fa2" stroke="#d63a80" stroke-width="1.5" stroke-linejoin="round"/><circle r="3.5" fill="#ffd23f"/></g>';
    case 'collar':
      return '<path d="M31 82 Q50 91 69 82" stroke="#3a86ff" stroke-width="5" fill="none" stroke-linecap="round"/><circle cx="50" cy="91" r="5" fill="#ffd23f" stroke="#e0a800" stroke-width="1.5"/>';
    case 'flower':
      return '<g transform="translate(27 30)"><circle cx="0" cy="-6" r="5" fill="#ff8fc7"/><circle cx="6" cy="-1" r="5" fill="#ff8fc7"/><circle cx="3" cy="6" r="5" fill="#ff8fc7"/><circle cx="-4" cy="5" r="5" fill="#ff8fc7"/><circle cx="-6" cy="-2" r="5" fill="#ff8fc7"/><circle r="3.6" fill="#ffd23f"/></g>';
    case 'leaf':
      return '<g transform="translate(50 22)"><path d="M0 0 C-10 -4 -14 -12 -12 -18 C-4 -16 0 -9 0 0Z" fill="#5cc96b"/><path d="M0 0 C10 -4 14 -12 12 -18 C4 -16 0 -9 0 0Z" fill="#3fb35a"/><path d="M0 0 C-3 -6 -2 -13 0 -19 C2 -13 3 -6 0 0Z" fill="#79dd7f"/></g>';
    case 'shades':
      return '<g fill="#1b1530"><rect x="27" y="47" width="19" height="11" rx="5"/><rect x="54" y="47" width="19" height="11" rx="5"/><rect x="44" y="49" width="12" height="3" rx="1.5"/></g><path d="M31 50 L36 50" stroke="#fff" stroke-width="2" stroke-linecap="round" opacity=".7"/><path d="M58 50 L63 50" stroke="#fff" stroke-width="2" stroke-linecap="round" opacity=".7"/>';
  }
  return '';
}

/// A corgi face, front view. mood: happy, sleepy, wow
String corgiSvg(Pup p, {String mood = 'happy', bool tongue = true}) {
  final o = StringBuffer('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">');
  // ears: big, upright, a corgi's best feature
  o.write('<path d="M14 54 L12 8 Q14 4 19 7 L45 32Z" fill="${p.coat}" stroke="${p.dark}" stroke-width="2.5" stroke-linejoin="round"/>');
  o.write('<path d="M86 54 L88 8 Q86 4 81 7 L55 32Z" fill="${p.coat}" stroke="${p.dark}" stroke-width="2.5" stroke-linejoin="round"/>');
  o.write('<path d="M20 44 L18 16 L37 33Z" fill="${p.ear}"/><path d="M80 44 L82 16 L63 33Z" fill="${p.ear}"/>');
  // head
  o.write('<path d="M50 24 C74 24 88 40 88 60 C88 80 70 90 50 90 C30 90 12 80 12 60 C12 40 26 24 50 24Z" fill="${p.coat}" stroke="${p.dark}" stroke-width="2.5"/>');
  if (p.tri) {
    // tan cheeks and eyebrow dots on a tricolor
    o.write('<ellipse cx="26" cy="68" rx="11" ry="10" fill="#d9893f"/><ellipse cx="74" cy="68" rx="11" ry="10" fill="#d9893f"/>');
    o.write('<ellipse cx="37" cy="42" rx="4" ry="3" fill="#d9893f"/><ellipse cx="63" cy="42" rx="4" ry="3" fill="#d9893f"/>');
  }
  // white blaze and muzzle
  o.write('<path d="M50 27 C46 36 44 46 44 54 C34 56 26 64 26 74 C30 84 40 89 50 89 C60 89 70 84 74 74 C74 64 66 56 56 54 C56 46 54 36 50 27Z" fill="${p.light}"/>');
  // eyes
  if (mood == 'sleepy') {
    o.write('<path d="M30 53 Q36 58 42 53" stroke="$_ink" stroke-width="3.2" fill="none" stroke-linecap="round"/><path d="M58 53 Q64 58 70 53" stroke="$_ink" stroke-width="3.2" fill="none" stroke-linecap="round"/>');
  } else if (mood == 'wow') {
    o.write('<path d="M29 54 Q36 45 43 54" stroke="$_ink" stroke-width="3.4" fill="none" stroke-linecap="round"/><path d="M57 54 Q64 45 71 54" stroke="$_ink" stroke-width="3.4" fill="none" stroke-linecap="round"/>');
  } else {
    o.write('<ellipse cx="36" cy="52" rx="5.2" ry="6" fill="$_ink"/><ellipse cx="64" cy="52" rx="5.2" ry="6" fill="$_ink"/>');
    o.write('<circle cx="38" cy="49.5" r="2" fill="#fff"/><circle cx="66" cy="49.5" r="2" fill="#fff"/><circle cx="34.5" cy="55" r="1" fill="#fff"/><circle cx="62.5" cy="55" r="1" fill="#fff"/>');
  }
  // blush
  o.write('<ellipse cx="25" cy="63" rx="6" ry="3.6" fill="#ff7b9c" opacity=".55"/><ellipse cx="75" cy="63" rx="6" ry="3.6" fill="#ff7b9c" opacity=".55"/>');
  // nose and mouth
  o.write('<path d="M43.5 63 Q50 59.5 56.5 63 Q56 68 50 70 Q44 68 43.5 63Z" fill="$_ink"/><ellipse cx="48" cy="62.6" rx="2.2" ry="1.1" fill="#fff" opacity=".6"/>');
  if (tongue) {
    o.write('<path d="M46 74 Q46 83 50 83 Q54 83 54 74Z" fill="#ff6f91" stroke="#e0507a" stroke-width="1"/>');
  }
  o.write('<path d="M50 70 L50 73 M41 72 Q45.5 77 50 73 Q54.5 77 59 72" stroke="$_ink" stroke-width="2.4" fill="none" stroke-linecap="round" stroke-linejoin="round"/>');
  o.write(_acc(p));
  o.write('</svg>');
  return o.toString();
}

/// The corgi's cozy bed: where every walk ends.
const bedSvg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
    '<ellipse cx="50" cy="66" rx="42" ry="24" fill="#7b4bd8"/>'
    '<ellipse cx="50" cy="60" rx="42" ry="24" fill="#a77bff"/>'
    '<ellipse cx="50" cy="60" rx="30" ry="15" fill="#ffe2f0"/>'
    '<ellipse cx="50" cy="63" rx="26" ry="11" fill="#ffc7e1"/>'
    '<g transform="translate(50 60) rotate(-18)"><rect x="-13" y="-3.5" width="26" height="7" rx="3" fill="#fffaf0" stroke="#d8c39c" stroke-width="1.4"/>'
    '<circle cx="-13" cy="-4" r="4.6" fill="#fffaf0" stroke="#d8c39c" stroke-width="1.4"/><circle cx="-13" cy="4" r="4.6" fill="#fffaf0" stroke="#d8c39c" stroke-width="1.4"/>'
    '<circle cx="13" cy="-4" r="4.6" fill="#fffaf0" stroke="#d8c39c" stroke-width="1.4"/><circle cx="13" cy="4" r="4.6" fill="#fffaf0" stroke="#d8c39c" stroke-width="1.4"/>'
    '<rect x="-12" y="-2.4" width="24" height="4.8" fill="#fffaf0"/></g>'
    '<path d="M18 46 Q50 30 82 46" stroke="#c9a8ff" stroke-width="3" fill="none" stroke-linecap="round" opacity=".8"/>'
    '</svg>';

/// A flower bed (a tile the corgi walks around).
String flowersSvg(int v) {
  const petals = ['#ff5d8f', '#ffd23f', '#9b5de5', '#ff8c42', '#4ea8de'];
  final a = petals[v % petals.length], b = petals[(v + 2) % petals.length];
  String bloom(num x, num y, String c, num r) =>
      '<g transform="translate($x $y)">${[for (var k = 0; k < 5; k++) '<circle cx="0" cy="${-r}" r="${r * .8}" fill="$c" transform="rotate(${k * 72})"/>'].join()}<circle r="${r * .7}" fill="#fff3b0"/></g>';
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
      '<ellipse cx="50" cy="58" rx="42" ry="36" fill="#2f9e55"/>'
      '<ellipse cx="50" cy="54" rx="40" ry="34" fill="#46bf6a"/>'
      '<ellipse cx="30" cy="44" rx="16" ry="13" fill="#5fd47f"/><ellipse cx="68" cy="62" rx="16" ry="13" fill="#5fd47f"/>'
      '${bloom(32, 40, a, 8)}${bloom(66, 34, b, 7)}${bloom(52, 66, a, 8.5)}${bloom(26, 70, b, 6)}${bloom(76, 62, a, 6)}'
      '</svg>';
}

class Svg extends StatelessWidget {
  final String svg;
  final double size;
  const Svg(this.svg, {super.key, required this.size});
  @override
  Widget build(BuildContext context) =>
      SvgPicture.string(svg, width: size, height: size, key: ValueKey(svg.hashCode));
}

class Corgi extends StatelessWidget {
  final int pup;
  final double size;
  final String mood;
  final bool tongue;
  const Corgi(this.pup, {super.key, required this.size, this.mood = 'happy', this.tongue = true});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Svg(corgiSvg(pups[pup % pups.length], mood: mood, tongue: tongue), size: size),
      );
}

const _icons = {
  'menu': '<path d="M5 7h14M5 12h14M5 17h14"/>',
  'undo': '<path d="M9 14 4 9l5-5"/><path d="M4 9h10.5a5.5 5.5 0 0 1 0 11H11"/>',
  'restart': '<path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/>',
  'hint': '<path d="M9 18h6M10 22h4"/><path d="M12 2a7 7 0 0 0-4 12.7c.6.5 1 1.3 1 2.3h6c0-1 .4-1.8 1-2.3A7 7 0 0 0 12 2z"/>',
  'close': '<path d="M6 6l12 12M18 6 6 18"/>',
  'soundOn': '<path d="M11 5 6 9H2v6h4l5 4V5z"/><path d="M15.5 8.5a5 5 0 0 1 0 7M19 5a10 10 0 0 1 0 14"/>',
  'soundOff': '<path d="M11 5 6 9H2v6h4l5 4V5z"/><path d="M22 9l-6 6M16 9l6 6"/>',
};

class Ico extends StatelessWidget {
  final String name;
  final double size;
  final Color color;
  const Ico(this.name, {super.key, this.size = 22, required this.color});
  @override
  Widget build(BuildContext context) {
    final c = '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="$c" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round">${_icons[name]}</svg>',
      width: size,
      height: size,
    );
  }
}
