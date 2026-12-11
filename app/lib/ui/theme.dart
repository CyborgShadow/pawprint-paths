import 'package:flutter/widgets.dart';

/// Colors in light and dark versions: a bright sky over a green park.
class Pal {
  final Color bg, bg2, ink, soft, surf, line, grassA, grassB, walked, soil;
  const Pal(this.bg, this.bg2, this.ink, this.soft, this.surf, this.line, this.grassA, this.grassB, this.walked, this.soil);
  static const light = Pal(
      Color(0xFF6FD6FF), Color(0xFFB8F0FF), Color(0xFF1B2550), Color(0xFF41507F), Color(0xFFFFFDF7),
      Color(0xFF1B2550), Color(0xFF8EE07A), Color(0xFF7AD46A), Color(0xFFFFF4C9), Color(0xFF3E9C55));
  static const dark = Pal(
      Color(0xFF0E1838), Color(0xFF1C2A5C), Color(0xFFF3F6FF), Color(0xFFBFC8EE), Color(0xFF1F2B57),
      Color(0xFF8EE07A), Color(0xFF3F9A55), Color(0xFF368C4C), Color(0xFF5A6B3A), Color(0xFF235F36));
  static Pal of(BuildContext c) => MediaQuery.platformBrightnessOf(c) == Brightness.dark ? dark : light;
}

const coral = Color(0xFFFF5D8F);
const sun = Color(0xFFFFD23F);
const navy = Color(0xFF1B2550);

/// Color of the trail at step k of n: a soft rainbow from pink to violet.
Color trail(int k, int n) {
  final t = n <= 1 ? 0.0 : k / (n - 1);
  return HSVColor.fromAHSV(1, (340 + t * 250) % 360, .72, 1).toColor();
}

TextStyle fredoka(double size, Color color, {double weight = 600, double height = 1.15}) => TextStyle(
      fontFamily: 'Fredoka',
      fontSize: size,
      color: color,
      height: height,
      fontVariations: [FontVariation('wght', weight)],
    );

TextStyle nunito(double size, Color color, {double weight = 700, double height = 1.4}) => TextStyle(
      fontFamily: 'Nunito',
      fontSize: size,
      color: color,
      height: height,
      fontVariations: [FontVariation('wght', weight)],
    );
