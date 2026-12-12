// Game state: the current walk, progress, settings. Everything is saved on the
// device only (localStorage on the web), nothing is ever sent anywhere.
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'art.dart';
import 'audio/sound.dart';
import 'engine.dart';
import 'platform/platform.dart';

enum Sheet { none, start, drawer, how, stats, pups, win }

class Walk {
  final String kind; // level, daily, free
  final int level;
  final String? day;
  final Puzzle pz;
  List<int> path;
  int hints, secs;
  bool done;
  Walk(this.kind, this.level, this.day, this.pz, this.path, {this.hints = 0, this.secs = 0, this.done = false});

  int get head => path.last;
  int get left => pz.open - path.length;

  Map<String, dynamic> toJson() =>
      {'k': kind, 'l': level, 'd': day, 'pz': pz.toJson(), 'p': path, 'h': hints, 't': secs, 'x': done};
  static Walk fromJson(Map<String, dynamic> j) => Walk(j['k'] as String, j['l'] as int, j['d'] as String?,
      Puzzle.fromJson((j['pz'] as Map).cast<String, dynamic>()), [for (final p in j['p'] as List) p as int],
      hints: j['h'] as int, secs: j['t'] as int, done: j['x'] as bool);
}

String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String fmt(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

class Game extends ChangeNotifier {
  final sound = Sound();
  Walk? w;
  Sheet sheet = Sheet.start;

  // progress
  int level = 1, wins = 0, hintsUsed = 0, streak = 0, bestStreak = 0, pup = 0, tiles = 0;
  Map<String, int> daily = {}, best = {};
  bool music = true, sfx = true, haptics = true, seenHow = false;

  // feedback for the UI
  String msg = '';
  int bump = 0; // bumps when a step is refused (board wiggle)
  int cheer = 0; // bumps on win
  int? lastNewPup;
  Timer? _clock;
  bool _visible = true;

  int get solved => level - 1;
  bool get soundOn => music || sfx;
  bool unlocked(int i) => solved >= pups[i].unlock;

  Future<void> load() async {
    try {
      final raw = await loadSave();
      if (raw != null) {
        final j = (jsonDecode(raw) as Map).cast<String, dynamic>();
        Map<String, int> m(Object? o) => o is Map ? o.map((k, v) => MapEntry(k as String, (v as num).toInt())) : {};
        level = j['level'] as int? ?? 1;
        wins = j['wins'] as int? ?? 0;
        hintsUsed = j['hints'] as int? ?? 0;
        streak = j['streak'] as int? ?? 0;
        bestStreak = j['bestStreak'] as int? ?? 0;
        tiles = j['tiles'] as int? ?? 0;
        pup = j['pup'] as int? ?? 0;
        daily = m(j['daily']);
        best = m(j['best']);
        music = j['music'] as bool? ?? true;
        sfx = j['sfx'] as bool? ?? true;
        haptics = j['haptics'] as bool? ?? true;
        seenHow = j['seenHow'] as bool? ?? false;
        if (j['walk'] is Map) w = Walk.fromJson((j['walk'] as Map).cast<String, dynamic>());
      }
    } catch (_) {}
    if (pup >= pups.length || !unlocked(pup)) pup = 0;
    sound.music = music;
    sound.sfx = sfx;
    if (w == null || w!.done) startLevel(quiet: true);
    _setMsg();
  }

  void save() {
    writeSave(jsonEncode({
      'level': level, 'wins': wins, 'hints': hintsUsed, 'streak': streak, 'bestStreak': bestStreak,
      'tiles': tiles, 'pup': pup, 'daily': daily, 'best': best, 'music': music, 'sfx': sfx,
      'haptics': haptics, 'seenHow': seenHow, if (w != null) 'walk': w!.toJson(),
    }));
  }

  // ---- starting walks ----

  void _begin(Walk nw) {
    w = nw;
    _setMsg();
    save();
    notifyListeners();
  }

  void startLevel({bool quiet = false, int? at}) {
    final l = at ?? level;
    final (cw, ch) = levelSize(l);
    final pz = generate(cw, ch, levelSeed(l));
    w = Walk('level', l, null, pz, [pz.start]);
    _setMsg();
    if (!quiet) {
      save();
      notifyListeners();
    }
  }

  void startDaily() {
    final today = dayKey(DateTime.now());
    final pz = generate(6, 7, dailySeed(DateTime.now()));
    _begin(Walk('daily', level, today, pz, [pz.start]));
  }

  void startFree() {
    final (cw, ch) = levelSize(math.max(level, 16));
    final pz = generate(cw, ch, null);
    _begin(Walk('free', level, null, pz, [pz.start]));
  }

  bool get dailyDone => daily[dayKey(DateTime.now())] != null;

  String get modeLabel {
    final s = w;
    if (s == null) return '';
    return switch (s.kind) { 'daily' => 'Daily walk', 'free' => 'Free walk', _ => 'Level ${s.level}' };
  }

  // ---- moves ----

  void _setMsg([String? m]) {
    final s = w;
    if (m != null) {
      msg = m;
    } else if (s == null) {
      msg = '';
    } else if (s.done) {
      msg = 'Home sweet home!';
    } else if (s.path.length == 1) {
      msg = 'Drag from ${pups[pup].name} to walk every tile, then end at the bed.';
    } else {
      msg = s.left == 1 ? 'One more step to bed!' : '${s.left} tiles left to sniff.';
    }
  }

  void _buzz(String k) {
    if (haptics) buzz(k);
  }

  /// Try to walk onto tile i. Returns true if the corgi moved.
  bool step(int i) {
    final s = w;
    if (s == null || s.done || sheet != Sheet.none) return false;
    final p = s.path;
    if (p.length >= 2 && i == p[p.length - 2]) {
      p.removeLast();
      sound.play('clear');
      _buzz('step');
      _after();
      return true;
    }
    if (p.contains(i) || !s.pz.canStep(s.head, i)) return false;
    if (i == s.pz.end && s.left > 1) {
      bump++;
      sound.play('wrong');
      _buzz('wrong');
      _setMsg('Not sleepy yet! Visit every tile, then come to bed.');
      notifyListeners();
      return false;
    }
    p.add(i);
    final k = p.length % 18;
    sound.play('place', k < 10 ? k : 18 - k);
    sound.play('paw');
    _buzz('step');
    _after();
    return true;
  }

  /// Tap on a tile already walked: rewind the walk to it.
  void rewindTo(int i) {
    final s = w;
    if (s == null || s.done || sheet != Sheet.none) return;
    final k = s.path.indexOf(i);
    if (k < 0 || k == s.path.length - 1) return;
    s.path = s.path.sublist(0, k + 1);
    sound.play('clear');
    _buzz('tap');
    _after();
  }

  void undo() {
    final s = w;
    if (s == null || s.done || s.path.length < 2) return;
    s.path.removeLast();
    sound.play('clear');
    _buzz('tap');
    _after();
  }

  void restart() {
    final s = w;
    if (s == null || s.done) return;
    s.path = [s.pz.start];
    sound.play('clear');
    _buzz('tap');
    _after();
  }

  void hint() {
    final s = w;
    if (s == null || s.done || sheet != Sheet.none) return;
    final sol = s.pz.solution;
    var k = 0;
    while (k < s.path.length && s.path[k] == sol[k]) {
      k++;
    }
    s.hints++;
    hintsUsed++;
    sound.play('hint');
    _buzz('tap');
    if (k < s.path.length) {
      s.path = s.path.sublist(0, k);
      _after(m: 'Sniff sniff... the trail went cold here. Try a new way from this tile.');
    } else {
      s.path.add(sol[k]);
      _after(m: 'This way! ${pups[pup].name} found the scent.');
    }
  }

  void _after({String? m}) {
    final s = w!;
    if (s.path.length == s.pz.open && s.head == s.pz.end && s.pz.solves(s.path)) {
      _win();
      return;
    }
    _setMsg(m);
    save();
    notifyListeners();
  }

  void _win() {
    final s = w!;
    s.done = true;
    wins++;
    tiles += s.pz.open;
    lastNewPup = null;
    if (s.kind == 'level' && s.level == level) {
      level++;
      for (var i = 0; i < pups.length; i++) {
        if (pups[i].unlock == solved) lastNewPup = i;
      }
    }
    if (s.kind == 'daily' && s.day != null && daily[s.day] == null) {
      final y = dayKey(DateTime.now().subtract(const Duration(days: 1)));
      streak = daily[y] != null ? streak + 1 : 1;
      bestStreak = math.max(bestStreak, streak);
      daily[s.day!] = s.secs;
    }
    final key = '${s.pz.w}x${s.pz.h}';
    best[key] = math.min(best[key] ?? s.secs, s.secs);
    cheer++;
    sound.play('win');
    _buzz('win');
    _setMsg();
    save();
    notifyListeners();
    Future.delayed(const Duration(milliseconds: 900), () {
      if (w == s && s.done) open(Sheet.win);
    });
  }

  /// Paw score for the finished walk: 3 with no hints.
  int get paws => w == null ? 0 : (w!.hints == 0 ? 3 : w!.hints <= 2 ? 2 : 1);

  void next() {
    click();
    sheet = Sheet.none;
    if (w?.kind == 'free') {
      startFree();
    } else {
      startLevel();
    }
    _setMsg();
    notifyListeners();
  }

  // ---- sheets, settings, sound ----

  void open(Sheet s) {
    sheet = s;
    notifyListeners();
  }

  void close() {
    if (sheet == Sheet.how && !seenHow) {
      seenHow = true;
      save();
    }
    sheet = Sheet.none;
    notifyListeners();
  }

  void playPressed() {
    sound.start();
    sound.setMusic(music);
    click();
    sheet = seenHow ? Sheet.none : Sheet.how;
    _startClock();
    notifyListeners();
  }

  void click() => sound.play('click');

  /// Back to the title screen. The current walk, its time and all progress are kept.
  void toMenu() {
    if (sheet != Sheet.none) return;
    click();
    sheet = Sheet.start;
    save();
    notifyListeners();
  }

  void toggleSound() {
    final on = !soundOn;
    music = on;
    sfx = on;
    sound.sfx = on;
    sound.start();
    sound.setMusic(on);
    save();
    notifyListeners();
  }

  void setMusic(bool v) {
    music = v;
    sound.start();
    sound.setMusic(v);
    save();
    notifyListeners();
  }

  void setSfx(bool v) {
    sfx = v;
    sound.sfx = v;
    save();
    notifyListeners();
  }

  void setHaptics(bool v) {
    haptics = v;
    if (v) buzz('place');
    save();
    notifyListeners();
  }

  void choosePup(int i) {
    if (!unlocked(i)) return;
    pup = i;
    click();
    _setMsg();
    save();
    notifyListeners();
  }

  void _startClock() {
    _clock ??= Timer.periodic(const Duration(seconds: 1), (_) {
      final s = w;
      if (s == null || s.done || !_visible || sheet != Sheet.none) return;
      s.secs++;
      if (s.secs % 5 == 0) save();
      notifyListeners();
    });
  }

  void lifecycle(bool visible) {
    _visible = visible;
    sound.suspend(!visible);
    if (!visible) save();
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }
}
