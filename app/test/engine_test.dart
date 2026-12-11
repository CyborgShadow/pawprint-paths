import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pawprint_paths/engine.dart';

void check(Puzzle p, String what) {
  expect(p.solves(p.solution), isTrue, reason: '$what: own route works');
  expect(countSolutions(p), 1, reason: '$what: exactly one route');
  expect(p.hole[p.start] || p.hole[p.end], isFalse, reason: what);
  expect(p.open, greaterThan(p.size * .75), reason: '$what: mostly grass');
}

/// Plain search with no shortcuts, to double-check the fast solver on small boards.
int naiveCount(Puzzle p) {
  final used = List.filled(p.size, false);
  var count = 0;
  void rec(int cur, int len) {
    if (count > 1) return;
    if (len == p.open) {
      if (cur == p.end) count++;
      return;
    }
    for (final j in p.nbrs(cur)) {
      if (used[j]) continue;
      used[j] = true;
      rec(j, len + 1);
      used[j] = false;
    }
  }

  used[p.start] = true;
  rec(p.start, 1);
  return count;
}

void main() {
  test('fast solver agrees with a plain search (levels 1-25)', () {
    for (var l = 1; l <= 25; l++) {
      final (w, h) = levelSize(l);
      expect(naiveCount(generate(w, h, levelSeed(l))), 1, reason: 'level $l');
    }
    for (var k = 0; k < 30; k++) {
      expect(naiveCount(generate(5, 5, null)), 1, reason: 'random 5x5 #$k');
    }
  });


  test('levels 1-150 have exactly one route and are the same every time', () {
    final sw = Stopwatch()..start();
    var slow = 0;
    for (var l = 1; l <= 150; l++) {
      final (w, h) = levelSize(l);
      final t0 = sw.elapsedMilliseconds;
      final p = generate(w, h, levelSeed(l));
      slow = slow < sw.elapsedMilliseconds - t0 ? sw.elapsedMilliseconds - t0 : slow;
      check(p, 'level $l');
      expect(jsonEncode(generate(w, h, levelSeed(l)).toJson()), jsonEncode(p.toJson()), reason: 'level $l repeatable');
    }
    // ignore: avoid_print
    print('150 levels in ${sw.elapsedMilliseconds} ms, slowest $slow ms');
  });

  test('a year of daily walks', () {
    for (var d = 0; d < 365; d += 3) {
      final day = DateTime(2027, 1, 1).add(Duration(days: d));
      check(generate(6, 7, dailySeed(day)), 'daily $day');
    }
  });

  test('random parks', () {
    for (var k = 0; k < 40; k++) {
      check(generate(7, 8, null), 'free $k');
    }
  });

  test('save round trip', () {
    final p = generate(6, 6, 42);
    expect(jsonEncode(Puzzle.fromJson(jsonDecode(jsonEncode(p.toJson()))).toJson()), jsonEncode(p.toJson()));
  });
}
