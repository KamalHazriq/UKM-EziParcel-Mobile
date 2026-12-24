import 'dart:io';

import 'package:eziparcel_mobile/app.dart';
import 'package:eziparcel_mobile/core/app_state.dart';
import 'package:eziparcel_mobile/core/demo_repository.dart';
import 'package:eziparcel_mobile/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The design rules, checked on every screen of the new design.
void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    final loader = FontLoader(AppType.family);
    for (final weight in [400, 600, 800]) {
      loader.addFont(rootBundle.load('assets/fonts/AtkinsonNext-$weight.ttf'));
    }
    await loader.load();
  });

  final sizes = {
    for (final style in const [
      AppType.hero,
      AppType.display,
      AppType.heading,
      AppType.title,
      AppType.lead,
      AppType.body,
      AppType.small,
    ])
      style.fontSize!
  };

  double contrast(Color a, Color b) {
    final light = [a.computeLuminance(), b.computeLuminance()]..sort();
    return (light[1] + .05) / (light[0] + .05);
  }

  /// Every text on screen, against the colour it is actually drawn on.
  Future<void> checkText(WidgetTester tester, String screen) async {
    final view = tester.binding.renderViews.single;
    final size = tester.view.physicalSize;
    final pixels = (await tester.runAsync(() async {
      // ignore: invalid_use_of_protected_member
      final image = await (view.debugLayer! as OffsetLayer).toImage(Offset.zero & size);
      return image.toByteData();
    }))!;

    Color behind(Rect area) {
      final count = <int, int>{};
      final r = area.intersect(Offset.zero & size);
      for (var y = r.top.ceil(); y < r.bottom.floor(); y++) {
        for (var x = r.left.ceil(); x < r.right.floor(); x++) {
          final rgba = pixels.getUint32((y * size.width.toInt() + x) * 4);
          count.update(rgba, (n) => n + 1, ifAbsent: () => 1);
        }
      }
      final most = count.entries.reduce((a, b) => a.value > b.value ? a : b).key;
      return Color(0xFF000000 | most >> 8);
    }

    // A dialog dims the page under it.
    final dialog = find.byType(AlertDialog);
    final texts = tester.any(dialog)
        ? find.descendant(of: dialog, matching: find.byType(RichText))
        : find.byType(RichText);
    var checked = 0;
    for (final text in tester.renderObjectList<RenderParagraph>(texts)) {
      final area = MatrixUtils.transformRect(
          text.getTransformTo(null), Offset.zero & text.size);
      final background = behind(area);
      text.text.visitChildren((span) {
        if (span is! TextSpan || (span.text ?? '').trim().isEmpty) return true;
        final style = span.style!;
        if ((style.fontFamily ?? '').contains('MaterialIcons')) return true;
        final what = '"${span.text}" on $screen';
        final large = style.fontSize! >= 24;
        expect(sizes, contains(style.fontSize), reason: 'Size of $what');
        expect(const [FontWeight.w400, FontWeight.w600, FontWeight.w800],
            contains(style.fontWeight),
            reason: 'Weight of $what');
        expect(style.fontSize! * style.height! % 4, closeTo(0, .001),
            reason: 'Line height of $what');
        expect(contrast(style.color!, background),
            greaterThanOrEqualTo(large ? 3 : 4.5),
            reason: 'Contrast of $what');
        checked++;
        return true;
      });
    }
    expect(checked, greaterThan(1), reason: screen);

    // The ring a keyboard user sees, on whatever the button sits on.
    for (final button in find.byType(IconButton).evaluate()) {
      final ring = ((button.widget as IconButton).style?.side ??
              Theme.of(button).iconButtonTheme.style!.side!)
          .resolve({WidgetState.focused})!;
      expect(
          contrast(ring.color,
              behind(tester.getRect(find.byElementPredicate((e) => e == button)))),
          greaterThanOrEqualTo(3),
          reason: 'Focus ring of an icon button on $screen');
    }
  }

  test('controls stand out from the page', () {
    for (final p in [Palette.light, Palette.dark]) {
      expect(contrast(p.edge, p.ground), greaterThanOrEqualTo(3));
      expect(contrast(p.edge, p.fill), greaterThanOrEqualTo(3));
      expect(contrast(p.ink, p.ground), greaterThanOrEqualTo(4.5));
    }
  });

  test('sizes are only set in the theme', () {
    final loose = [
      for (final file in Directory('lib/ui').listSync(recursive: true))
        if (file is File && !file.path.endsWith('theme.dart'))
          for (final line in file.readAsLinesSync())
            // The label on the drawn parcel scales with the drawing.
            if (line.contains('fontSize:') && !line.contains('label.height'))
              '${file.path}: ${line.trim()}'
    ];
    expect(loose, isEmpty);
  });

  for (final theme in ['light', 'dark']) {
    testWidgets('every screen follows the rules, $theme', (tester) async {
      tester.view
        ..physicalSize = const Size(360, 1600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final semantics = tester.ensureSemantics();
      SharedPreferences.setMockInitialValues({'theme': theme});
      final state = AppState(
        prefs: await SharedPreferences.getInstance(),
        openLive: () => throw StateError('no backend in tests'),
        openDemo: DemoRepository.new,
      );
      addTearDown(state.dispose);
      await tester.pumpWidget(EziParcelApp(state: state));
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(find.byType(Scaffold))).brightness.name,
          theme);

      Future<void> check(String screen) async {
        await checkText(tester, screen);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline),
            reason: screen);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline),
            reason: screen);
      }

      Future<void> open(String text) async {
        await tester.tap(find.text(text).last);
        await tester.pumpAndSettle();
      }

      await check('home');
      expect(tester.getSemantics(find.byType(EditableText)).label,
          contains('Nombor pengesanan'));
      for (final tab in ['Kaunter', 'Pengumuman', 'Tetapan']) {
        await open(tab);
        await check(tab);
      }
      await open('Bungkusan');
      await tester.enterText(find.byType(TextField), 'TIADA0000');
      await open('Semak');
      await check('number not found');
      await open('B0142');
      await check('ready to collect');
      await open('Pilih masa ambil');
      await open('1:00');
      await open('Wakil saya');
      await open('Tempah 1:00 tengah hari');
      await check('booking, name missing');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await open('B0139');
      await check('booked');
      await open('Batal janji temu');
      await check('confirm cancelling');
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await open('Tunjuk di kaunter');
      await check('shown at the counter');

      semantics.dispose();
      await tester.pumpWidget(const SizedBox());
    });
  }
}
