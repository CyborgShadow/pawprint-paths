# Pawprint Paths

A cozy, ad-free corgi puzzle. Walk your pup through the park, visiting every grass tile exactly once, and finish on the cozy bed.

**Play:** https://cyborgshadow.github.io/pawprint-paths/

## Features
- Freshly generated parks, each with exactly one route
- Levels from 4×4 up to 7×8, a daily walk with a streak, and free walks after Level 10
- Drag to walk, drag back or tap a walked tile to rewind, undo, restart and hints
- Six corgi pups to unlock: Biscuit, Pepper, Waffles, Bluebell, Clover and Noodle
- Calm generated music and sound effects (no audio files), haptics on phones
- Keyboard play on desktop: arrow keys to walk, Z to undo, H for a hint
- No ads, no tracking, no accounts. Progress is stored only on your device.

## How parks are made
1. Scatter a few flower beds, keeping the lawn in one piece and the checkerboard colors balanced (a walk on a grid alternates colors, so it can only cover a board whose colors differ by at most one).
2. Find any walk through every tile, then shuffle it with thousands of random "backbite" moves so it doesn't look like a spiral. Its two ends become the corgi and the bed.
3. Search for other routes between them. While one exists, put a little fence across a step it takes that ours doesn't. Then remove any fence that turned out not to be needed.

The same seed gives the same park on every platform (`test/parity_test.dart` runs on the Dart VM and in Chrome).

## Code
`app/` is the Flutter app for web, Android, iOS, Windows, Linux and macOS (one codebase, the same setup as Shidoku).
- `lib/engine.dart`: park generator and solver
- `lib/game.dart`: rules, progress and saving
- `lib/ui/`: screens; `lib/art.dart`: the corgi art (SVG drawn in code)
- `lib/audio/`: synthesized music and sounds

```sh
cd app
flutter run -d chrome     # or windows, macos, linux, an attached phone
flutter test              # SHOTS=1 flutter test --update-goldens test/layout_test.dart for screenshots
```
