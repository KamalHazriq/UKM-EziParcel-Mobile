import 'package:eziparcel_mobile/app.dart';
import 'package:eziparcel_mobile/core/app_state.dart';
import 'package:eziparcel_mobile/core/demo_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    // The default test font is far wider than ours and reports false overflows.
    for (final (family, files) in [
      ('AtkinsonNext', ['AtkinsonNext-400', 'AtkinsonNext-600', 'AtkinsonNext-800']),
      ('Roboto', ['Roboto-400', 'Roboto-700']),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
      }
      await loader.load();
    }
  });

  /// Scrolls the item clear of the bottom bar before tapping it.
  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    if (!tester.any(finder)) {
      await tester.scrollUntilVisible(finder, 100,
          scrollable: find.byType(Scrollable).first);
    }
    await Scrollable.ensureVisible(tester.element(finder), alignment: .3);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<AppState> start(WidgetTester tester,
      {Map<String, Object> saved = const {}, Size? size}) async {
    tester.view
      ..physicalSize = size ?? const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(saved);
    final state = AppState(
      prefs: await SharedPreferences.getInstance(),
      openLive: () => throw StateError('no backend in tests'),
      openDemo: DemoRepository.new,
    );
    addTearDown(state.dispose);
    await tester.pumpWidget(EziParcelApp(state: state));
    await tester.pumpAndSettle();
    return state;
  }

  Future<void> endApp(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox());

  testWidgets('search, book a time, then cancel it', (tester) async {
    await start(tester);
    await tester.enterText(find.byType(TextField), 'dhlmy 7720415936');
    await tester.tap(find.text('Semak'));
    await tester.pumpAndSettle();
    expect(find.text('Sedia diambil'), findsOneWidget);
    expect(find.text('LIM WEI JIE'), findsOneWidget);

    await tester.tap(find.text('Pilih masa ambil'));
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('1:00'));
    await tester.tap(find.text('Tempah 1:00 tengah hari'));
    await tester.pumpAndSettle();
    expect(find.text('Janji temu hari ini'), findsOneWidget);
    expect(find.text('1:00 tengah hari'), findsOneWidget);

    await tester.tap(find.text('Batal janji temu'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Batal janji temu')));
    await tester.pumpAndSettle();
    expect(find.text('Sedia diambil'), findsOneWidget);
    await endApp(tester);
  });

  testWidgets('a proxy needs a name', (tester) async {
    await start(tester);
    await tester.tap(find.text('B0142'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih masa ambil'));
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('1:00'));
    await tester.scrollUntilVisible(find.text('Wakil saya'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wakil saya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tempah 1:00 tengah hari'));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan nama wakil.'), findsOneWidget);
    await endApp(tester);
  });

  testWidgets('who collects can change without moving the time',
      (tester) async {
    final state = await start(tester);
    await tapOn(tester, find.text('B0139'));
    await tapOn(tester, find.text('Tukar masa'));
    await tester.scrollUntilVisible(find.text('Wakil saya'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wakil saya'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Siti');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();

    final view = await state.repository.watchParcel('JNT630018842917').first;
    expect(view!.appointment!.collector, 'SITI');
    expect(view.appointment!.time, '11:30');
    // Still this phone's booking, so it can be cancelled.
    expect(find.text('Batal janji temu'), findsOneWidget);
    await endApp(tester);
  });

  testWidgets('a tablet keyboard does not cover the field in the phone frame',
      (tester) async {
    await start(tester, size: const Size(1024, 768));
    await tapOn(tester, find.text('B0142'));
    await tapOn(tester, find.text('Pilih masa ambil'));
    await tester.scrollUntilVisible(find.text('Wakil saya'), 300,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wakil saya'));
    await tester.pumpAndSettle();
    await tester.showKeyboard(find.byType(TextField));
    tester.view.viewInsets = const FakeViewPadding(bottom: 380);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(TextField)).bottom,
        lessThanOrEqualTo(768 - 380));
    await endApp(tester);
  });

  testWidgets('an unknown number can be watched until it arrives',
      (tester) async {
    final state = await start(tester);
    await tester.enterText(find.byType(TextField), 'ABC123');
    await tester.tap(find.text('Semak'));
    await tester.pumpAndSettle();
    expect(find.text('ABC123 belum direkod'), findsOneWidget);
    await tester.tap(find.text('Pantau nombor ini'));
    await tester.pumpAndSettle();
    expect(state.isSaved('ABC123'), isTrue);

    (state.repository as DemoRepository).staffRecordParcel('ABC123');
    await tester.pumpAndSettle();
    expect(find.text('B0146 sudah sampai'), findsOneWidget);
    await endApp(tester);
  });

  testWidgets('switches to the original design and back', (tester) async {
    final state = await start(tester);
    await tester.tap(find.text('Tetapan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Asal'));
    await tester.pump();
    expect(find.text('Loading...'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Sila Tekan Fungsi di Bawah!'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('design'),
        'classic');

    await tester.tap(find.byTooltip('Tetapan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baharu'));
    await tester.pumpAndSettle();
    expect(state.design, AppDesign.modern);
    expect(find.text('Bungkusan dah sampai?'), findsOneWidget);
    await endApp(tester);
  });

  testWidgets('the original design can still search and book', (tester) async {
    await start(tester, saved: {'design': 'classic'});
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bungkusan').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'SPXMY048217365B');
    await tester.tap(find.byIcon(Icons.search).first);
    await tester.pumpAndSettle();
    expect(find.text('BUNGKUSAN DIJUMPAI!'), findsOneWidget);
    await tapOn(tester, find.text('BUTIRAN'));
    await tapOn(tester, find.text('TAMBAH JANJI TEMU'));
    await tester.enterText(find.byType(TextField), 'AINA');
    await tapOn(tester, find.text('SIMPAN'));
    expect(find.text('Janji Temu Berjaya Dibuat'), findsOneWidget);
    await endApp(tester);
  });

  testWidgets('language and design are remembered', (tester) async {
    await start(tester, saved: {'language': 'en'});
    expect(find.text('Has your parcel arrived?'), findsOneWidget);
    await endApp(tester);
  });

  testWidgets('keeps sample data when the live database cannot open',
      (tester) async {
    final state = await start(tester);
    expect(await state.setSource(DataSource.live), isFalse);
    expect(state.source, DataSource.demo);
    await endApp(tester);
  });

  for (final (name, size, scale) in [
    ('a small phone with large text', const Size(320, 568), 1.6),
    ('a tablet', const Size(1024, 768), 1.0),
    ('a laptop', const Size(1440, 900), 1.0),
  ]) {
    testWidgets('nothing overflows on $name', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();
      await start(tester, size: size, saved: {'language': 'ms'});
      for (final tab in ['Kaunter', 'Pengumuman', 'Tetapan', 'Bungkusan']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
      }
      await tester.scrollUntilVisible(find.text('B0139'), 200,
          scrollable: find.byType(Scrollable).first);
      await tapOn(tester, find.text('B0139'));
      await tapOn(tester, find.text('Tukar masa'));
      expect(find.text('Pilih masa ambil'), findsOneWidget);
      semantics.dispose();
      await endApp(tester);
    });
  }
}
