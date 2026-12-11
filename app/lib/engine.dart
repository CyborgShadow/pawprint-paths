// Pawprint Paths puzzle engine.
//
// A board is a grid of grass tiles with a few flower beds (holes) the corgi can't
// walk on, and a few little fences between tiles. The corgi starts on one tile and
// must walk to its bed, visiting every grass tile exactly once (a Hamiltonian path).
//
// Generation:
//  1. scatter flower beds, keeping the lawn connected and the checkerboard balanced
//     (on a grid a path alternates colors, so it can only cover a board whose two
//     colors differ by at most one),
//  2. find any path through every tile (depth-first search, fewest-exits-first,
//     with a connectivity check), then shuffle it with thousands of random
//     "backbite" moves so it doesn't look like a spiral,
//  3. its two ends become the corgi and its bed,
//  4. count solutions; while another path exists, put a fence across one of the
//     steps that other path takes and ours doesn't. The result has exactly one
//     answer, so hints always know the way.
import 'dart:math' as math;
import 'dart:typed_data';

const _m32 = 0xFFFFFFFF;
/// 32-bit integer multiply that gives the same answer on native and on the web.
int _imul(int a, int b) {
  a &= _m32;
  b &= _m32;
  final ah = (a >> 16) & 0xffff, al = a & 0xffff;
  final bh = (b >> 16) & 0xffff, bl = b & 0xffff;
  return ((al * bl) + ((((ah * bl) + (al * bh)) & 0xffff) << 16)) & _m32;
}

/// mulberry32, a small seeded random generator (same as Shidoku).
double Function() mulberry(int seed) {
  var a = seed & _m32;
  return () {
    a = (a + 0x6D2B79F5) & _m32;
    var t = _imul(a ^ (a >> 15), 1 | a);
    t = ((t + _imul(t ^ (t >> 7), 61 | t)) & _m32) ^ t;
    return ((t ^ (t >> 14)) & _m32) / 4294967296;
  };
}

/// Key for the edge between two neighboring tiles.
int edgeKey(int a, int b) => a < b ? (a << 12) | b : (b << 12) | a;

class Puzzle {
  final int w, h, start, end;
  final List<bool> hole;
  final Set<int> fences;
  final List<int> solution;
  const Puzzle(this.w, this.h, this.hole, this.fences, this.start, this.end, this.solution);

  int get size => w * h;
  int get open => hole.where((x) => !x).length;

  /// Neighbors you can walk to from tile i (no flower bed, no fence).
  List<int> nbrs(int i) {
    final x = i % w, y = i ~/ w, out = <int>[];
    void add(int j) {
      if (!hole[j] && !fences.contains(edgeKey(i, j))) out.add(j);
    }

    if (y > 0) add(i - w);
    if (x < w - 1) add(i + 1);
    if (y < h - 1) add(i + w);
    if (x > 0) add(i - 1);
    return out;
  }

  bool canStep(int a, int b) {
    final ax = a % w, ay = a ~/ w, bx = b % w, by = b ~/ w;
    if ((ax - bx).abs() + (ay - by).abs() != 1) return false;
    return !hole[b] && !fences.contains(edgeKey(a, b));
  }

  /// A path is a win when it starts at the corgi, ends on the bed, steps only to
  /// walkable neighbors and covers every tile once.
  bool solves(List<int> p) {
    if (p.isEmpty || p.first != start || p.last != end || p.length != open) return false;
    final seen = <int>{};
    for (var k = 0; k < p.length; k++) {
      if (hole[p[k]] || !seen.add(p[k])) return false;
      if (k > 0 && !canStep(p[k - 1], p[k])) return false;
    }
    return true;
  }

  Map<String, dynamic> toJson() => {
        'w': w, 'h': h, 's': start, 'e': end,
        'hole': [for (var i = 0; i < size; i++) if (hole[i]) i],
        'f': fences.toList(), 'sol': solution,
      };

  static Puzzle fromJson(Map<String, dynamic> j) {
    final w = j['w'] as int, h = j['h'] as int;
    final hole = List.filled(w * h, false);
    for (final i in (j['hole'] as List)) {
      hole[i as int] = true;
    }
    return Puzzle(w, h, hole, {for (final f in j['f'] as List) f as int}, j['s'] as int, j['e'] as int,
        [for (final s in j['sol'] as List) s as int]);
  }
}

