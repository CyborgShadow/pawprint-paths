// Walks every screen on phones (including very large system text), tablets and
// desktops, and fails on any overflow or layout error. Run with --update-goldens
// to also write screenshots to test/goldens/ for a visual check.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pawprint_paths/game.dart';
import 'package:pawprint_paths/main.dart';
import 'package:pawprint_paths/ui/sheets.dart';

const devices = <String, (Size, double, EdgeInsets)>{
  'small320': (Size(320, 568), 1.0, EdgeInsets.only(top: 20)),
  'phone360': (Size(360, 760), 1.0, EdgeInsets.only(top: 24, bottom: 16)),
  'phone360-bigtext': (Size(360, 760), 1.3, EdgeInsets.only(top: 24, bottom: 16)),
  'phone412-hugetext': (Size(412, 915), 1.6, EdgeInsets.only(top: 28, bottom: 16)),
  'phone412-maxtext': (Size(412, 915), 2.0, EdgeInsets.only(top: 28, bottom: 16)),
  'iphone390': (Size(390, 844), 1.0, EdgeInsets.only(top: 47, bottom: 34)),
  'phone-landscape': (Size(844, 390), 1.0, EdgeInsets.only(left: 47, right: 47, bottom: 21)),
  'tablet768': (Size(768, 1024), 1.0, EdgeInsets.only(top: 24)),
  'tablet1024': (Size(1024, 768), 1.0, EdgeInsets.only(top: 24)),
  'laptop1366': (Size(1366, 768), 1.0, EdgeInsets.zero),
  'desktop1920': (Size(1920, 1080), 1.0, EdgeInsets.zero),
};

Future<void> loadFonts() async {
  for (final f in ['Fredoka', 'Nunito']) {
    final l = FontLoader(f)..addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
    await l.load();
  }
}

void main() {
  final shots = Platform.environment['SHOTS'] == '1';
  setUpAll(loadFonts);
  // The web build shows "All games" on the title screen; show it here too so its layout is checked.
  showAllGames = true;

  for (final e in devices.entries) {
    for (final dark in [false, true]) {
      testWidgets('${e.key}${dark ? ' dark' : ''}', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final (size, scale, pad) = e.value;
        tester.view.physicalSize = size * 2;
        tester.view.devicePixelRatio = 2;
        tester.view.padding = FakeViewPadding(top: pad.top * 2, bottom: pad.bottom * 2, left: pad.left * 2, right: pad.right * 2);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
        addTearDown(() {
          tester.view.reset();
          tester.platformDispatcher.clearAllTestValues();
        });

        late Game g;
        await tester.runAsync(() async {
          g = Game();
          await g.load();
          g.startLevel(at: 30);
          g.sheet = Sheet.start;
        });
        await tester.pumpWidget(PawprintApp(g));
        await tester.pump(const Duration(milliseconds: 400));

        Future<void> shot(String name) async {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull, reason: '${e.key} $name');
          if (shots && !dark || shots && e.key == 'phone412-hugetext') {
            await expectLater(find.byType(PawprintApp), matchesGoldenFile('goldens/${e.key}${dark ? '-dark' : ''}-$name.png'));
          }
        }

        await shot('1-start');
        final allGames = find.bySemanticsLabel('Back to all games on cyborgshadow.com');
        expect(allGames, findsOneWidget);
        expect(tester.getSize(allGames).height, greaterThanOrEqualTo(44));
        expect(tester.getSize(allGames).width, greaterThanOrEqualTo(44));
        g.sheet = Sheet.none;
        g.notifyListeners();
        await shot('2-game');
        expect(allGames, findsNothing);
        for (var k = 0; k < 9; k++) {
          g.hint();
        }
        await shot('3-moves');

        // "Menu" goes back to the title screen and keeps the walk.
        final menu = find.bySemanticsLabel('Back to menu');
        expect(menu, findsOneWidget);
        expect(tester.getSize(menu).height, greaterThanOrEqualTo(44));
        final walked = List.of(g.w!.path), secs = g.w!.secs;
        await tester.tap(menu);
        await tester.pump();
        expect(g.sheet, Sheet.start);
        expect(g.w!.path, walked);
        expect(g.w!.secs, secs);
        await shot('3-menu');
        expect(allGames, findsOneWidget);
        g.sheet = Sheet.none;
        g.notifyListeners();
        await tester.pump();
        g.lastNewPup = 1;
        for (final s in [Sheet.drawer, Sheet.how, Sheet.stats, Sheet.pups]) {
          g.open(s);
          await shot('4-${s.name}');
        }
        g.close();
        for (var k = 0; k < 80 && !g.w!.done; k++) {
          g.hint();
        }
        await tester.pump(const Duration(milliseconds: 1500));
        expect(g.sheet, Sheet.win);
        await shot('5-win');
        g.dispose();
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 6));
      });
    }
  }
}
