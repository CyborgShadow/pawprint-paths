import 'dart:js_interop';

import 'package:web/web.dart' as web;

// Same localStorage key as every web version, so progress carries over between releases.
const _key = 'pawprint.v1';

Future<String?> loadSave() async {
  try {
    return web.window.localStorage.getItem(_key);
  } catch (_) {
    return null;
  }
}

void writeSave(String json) {
  try {
    web.window.localStorage.setItem(_key, json);
  } catch (_) {}
}

const bool isWeb = true;

void buzz(String kind) {
  final ms = switch (kind) { 'wrong' => [60, 60, 60], 'win' => [30, 60, 30, 60, 80], 'place' => [12], 'step' => [8], _ => <int>[] };
  if (ms.isEmpty) return;
  try {
    web.window.navigator.vibrate(ms.map((e) => e.toJS).toList().toJS);
  } catch (_) {}
}