class _Gen {
  final int w, h;
  final double Function() rnd;
  late List<bool> hole;
  final Set<int> fences = {};
  _Gen(this.w, this.h, this.rnd);

  int ri(int n) => (rnd() * n).floor();

  List<int> raw(int i) {
    final x = i % w, y = i ~/ w;
    return [if (y > 0) i - w, if (x < w - 1) i + 1, if (y < h - 1) i + w, if (x > 0) i - 1];
  }

  List<int> nb(int i) => [for (final j in raw(i)) if (!hole[j] && !fences.contains(edgeKey(i, j))) j];

  bool connected() {
    final first = hole.indexOf(false);
    if (first < 0) return false;
    final seen = {first}, st = [first];
    while (st.isNotEmpty) {
      for (final j in nb(st.removeLast())) {
        if (seen.add(j)) st.add(j);
      }
    }
    return seen.length == hole.where((x) => !x).length;
  }

  /// Flower beds: few on small boards, more on big ones. Never next to each other
  /// diagonally-in-a-clump, keeps the lawn in one piece and the colors balanced.
  void scatter(int count) {
    hole = List.filled(w * h, false);
    var placed = 0, tries = 0;
    while (placed < count && tries++ < 400) {
      final i = ri(w * h);
      if (hole[i]) continue;
      // keep beds apart so the board reads as a lawn, not a maze
      final x = i % w, y = i ~/ w;
      var near = false;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final nx = x + dx, ny = y + dy;
          if (nx >= 0 && ny >= 0 && nx < w && ny < h && hole[ny * w + nx]) near = true;
        }
      }
      if (near) continue;
      hole[i] = true;
      if (!connected()) {
        hole[i] = false;
        continue;
      }
      placed++;
    }
    // balance the checkerboard
    int diff() {
      var d = 0;
      for (var i = 0; i < w * h; i++) {
        if (!hole[i]) d += ((i % w + i ~/ w).isEven) ? 1 : -1;
      }
      return d;
    }

    var guard = 0;
    while (diff().abs() > 1 && guard++ < 200) {
      final d = diff();
      // remove a tile of the color that's in excess, or restore one of the other
      final i = ri(w * h);
      final even = (i % w + i ~/ w).isEven;
      if (!hole[i] && even == (d > 0)) {
        hole[i] = true;
        if (!connected()) hole[i] = false;
      } else if (hole[i] && even != (d > 0)) {
        hole[i] = false;
      }
    }
  }

  /// Any path through every open tile, or null.
  List<int>? anyPath(int budget) {
    final open = hole.where((x) => !x).length;
    final cells = [for (var i = 0; i < w * h; i++) if (!hole[i]) i];
    // with an odd count the path must start on the majority color
    var even = 0;
    for (final c in cells) {
      if ((c % w + c ~/ w).isEven) even++;
    }
    final odd = cells.length - even;
    final starts = cells.where((c) {
      final e = (c % w + c ~/ w).isEven;
      return even == odd || (even > odd) == e;
    }).toList();
    var nodes = 0;
    for (var attempt = 0; attempt < 8; attempt++) {
      final s = starts[ri(starts.length)];
      final used = List.filled(w * h, false);
      final path = [s];
      used[s] = true;
      bool rec() {
        if (path.length == open) return true;
        if (++nodes > budget) return false;
        final cur = path.last;
        final opts = [for (final j in nb(cur)) if (!used[j]) j];
        int deg(int j) => nb(j).where((k) => !used[k]).length;
        opts.sort((a, b) => (deg(a) * 10 + ri(10)).compareTo(deg(b) * 10 + ri(10)));
        for (final j in opts) {
          used[j] = true;
          path.add(j);
          if (_ok(used, j, open - path.length) && rec()) return true;
          path.removeLast();
          used[j] = false;
        }
        return false;
      }

      if (rec()) return path;
      if (nodes > budget) return null;
    }
    return null;
  }

  /// Pruning: the unvisited tiles must stay in one piece, and at most one of them
  /// (the future end) may be a dead end.
  bool _ok(List<bool> used, int head, int left) {
    if (left == 0) return true;
    var first = -1, deadEnds = 0;
    for (var i = 0; i < w * h; i++) {
      if (hole[i] || used[i]) continue;
      first = i;
      var d = 0;
      for (final j in nb(i)) {
        if (!used[j] || j == head) d++;
      }
      if (d == 0) return false;
      if (d == 1 && ++deadEnds > 1) return false;
    }
    final seen = {first}, st = [first];
    while (st.isNotEmpty) {
      for (final j in nb(st.removeLast())) {
        if (!used[j] && seen.add(j)) st.add(j);
      }
    }
    return seen.length == left;
  }

  /// Random backbite moves: mixes a path thoroughly while keeping it a path
  /// through every tile.
  List<int> backbite(List<int> p, int moves) {
    var path = List<int>.of(p);
    final pos = List.filled(w * h, -1);
    void index() {
      for (var k = 0; k < path.length; k++) {
        pos[path[k]] = k;
      }
    }

    index();
    for (var m = 0; m < moves; m++) {
      if (rnd() < .5) {
        path = path.reversed.toList();
        index();
      }
      final end = path.last;
      final opts = [for (final j in nb(end)) if (j != path[path.length - 2]) j];
      if (opts.isEmpty) continue;
      final j = opts[ri(opts.length)];
      final k = pos[j];
      // link end to j, reverse the part after j
      final tail = path.sublist(k + 1).reversed.toList();
      path = [...path.sublist(0, k + 1), ...tail];
      for (var t = k + 1; t < path.length; t++) {
        pos[path[t]] = t;
      }
    }
    return path;
  }

  /// Up to [cap] solutions from s to e (stops early). Null when the search ran
  /// out of budget. Written without allocations in the inner loop: it runs
  /// thousands of times while a board is made, on phones and in browsers.
  List<List<int>>? solve(int s, int e, int cap, int budget) {
    final n = w * h;
    // adjacency in flat arrays
    final adj = Int32List(n * 4), deg = Int32List(n);
    var open = 0;
    for (var i = 0; i < n; i++) {
      if (hole[i]) continue;
      open++;
      for (final j in nb(i)) {
        adj[i * 4 + deg[i]++] = j;
      }
    }
    final used = Uint8List(n);
    final free = Int32List(n); // unvisited neighbors of each tile
    for (var i = 0; i < n; i++) {
      free[i] = deg[i];
    }
    final path = Int32List(open);
    final stamp = Int32List(n), stack = Int32List(n);
    var mark = 0;
    final found = <List<int>>[];
    var nodes = 0;
    var blown = false;

    void visit(int i) {
      used[i] = 1;
      for (var k = 0; k < deg[i]; k++) {
        free[adj[i * 4 + k]]--;
      }
    }

    void leave(int i) {
      used[i] = 0;
      for (var k = 0; k < deg[i]; k++) {
        free[adj[i * 4 + k]]++;
      }
    }

    // the unvisited tiles (plus the head) must be connected, and only the bed
    // may be a dead end, except a tile next to the head that must come next
    bool ok(int head, int left) {
      if (left == 0) return true;
      mark++;
      var sp = 0, seen = 1;
      stack[sp++] = e;
      stamp[e] = mark;
      var deadEnds = 0;
      while (sp > 0) {
        final i = stack[--sp];
        // a tile's ways in or out: unvisited neighbors, plus the head
        var th = 0;
        for (var k = 0; k < deg[i]; k++) {
          if (adj[i * 4 + k] == head) th = 1;
        }
        final d = free[i] + th;
        if (d == 0) return false;
        if (i != e && d == 1) {
          // a dead end: only fine if it's next to the head and goes next
          if (th == 0) return false;
          deadEnds++;
        }
        for (var k = 0; k < deg[i]; k++) {
          final j = adj[i * 4 + k];
          if (used[j] == 0 && stamp[j] != mark) {
            stamp[j] = mark;
            stack[sp++] = j;
            seen++;
          }
        }
      }
      if (deadEnds > 1) return false;
      return seen == left;
    }

    void rec(int len) {
      if (found.length >= cap || blown) return;
      if (++nodes > budget) {
        blown = true;
        return;
      }
      final cur = path[len - 1];
      if (len == open) {
        if (cur == e) found.add(List<int>.of(path));
        return;
      }
      for (var k = 0; k < deg[cur]; k++) {
        final j = adj[cur * 4 + k];
        if (used[j] == 1 || (j == e && len != open - 1)) continue;
        visit(j);
        path[len] = j;
        if (ok(j, open - len - 1)) rec(len + 1);
        leave(j);
        if (found.length >= cap || blown) return;
      }
    }

    visit(s);
    path[0] = s;
    rec(1);
    return blown ? null : found;
  }
}

