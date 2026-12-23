import 'dart:async';

import 'models.dart';
import 'parcel_repository.dart';

/// Sample data held in memory. Nothing here reaches the real database.
///
/// The demo clock starts at 10:12 every time, so the counter is open and there
/// are places to book whatever time someone opens the link.
class DemoRepository extends ParcelRepository {
  DemoRepository({DateTime? startedAt, this.latency = Duration.zero})
      : _started = startedAt ?? DateTime.now() {
    _seed();
  }

  /// A short wait before the first lookup result, so loading states show.
  final Duration latency;

  final DateTime _started;
  final _elapsed = Stopwatch()..start();
  final _changes = StreamController<void>.broadcast();

  final Map<String, Parcel> _parcels = {};
  final Map<String, Appointment> _bookings = {};
  final List<Announcement> _posts = [];
  late List<PickupSlot> _slots;
  late CounterHours _hours;
  int _nextId = 146;
  int _nextBooking = 1;
  int _nextPost = 1;

  /// Saved on the home screen when the demo starts.
  static const startingParcels = [
    'SPXMY048217365B',
    'JNT630018842917',
    'EF918230417MY',
  ];

  /// Someone else's parcel, for trying the search.
  static const sampleTracking = 'DHLMY7720415936';

  @override
  bool get isDemo => true;

  @override
  DateTime now() {
    final today = DateTime(_started.year, _started.month, _started.day);
    return today
        .add(const Duration(hours: 10, minutes: 12))
        .add(_elapsed.elapsed);
  }

  void _seed() {
    final today = now();
    DateTime ago(int days, int hour, int minute) =>
        DateTime(today.year, today.month, today.day - days, hour, minute);

    void parcel(String id, String tracking, String name, ParcelStatus status,
        String shelf, DateTime recorded) {
      _parcels[tracking] = Parcel(
        docId: id,
        id: id,
        trackingNo: tracking,
        name: name,
        status: status,
        location: shelf,
        staff: 'STF01 AZLINA',
        photo: 'demo:$id',
        recordedAt: recorded,
      );
    }

    parcel('B0142', 'SPXMY048217365B', 'NURUL AIN BINTI ROSLAN',
        ParcelStatus.ready, 'RAK A3', ago(0, 9, 20));
    parcel('B0139', 'JNT630018842917', 'NURUL AIN BINTI ROSLAN',
        ParcelStatus.booked, 'RAK C1', ago(1, 15, 40));
    parcel('B0127', 'EF918230417MY', 'NURUL AIN BINTI ROSLAN',
        ParcelStatus.collected, 'RAK B2', ago(4, 11, 5));
    parcel('B0145', sampleTracking, 'LIM WEI JIE', ParcelStatus.ready,
        'RAK D2', ago(0, 9, 48));

    _bookings['B0139'] = Appointment(
      docId: 'demo-booking-0',
      parcelId: 'B0139',
      time: '11:30',
      collector: 'NURUL AIN BINTI ROSLAN',
      createdAt: ago(0, 9, 5),
    );

    _hours = CounterHours(
      day: ago(0, 0, 0),
      opens: ago(0, 9, 0),
      closes: ago(0, 17, 0),
      updatedAt: ago(0, 8, 52),
    );

    // Taken places per quarter hour from 09:15: a late morning rush, a quiet
    // early afternoon, then people arriving after class.
    const taken = [
      1, 2, 2, 3, 3, 4, 4, 4, 3, 3, 4, 4, 3, 2, 3, //
      1, 0, 1, 0, 1, 1, 0, 2, 2, 3, 4, 3, 2, 3, 2, 1,
    ];
    _slots = [
      for (var i = 0; i < taken.length; i++)
        PickupSlot(
          docId: 'slot-$i',
          time: ago(0, 9, 15 + i * 15),
          free: 4 - taken[i],
          total: 4,
        ),
    ];

    _posts.addAll([
      Announcement(
        docId: 'demo-post-a',
        title: 'Kaunter penuh menjelang tengah hari',
        body: 'Bungkusan jualan hujung tahun sedang tiba. Slot antara 1:00 dan '
            '3:00 petang paling lapang, jadi tempah waktu itu jika boleh.',
        author: 'STF01 AZLINA',
        postedAt: ago(0, 9, 2),
      ),
      Announcement(
        docId: 'demo-post-b',
        title: 'Kaunter rehat untuk solat Jumaat',
        body: 'Setiap Jumaat kaunter ditutup dari 12:15 hingga 2:45 petang. '
            'Tiada slot janji temu dibuka dalam waktu ini.',
        author: 'STF02 FAIZ',
        postedAt: ago(3, 16, 30),
      ),
      Announcement(
        docId: 'demo-post-c',
        title: 'Bawa kad matrik jika mengambil sebagai wakil',
        body: 'Wakil perlu menyebut ID bungkusan dan menunjukkan kad matrik '
            'sendiri. Nama wakil mesti sama dengan nama dalam janji temu.',
        author: 'STF01 AZLINA',
        postedAt: ago(9, 10, 15),
      ),
    ]);
  }

  Stream<T> _watch<T>(T Function() read, {Duration delay = Duration.zero}) =>
      Stream.multi((out) {
        StreamSubscription<void>? sub;
        void start() {
          if (out.isClosed) return;
          out.add(read());
          sub = _changes.stream.listen((_) => out.add(read()));
        }

        Timer? timer;
        if (delay == Duration.zero) {
          start();
        } else {
          timer = Timer(delay, start);
        }
        out.onCancel = () {
          timer?.cancel();
          sub?.cancel();
        };
      });

