@TestOn('browser')
library;

// Runs the real booking code against the Firebase emulators with the rules in
// firebase/. See "Security rules" in README.md for how to start them.

import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_firestore_web/cloud_firestore_web.dart';
import 'package:eziparcel_mobile/core/firestore_repository.dart';
import 'package:eziparcel_mobile/core/models.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_web/firebase_auth_web.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_web/firebase_core_web.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:http/http.dart' as http;

const _project = 'demo-eziparcel';
const _root =
    'http://127.0.0.1:8085/v1/projects/$_project/databases/(default)/documents';
const _owner = {'Authorization': 'Bearer owner'};

/// A device: its own Firebase app, so its own account.
class _Device {
  _Device(this.db, this.auth) : repo = FirestoreRepository(firestore: db);

  final FirebaseFirestore db;
  final FirebaseAuth auth;
  final FirestoreRepository repo;
}

Future<_Device> _device(String name) async {
  final app = await Firebase.initializeApp(
    name: name,
    options: const FirebaseOptions(
      apiKey: 'demo',
      appId: '1:1:web:1',
      messagingSenderId: '1',
      projectId: _project,
    ),
  );
  final firestore = FirebaseFirestore.instanceFor(app: app)
    ..useFirestoreEmulator('127.0.0.1', 8085);
  final auth = FirebaseAuth.instanceFor(app: app);
  await auth.useAuthEmulator('127.0.0.1', 9099);
  return _Device(firestore, auth);
}

/// Writes as the database owner, which skips the rules.
Future<void> _put(String path, Map<String, Object> fields) async {
  final response = await http.patch(Uri.parse('$_root/$path'),
      headers: _owner,
      body: jsonEncode({
        'fields': {for (final e in fields.entries) e.key: _encode(e.value)}
      }));
  if (response.statusCode != 200) throw StateError(response.body);
}

Object _encode(Object value) => switch (value) {
      DateTime() => {'timestampValue': value.toUtc().toIso8601String()},
      List<Object>() => {
          'arrayValue': {'values': value.map(_encode).toList()}
        },
      Map<String, Object>() => {
          'mapValue': {
            'fields': {for (final e in value.entries) e.key: _encode(e.value)}
          }
        },
      _ => {'stringValue': '$value'},
    };

Future<Map<String, dynamic>?> _read(String path) async {
  final response = await http.get(Uri.parse('$_root/$path'), headers: _owner);
  if (response.statusCode == 404) return null;
  return (jsonDecode(response.body) as Map<String, dynamic>)['fields']
      as Map<String, dynamic>;
}

Future<String> _status(String parcel) async =>
    (await _read('bungkusan/$parcel'))!['status_bungkusan']['stringValue']
        as String;

Future<int> _free(String slot) async =>
    ((await _read('slot_jt/$slot'))!['slots']['arrayValue']['values'] as List)
        .where((v) => v['mapValue']['fields']['status']['stringValue'] == 'kosong')
        .length;

/// Sends the next save twice and answers with the second result, as happens
/// when a weak connection drops the first answer.
void _repeatNextSave() => globalContext.callMethod<JSAny?>(
    'eval'.toJS,
    '''
(() => {
  const type = XMLHttpRequest.prototype;
  const { open, send, setRequestHeader } = type;
  type.open = function (method, url, ...rest) {
    this.sent = { method, url: String(url), headers: [] };
    return open.call(this, method, url, ...rest);
  };
  type.setRequestHeader = function (name, value) {
    this.sent.headers.push([name, value]);
    return setRequestHeader.call(this, name, value);
  };
  type.send = function (body) {
    if (this.sent.url.includes(':commit')) {
      Object.assign(type, { open, send, setRequestHeader });
      const first = new XMLHttpRequest();
      first.open(this.sent.method, this.sent.url, false);
      this.sent.headers.forEach((header) => first.setRequestHeader(...header));
      first.send(body);
      if (first.status !== 200) throw new Error(first.responseText);
    }
    return send.call(this, body);
  };
})()
'''
        .toJS);