/// Board size for a level. Grows slowly; boards are taller than wide to suit phones.
(int, int) levelSize(int level) {
  if (level <= 3) return (4, 4);
  if (level <= 8) return (4, 5);
  if (level <= 15) return (5, 5);
  if (level <= 25) return (5, 6);
  if (level <= 40) return (6, 6);
  if (level <= 60) return (6, 7);
  if (level <= 85) return (7, 7);
  return (7, 8);
}

int levelSeed(int level) => 4000 + level * 7919;
int dailySeed(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

/// Makes a puzzle with exactly one answer. Same seed, same puzzle.
Puzzle generate(int w, int h, int? seed) {
  final rnd = seed == null ? math.Random().nextDouble : mulberry(seed);
  final n = w * h;
  for (var attempt = 0;; attempt++) {
    final g = _Gen(w, h, rnd);
    final beds = n <= 16 ? g.ri(2) : 1 + g.ri(math.max(2, n ~/ 12));
    g.scatter(beds);
    final p0 = g.anyPath(20000);
    if (p0 == null) continue;
    final path = g.backbite(p0, n * 60);
    final s = path.first, e = path.last;
    final onPath = <int>{for (var k = 1; k < path.length; k++) edgeKey(path[k - 1], path[k])};
    var ok = false;
    for (var round = 0; round < n * 2; round++) {
      final sols = g.solve(s, e, 2, 40000);
      if (sols != null && sols.length == 1) {
        ok = true;
        break;
      }
      // fence a step the other answer uses (or, if the search was too big, a
      // random step our path doesn't use) to narrow things down
      List<int> cand;
      if (sols != null && sols.length > 1) {
        final other = sols.firstWhere((q) => !_same(q, path));
        cand = [for (var k = 1; k < other.length; k++) if (!onPath.contains(edgeKey(other[k - 1], other[k]))) edgeKey(other[k - 1], other[k])];
      } else {
        cand = [];
        for (var i = 0; i < n; i++) {
          if (g.hole[i]) continue;
          for (final j in g.nb(i)) {
            if (i < j && !onPath.contains(edgeKey(i, j))) cand.add(edgeKey(i, j));
          }
        }
      }
      if (cand.isEmpty) break;
      g.fences.add(cand[g.ri(cand.length)]);
    }
    if (!ok) continue;
    // drop fences that turned out not to be needed, so boards stay airy
    final fl = g.fences.toList();
    for (var k = fl.length - 1; k > 0; k--) {
      final j = g.ri(k + 1), t = fl[k];
      fl[k] = fl[j];
      fl[j] = t;
    }
    for (final f in fl) {
      g.fences.remove(f);
      final sols = g.solve(s, e, 2, 40000);
      if (sols == null || sols.length != 1) g.fences.add(f);
    }
    return Puzzle(w, h, g.hole, Set.of(g.fences), s, e, path);
  }
}

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var k = 0; k < a.length; k++) {
    if (a[k] != b[k]) return false;
  }
  return true;
}

/// Counts answers to a puzzle, up to [cap] (for tests). Null if the search was too big.
int? countSolutions(Puzzle p, {int cap = 2, int budget = 2000000}) {
  final g = _Gen(p.w, p.h, () => 0)
    ..hole = List.of(p.hole)
    ..fences.addAll(p.fences);
  return g.solve(p.start, p.end, cap, budget)?.length;
}