  @override
  Stream<ParcelView?> watchParcel(String trackingNo) {
    final key = normaliseTracking(trackingNo);
    return _watch(() {
      final parcel = _parcels[key];
      if (parcel == null) return null;
      return ParcelView.of(parcel, _bookings[parcel.id], now());
    }, delay: latency);
  }

  @override
  Stream<CounterHours?> watchCounter() => _watch(() => _hours);

  @override
  Stream<List<PickupSlot>> watchSlots() => _watch(() => [
        for (final slot in _slots)
          if (slot.time.isBefore(_hours.closes)) slot,
      ]);

  @override
  Stream<List<Announcement>> watchAnnouncements() =>
      _watch(() => List.of(_posts)
        ..sort((a, b) => b.postedAt.compareTo(a.postedAt)));

  @override
  Future<Appointment> book(
    Parcel parcel,
    PickupSlot slot, {
    required String collector,
    Appointment? replacing,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final stored = _parcels[parcel.trackingNo];
    final booked = _bookings[parcel.id];
    // One from an earlier day no longer holds the parcel.
    final current = booked != null && booked.isFor(now()) ? booked : null;
    if (stored == null ||
        stored.status == ParcelStatus.collected ||
        (current != null && current.docId != replacing?.docId)) {
      throw const BookingException(BookingProblem.parcelUnavailable);
    }
    final time = toClock(slot.time);
    if (current?.time != time) {
      if (!_changePlaces(time, -1)) {
        throw const BookingException(BookingProblem.slotTaken);
      }
      if (current != null) _changePlaces(current.time, 1);
    }
    final booking = Appointment(
      docId: 'demo-booking-${_nextBooking++}',
      parcelId: parcel.id,
      time: time,
      collector: collector,
      createdAt: now(),
    );
    _bookings[parcel.id] = booking;
    _parcels[parcel.trackingNo] = stored.withStatus(ParcelStatus.booked);
    _changes.add(null);
    return booking;
  }

  @override
  Future<void> cancel(Parcel parcel, Appointment appointment) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final stored = _parcels[parcel.trackingNo];
    if (stored == null || _bookings[parcel.id]?.docId != appointment.docId) {
      throw const BookingException(BookingProblem.parcelUnavailable);
    }
    _bookings.remove(parcel.id);
    _changePlaces(appointment.time, 1);
    _parcels[parcel.trackingNo] = stored.withStatus(ParcelStatus.ready);
    _changes.add(null);
  }

  bool _changePlaces(String time, int by) {
    final index = _slots.indexWhere((s) => toClock(s.time) == time);
    if (index < 0) return false;
    final slot = _slots[index];
    final free = slot.free + by;
    if (free < 0) return false;
    _slots[index] = PickupSlot(
      docId: slot.docId,
      time: slot.time,
      free: free.clamp(0, slot.total),
      total: slot.total,
    );
    return true;
  }

  // What staff would do on their website, so one person can show both sides.

  /// Records a parcel for [trackingNo] and returns its ID.
  String staffRecordParcel(String trackingNo) {
    final key = normaliseTracking(trackingNo);
    final existing = _parcels[key];
    if (existing != null) return existing.id;
    final id = 'B${'${_nextId++}'.padLeft(4, '0')}';
    _parcels[key] = Parcel(
      docId: id,
      id: id,
      trackingNo: key,
      name: 'NURUL AIN BINTI ROSLAN',
      status: ParcelStatus.ready,
      location: 'RAK A1',
      staff: 'STF02 FAIZ',
      photo: 'demo:$id',
      recordedAt: now(),
    );
    _changes.add(null);
    return id;
  }

  /// Hands over the next booked parcel. Returns its ID, or null if none.
  String? staffHandOver() {
    final booked = _parcels.values
        .where((p) => p.status == ParcelStatus.booked)
        .toList()
      ..sort((a, b) =>
          _bookings[a.id]!.time.compareTo(_bookings[b.id]!.time));
    if (booked.isEmpty) return null;
    final parcel = booked.first;
    _bookings.remove(parcel.id);
    _parcels[parcel.trackingNo] = parcel.withStatus(ParcelStatus.collected);
    _changes.add(null);
    return parcel.id;
  }

  bool get counterOpen => _hours.stateAt(now()) == CounterState.open;

  void staffToggleCounter() {
    final time = now();
    final day = DateTime(time.year, time.month, time.day);
    _hours = CounterHours(
      day: day,
      opens: day.add(const Duration(hours: 9)),
      closes: counterOpen
          ? DateTime(time.year, time.month, time.day, time.hour, time.minute)
          : day.add(const Duration(hours: 17)),
      updatedAt: time,
    );
    _changes.add(null);
  }

  void staffAnnounce() {
    _posts.add(Announcement(
      docId: 'demo-post-${_nextPost++}',
      title: 'Lori kurier baru sampai',
      body: 'Bungkusan sedang direkod sekarang. Semak semula nombor '
          'pengesanan anda dalam masa setengah jam.',
      author: 'STF02 FAIZ',
      postedAt: now(),
    ));
    _changes.add(null);
  }

  @override
  Future<String?> photoUrl(String reference) async => null;

  @override
  void dispose() => _changes.close();
}