void main() {
  late _Device phone;
  late FirestoreRepository mine;
  late FirestoreRepository other;
  late _Device stranger;
  late _Device staff;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // `flutter test` does not register web plugins by itself.
    FirebaseCoreWeb.registerWith(webPluginRegistrar);
    FirebaseAuthWeb.registerWith(webPluginRegistrar);
    FirebaseFirestoreWeb.registerWith(webPluginRegistrar);
    phone = await _device('mine');
    mine = phone.repo;
    other = (await _device('other')).repo;
    stranger = await _device('stranger');
    staff = await _device('staff');
    // A new email each run, because the emulator keeps accounts.
    final run = DateTime.now().millisecondsSinceEpoch;
    for (final (device, name) in [(stranger, 'orang'), (staff, 'staf')]) {
      await device.auth.createUserWithEmailAndPassword(
          email: '$name$run@example.com', password: 'rahsia123');
    }
  });

  setUp(() async {
    await http.delete(Uri.parse(
        'http://127.0.0.1:8085/emulator/v1/projects/$_project/databases/(default)/documents'));
    await _put('staf/${staff.auth.currentUser!.uid}', {
      'emel': staff.auth.currentUser!.email!,
      'nama': 'Staf',
      'staf_id': 'STF01',
    });
    for (final (id, tracking) in [('B0142', 'SPX142'), ('B0145', 'DHL145')]) {
      await _put('bungkusan/$id', {
        'bungkusanID': id,
        'no_pengesanan': tracking,
        'nama_bungkusan': 'NURUL AIN',
        'status_bungkusan': 'Sedia Diambil',
        'lokasi_bungkusan': 'RAK A3',
        'staf': 'STF01 STAF',
        'masa_rekod': DateTime.now(),
      });
    }
    for (final (id, time, places) in [('s13', '13:00', 2), ('s14', '14:00', 1)]) {
      await _put('slot_jt/$id', {
        'tarikh': toStaffDay(DateTime.now()),
        'waktu': time,
        'slots': [
          for (var i = 0; i < places; i++) {'status': 'kosong'}
        ],
      });
    }
  });

  Future<ParcelView> view(FirestoreRepository phone, String tracking,
          [ParcelPhase? phase]) async =>
      (await phone.watchParcel(tracking).firstWhere(
              (v) => v != null && (phase == null || v.phase == phase))
          .timeout(const Duration(seconds: 5)))!;
  Future<PickupSlot> slot(String time) async => (await mine
          .watchSlots()
          .firstWhere((s) => s.length == 2))
      .firstWhere((s) => toClock(s.time) == time);
  Matcher failsWith(BookingProblem problem) => throwsA(
      isA<BookingException>().having((e) => e.problem, 'problem', problem));

  test('book, then cancel', () async {
    final parcel = (await view(mine, 'SPX142')).parcel;
    final booking =
        await mine.book(parcel, await slot('13:00'), collector: 'NURUL AIN');
    expect(await _status('B0142'), 'Sila Ambil');
    expect(await _free('s13'), 1);
    final booked = await view(mine, 'SPX142', ParcelPhase.booked);
    expect(booked.appointment!.time, '13:00');

    await mine.cancel(booked.parcel, booking);
    expect(await _status('B0142'), 'Sedia Diambil');
    expect(await _free('s13'), 2);
    expect(await _read('janjitemu/${booking.docId}'), isNull);
  });

  test('move a booking to another time', () async {
    final parcel = (await view(mine, 'SPX142')).parcel;
    final first =
        await mine.book(parcel, await slot('13:00'), collector: 'NURUL AIN');
    final booked = await view(mine, 'SPX142', ParcelPhase.booked);
    final second = await mine.book(booked.parcel, await slot('14:00'),
        collector: 'NURUL AIN', replacing: first);
    expect(await _free('s13'), 2);
    expect(await _free('s14'), 0);
    expect(await _status('B0142'), 'Sila Ambil');
    expect(await _read('janjitemu/${second.docId}'), isNotNull);
  });

  test('change only the collector', () async {
    final parcel = (await view(mine, 'SPX142')).parcel;
    final first =
        await mine.book(parcel, await slot('14:00'), collector: 'NURUL AIN');
    final booked = await view(mine, 'SPX142', ParcelPhase.booked);
    final second = await mine.book(booked.parcel, await slot('14:00'),
        collector: 'SITI', replacing: first);
    expect(await _free('s14'), 0);
    expect(
        (await _read('janjitemu/${second.docId}'))!['wakil_jt']['stringValue'],
        'SITI');
  });

  test('the last place goes to one student', () async {
    final a = (await view(mine, 'SPX142')).parcel;
    final b = (await view(other, 'DHL145')).parcel;
    final last = await slot('14:00');
    await mine.book(a, last, collector: 'NURUL AIN');
    await expectLater(other.book(b, last, collector: 'LIM'),
        failsWith(BookingProblem.slotTaken));
    expect(await _status('B0145'), 'Sedia Diambil');
  });

  test('a booking from an earlier day can be replaced by anyone', () async {
    await _put('janjitemu/lama', {
      'bungkusanID': 'B0142',
      'nama_bungkusan': 'NURUL AIN',
      'masa_jt': '10:00',
      'wakil_jt': 'NURUL AIN',
      'pelajar': 'someone-else',
      'bungkusan_dok': 'B0142',
      'slot_dok': 'semalam',
      'created_at': DateTime.now().subtract(const Duration(days: 2)),
    });
    await _put('bungkusan/B0142', {
      'bungkusanID': 'B0142',
      'no_pengesanan': 'SPX142',
      'nama_bungkusan': 'NURUL AIN',
      'status_bungkusan': 'Sila Ambil',
      'janji_dok': 'lama',
    });
    final stale = (await mine
        .watchParcel('SPX142')
        .firstWhere((v) => v?.missedBooking ?? false))!;
    await mine.book(stale.parcel, await slot('13:00'), collector: 'NURUL AIN');
    expect(await _read('janjitemu/lama'), isNull);
    expect(await _free('s13'), 1);
  });

  test('a number staff saved with spaces is found', () async {
    await _put('bungkusan/B0150', {
      'bungkusanID': 'B0150',
      'no_pengesanan': 'spx 150',
      'nama_bungkusan': 'NURUL AIN',
      'status_bungkusan': 'Sedia Diambil',
    });
    expect((await view(mine, 'spx 150')).parcel.id, 'B0150');
  });

  test('hours and announcements load without signing in', () async {
    await _put('statusoperasi/SO1', {
      'tarikh': toStaffDay(DateTime.now()),
      'masabuka': '09:00',
      'masatutup': '17:00',
    });
    await _put('pengumuman/P0001',
        {'tajuk': 'Hai', 'isi': 'Isi', 'staf': 'STF01', 'masa': DateTime.now()});
    expect(await mine.watchCounter().firstWhere((h) => h != null), isNotNull);
    final news = await mine.watchAnnouncements().firstWhere((n) => n.isNotEmpty);
    expect(news.single.title, 'Hai');
  });

  test('the same parcel cannot be booked twice at once', () async {
    final a = (await view(mine, 'SPX142')).parcel;
    final b = (await view(other, 'SPX142')).parcel;
    final time = await slot('13:00');
    Future<Object> attempt(Future<Appointment> booking) =>
        booking.then<Object>((v) => v, onError: (Object e) => e);
    final results = await Future.wait([
      attempt(mine.book(a, time, collector: 'A')),
      attempt(other.book(b, time, collector: 'B')),
    ]);
    expect(results.whereType<Appointment>(), hasLength(1));
    expect(results.whereType<BookingException>().single.problem,
        BookingProblem.parcelUnavailable);
    expect(await _free('s13'), 1);
  });

  test('two students can take two places at the same moment', () async {
    final a = (await view(mine, 'SPX142')).parcel;
    final b = (await view(other, 'DHL145')).parcel;
    final time = await slot('13:00');
    await Future.wait([
      mine.book(a, time, collector: 'A'),
      other.book(b, time, collector: 'B'),
    ]);
    expect(await _free('s13'), 0);
    expect(await _status('B0142'), 'Sila Ambil');
    expect(await _status('B0145'), 'Sila Ambil');
  });

  test('a save that arrives twice still counts once', () async {
    final parcel = (await view(mine, 'SPX142')).parcel;
    _repeatNextSave();
    final first = await mine.book(parcel, await slot('13:00'), collector: 'A');
    expect(await _free('s13'), 1);

    final booked = await view(mine, 'SPX142', ParcelPhase.booked);
    expect(booked.appointment!.docId, first.docId);
    _repeatNextSave();
    final second = await mine.book(booked.parcel, await slot('14:00'),
        collector: 'A', replacing: first);
    expect((await _free('s13'), await _free('s14')), (2, 0));

    final moved = await mine
        .watchParcel('SPX142')
        .firstWhere((v) => v?.appointment?.docId == second.docId);
    _repeatNextSave();
    await mine.cancel(moved!.parcel, second);
    expect((await _free('s13'), await _free('s14')), (2, 1));
    expect(await _status('B0142'), 'Sedia Diambil');
  });

  test('cancelling twice frees one place', () async {
    final a = (await view(mine, 'SPX142')).parcel;
    final b = (await view(other, 'DHL145')).parcel;
    final booking = await mine.book(a, await slot('13:00'), collector: 'A');
    await other.book(b, await slot('13:00'), collector: 'B');
    expect(await _free('s13'), 0);
    await mine.cancel(a, booking);
    await mine.cancel(a, booking);
    expect(await _free('s13'), 1);
  });

  test('a booking survives staff replacing the slots', () async {
    final parcel = (await view(mine, 'SPX142')).parcel;
    final booking =
        await mine.book(parcel, await slot('14:00'), collector: 'A');
    await http.delete(Uri.parse('$_root/slot_jt/s14'), headers: _owner);
    await _put('slot_jt/baharu', {
      'tarikh': toStaffDay(DateTime.now()),
      'waktu': '14:00',
      'slots': [
        {'status': 'diambil'},
        {'status': 'kosong'},
      ],
    });
    final booked = await view(mine, 'SPX142', ParcelPhase.booked);
    await mine.cancel(booked.parcel, booking);
    expect(await _free('baharu'), 2);
    expect(await _status('B0142'), 'Sedia Diambil');
  });

  group('a stranger cannot', () {
    late Appointment booking;
    late FirebaseFirestore db;
    final refused = throwsA(isA<FirebaseException>()
        .having((e) => e.code, 'code', 'permission-denied'));

    setUp(() async {
      db = stranger.db;
      final parcel = (await view(mine, 'SPX142')).parcel;
      booking = await mine.book(parcel, await slot('13:00'), collector: 'A');
    });

    test('download the lists', () async {
      for (final list in ['bungkusan', 'janjitemu', 'staf', 'lain']) {
        await expectLater(db.collection(list).get(), refused, reason: list);
      }
      // One at a time, page by page.
      final parcels = db.collection('bungkusan');
      await expectLater(parcels.limit(1).get(), refused);
      await expectLater(
          parcels
              .orderBy('no_pengesanan')
              .startAfter(['A'])
              .limit(1)
              .get(),
          refused);
    });

    test('open a parcel without its tracking number', () async {
      await expectLater(db.doc('bungkusan/B0142').get(), refused);
      await expectLater(
          db
              .collection('bungkusan')
              .where('bungkusanID', isEqualTo: 'B0142')
              .limit(1)
              .get(),
          refused);
      final me = stranger.auth.currentUser!.uid;
      await expectLater(
          db.doc('carian/someone-else').set({
            'no': ['SPX142']
          }),
          refused);
      await db.doc('carian/$me').set({
        'no': ['DHL145']
      });
      await expectLater(db.doc('bungkusan/B0142').get(), refused);
      expect((await db.doc('bungkusan/B0145').get()).exists, isTrue);
    });

    test('follow a slot to a booking', () async {
      final slot = await db.doc('slot_jt/s13').get();
      expect(slot.data()!['janji_dok'], booking.docId);
      await expectLater(
          db.doc('janjitemu/${slot.data()!['janji_dok']}').get(), refused);
    });

    test('take over a booking from the previous version', () async {
      await _put('janjitemu/lama', {
        'bungkusanID': 'B0145',
        'nama_bungkusan': 'NURUL AIN',
        'masa_jt': '14:00',
        'wakil_jt': 'NURUL AIN',
        'created_at': DateTime.now(),
      });
      await _put('bungkusan/B0145', {
        'bungkusanID': 'B0145',
        'no_pengesanan': 'DHL145',
        'nama_bungkusan': 'NURUL AIN',
        'status_bungkusan': 'Sila Ambil',
      });
      final parcel = (await view(other, 'DHL145')).parcel;
      await expectLater(other.book(parcel, await slot('14:00'), collector: 'X'),
          failsWith(BookingProblem.denied));
      expect(await _free('s14'), 1);
    });

    test('cancel or change a booking', () async {
      final parcel = (await view(other, 'SPX142')).parcel;
      await expectLater(
          other.cancel(parcel, booking), failsWith(BookingProblem.denied));
      final ref = db.doc('janjitemu/${booking.docId}');
      await expectLater(ref.delete(), refused);
      await expectLater(ref.update({'wakil_jt': 'X'}), refused);
      await expectLater(
          ref.update({'pelajar': stranger.auth.currentUser!.uid}), refused);
    });

    test('change a parcel without a booking', () async {
      final booked = db.doc('bungkusan/B0142');
      final ready = db.doc('bungkusan/B0145');
      await expectLater(
          booked.update({'status_bungkusan': 'Sedia Diambil'}), refused);
      await expectLater(
          ready.update({'status_bungkusan': 'Sila Ambil'}), refused);
      await expectLater(
          ready.update({'status_bungkusan': 'Sila Ambil', 'janji_dok': 'x'}),
          refused);
      await expectLater(
          ready.update({'status_bungkusan': 'Sudah Diambil'}), refused);
      await expectLater(ready.update({'nama_bungkusan': 'X'}), refused);
      await expectLater(ready.delete(), refused);
    });

    test('fill or free places without a booking', () async {
      final slot = db.doc('slot_jt/s13');
      Map<String, Object> places(List<String> status, String id, int i) => {
            'slots': [
              for (final value in status) {'status': value}
            ],
            'janji_dok': id,
            'janji_tempat': i,
          };
      await expectLater(
          slot.update(places(['diambil', 'diambil'], 'x', 1)), refused);
      await expectLater(
          slot.update(places(['diambil', 'diambil'], booking.docId, 1)),
          refused);
      await expectLater(
          slot.update(places(['kosong', 'kosong'], booking.docId, 0)), refused);
      await expectLater(
          slot.update({
            'slots': [
              {'status': 'kosong'}
            ]
          }),
          refused);
    });

    test('make a booking that takes no place', () async {
      final ref = db.collection('janjitemu').doc();
      final data = {
        'bungkusanID': 'B0145',
        'nama_bungkusan': 'NURUL AIN',
        'masa_jt': '13:00',
        'wakil_jt': 'X',
        'created_at': FieldValue.serverTimestamp(),
        'pelajar': stranger.auth.currentUser!.uid,
        'bungkusan_dok': 'B0145',
        'slot_dok': 's13',
      };
      await expectLater(ref.set(data), refused);
      final batch = db.batch()
        ..set(ref, data)
        ..update(db.doc('bungkusan/B0145'),
            {'status_bungkusan': 'Sila Ambil', 'janji_dok': ref.id});
      await expectLater(batch.commit(), refused);
    });

    test('act as staff', () async {
      await expectLater(
          db.collection('pengumuman').add({'tajuk': 'X'}), refused);
      await expectLater(
          db.doc('statusoperasi/SO1').set({'status': false}), refused);
      await expectLater(
          db.collection('bungkusan').add({'bungkusanID': 'B9'}), refused);
      await expectLater(
          db.doc('staf/${stranger.auth.currentUser!.uid}').set({'emel': 'x'}),
          refused);
    });
  });

  test('a booking cannot be dropped while keeping its place', () async {
    final parcel = (await view(mine, 'SPX142')).parcel;
    final booking =
        await mine.book(parcel, await slot('13:00'), collector: 'A');
    final refused = throwsA(isA<FirebaseException>()
        .having((e) => e.code, 'code', 'permission-denied'));
    final db = phone.db;
    final ref = db.doc('janjitemu/${booking.docId}');
    // Transactions, because a browser allows six connections to one host and
    // each device here that saves another way keeps one open.
    Future<void> save(void Function(Transaction tx) write) =>
        db.runTransaction((tx) async => write(tx));
    await expectLater(save((tx) => tx.delete(ref)), refused);
    await expectLater(
        save((tx) => tx
          ..delete(ref)
          ..update(db.doc('bungkusan/B0142'),
              {'status_bungkusan': 'Sedia Diambil'})),
        refused);
    await expectLater(
        save((tx) => tx
          ..delete(ref)
          ..update(db.doc('slot_jt/s13'), {
            'slots': [
              {'status': 'kosong'},
              {'status': 'kosong'},
            ],
            'janji_dok': booking.docId,
            'janji_tempat': 0,
          })),
        refused);
    expect(await _free('s13'), 1);
  });

  test('a leftover booking cannot free a place today', () async {
    final b = (await view(other, 'DHL145')).parcel;
    await other.book(b, await slot('14:00'), collector: 'B');
    // Mine is from two days ago, for the same time.
    final a = (await view(mine, 'SPX142')).parcel;
    await mine.cancel(
        a, await mine.book(a, await slot('13:00'), collector: 'A'));
    await _put('janjitemu/lama', {
      'bungkusanID': 'B0142',
      'nama_bungkusan': 'NURUL AIN',
      'masa_jt': '14:00',
      'wakil_jt': 'A',
      'pelajar': phone.auth.currentUser!.uid,
      'bungkusan_dok': 'B0142',
      'slot_dok': 'semalam',
      'created_at': DateTime.now().subtract(const Duration(days: 2)),
    });
    await _put('bungkusan/B0142', {
      'bungkusanID': 'B0142',
      'no_pengesanan': 'SPX142',
      'nama_bungkusan': 'NURUL AIN',
      'status_bungkusan': 'Sila Ambil',
      'janji_dok': 'lama',
    });

    final db = phone.db;
    void drop(Transaction tx) => tx
      ..delete(db.doc('janjitemu/lama'))
      ..update(
          db.doc('bungkusan/B0142'), {'status_bungkusan': 'Sedia Diambil'});
    await expectLater(
        db.runTransaction((tx) async {
          drop(tx);
          tx.update(db.doc('slot_jt/s14'), {
            'slots': [
              {'status': 'kosong'}
            ],
            'janji_dok': 'lama',
            'janji_tempat': 0,
          });
        }),
        throwsA(isA<FirebaseException>()
            .having((e) => e.code, 'code', 'permission-denied')));
    expect(await _free('s14'), 0);
    // Dropping it without touching the slot is fine.
    await db.runTransaction((tx) async => drop(tx));
    expect(await _status('B0142'), 'Sedia Diambil');
  });

  test('a slot from another day cannot be booked', () async {
    await _put('slot_jt/s13', {
      'tarikh': toStaffDay(DateTime.now().subtract(const Duration(days: 1))),
      'waktu': '13:00',
      'slots': [
        {'status': 'kosong'}
      ],
    });
    final parcel = (await view(mine, 'SPX142')).parcel;
    final today = DateTime.now();
    await expectLater(
        mine.book(
            parcel,
            PickupSlot(
                docId: 's13',
                time: DateTime(today.year, today.month, today.day, 13),
                free: 1,
                total: 1),
            collector: 'A'),
        failsWith(BookingProblem.denied));
  });

  test('staff can do everything on their website', () async {
    final parcel = (await view(mine, 'SPX142')).parcel;
    final booking =
        await mine.book(parcel, await slot('13:00'), collector: 'A');
    final db = staff.db;
    final me = staff.auth.currentUser!.email;
    expect(
        (await db.collection('staf').where('emel', isEqualTo: me).get()).size,
        1);
    expect((await db.collection('bungkusan').get()).size, 2);
    expect((await db.collection('janjitemu').get()).size, 1);
    // Cancel for a student, the way the staff website does.
    await (db.batch()
          ..delete(db.doc('janjitemu/${booking.docId}'))
          ..update(db.doc('bungkusan/B0142'),
              {'status_bungkusan': 'Sedia Diambil'})
          ..update(db.doc('slot_jt/s13'), {
            'slots': [
              {'status': 'kosong'},
              {'status': 'kosong'},
            ]
          }))
        .commit();
    // The student can then book again.
    final again = await view(mine, 'SPX142', ParcelPhase.ready);
    await mine.book(again.parcel, await slot('14:00'), collector: 'A');
    expect(await _status('B0142'), 'Sila Ambil');
    await db.collection('pengumuman').add({'tajuk': 'Hai'});
    await db.doc('statusoperasi/SO1').set({'status': true});
    await db.doc('bungkusan/B0142').delete();
  });
}
