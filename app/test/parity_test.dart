// Same seed must give the same park on phones, desktops and in browsers.
// CI runs this on the VM and with --platform chrome; both must print the same hash.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pawprint_paths/engine.dart';

String all() {
  final b = StringBuffer();
  for (var l = 1; l <= 60; l++) {
    final (w, h) = levelSize(l);
    b.write(jsonEncode(generate(w, h, levelSeed(l)).toJson()));
  }
  for (var d = 1; d <= 20; d++) {
    b.write(jsonEncode(generate(6, 7, dailySeed(DateTime(2027, 1, d))).toJson()));
  }
  return b.toString();
}

const expected = 654491581;

void main() {
  test('parks are identical on every platform', () {
    final s = all();
    var h = 0;
    for (final c in s.codeUnits) {
      h = (h * 31 + c) & 0x3fffffff; // stays exact on the web, where ints are doubles
    }
    // ignore: avoid_print
    print('parity hash $h');
    expect(h, expected);
  });
}
