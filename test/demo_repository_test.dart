import 'package:eziparcel_mobile/core/demo_repository.dart';
import 'package:eziparcel_mobile/core/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DemoRepository repo;

  setUp(() => repo = DemoRepository());
  tearDown(() => repo.dispose());

  Future<Parcel> parcel(String trackingNo) async =>
      (await repo.watchParcel(trackingNo).first)!.parcel;
  Future<PickupSlot> slot(String time) async =>
      (await repo.watchSlots().first).firstWhere((s) => toClock(s.time) == time);
  Matcher failsWith(BookingProblem problem) => throwsA(
      isA<BookingException>().having((e) => e.problem, 'problem', problem));

  test('booking takes one place and marks the parcel', () async {
    final before = await slot('13:00');
    await repo.book(await parcel('SPXMY048217365B'), before, collector: 'A');

    expect((await slot('13:00')).free, before.free - 1);
    final view = await repo.watchParcel('SPXMY048217365B').first;
    expect(view!.phase, ParcelPhase.booked);
    expect(view.appointment!.time, '13:00');
  });

  test('the last place can only be booked once', () async {
    final last = await slot('10:15');
    expect(last.free, 1);
    await repo.book(await parcel('SPXMY048217365B'), last, collector: 'A');

    // The second student still sees the old count on screen.
    await expectLater(
        repo.book(await parcel(DemoRepository.sampleTracking), last,
            collector: 'B'),
        failsWith(BookingProblem.slotTaken));
    final view = await repo.watchParcel(DemoRepository.sampleTracking).first;
    expect(view!.phase, ParcelPhase.ready);
  });

  test('moving a booking frees the old slot', () async {
    final target = await parcel('SPXMY048217365B');
    final one = await slot('13:00');
    final two = await slot('14:00');
    final first = await repo.book(target, one, collector: 'A');
    await repo.book(target, two, collector: 'A', replacing: first);

    expect((await slot('13:00')).free, one.free);
    expect((await slot('14:00')).free, two.free - 1);
  });

  test('cancelling frees the slot and makes the parcel ready again', () async {
    final target = await parcel('SPXMY048217365B');
    final one = await slot('13:00');
    final booking = await repo.book(target, one, collector: 'A');
    await repo.cancel(target, booking);

    expect((await slot('13:00')).free, one.free);
    final view = await repo.watchParcel('SPXMY048217365B').first;
    expect(view!.phase, ParcelPhase.ready);
  });

  test('a collected or already booked parcel cannot be booked', () async {
    final free = await slot('13:00');
    for (final number in ['EF918230417MY', 'JNT630018842917']) {
      await expectLater(
          repo.book(await parcel(number), free, collector: 'A'),
          failsWith(BookingProblem.parcelUnavailable));
    }
    expect((await slot('13:00')).free, free.free);
  });

  test('a booking from yesterday can be replaced', () async {
    final demo = _LaterDemo();
    addTearDown(demo.dispose);
    demo.days = 1;
    final view = (await demo.watchParcel('JNT630018842917').first)!;
    expect(view.missedBooking, isTrue);
    final time = (await demo.watchSlots().first)
        .firstWhere((s) => toClock(s.time) == '13:00');
    final booking = await demo.book(view.parcel, time, collector: 'A');
    expect(booking.time, '13:00');
  });

  test('closing the counter withdraws the rest of the day', () async {
    repo.staffToggleCounter();
    expect((await repo.watchCounter().first)!.stateAt(repo.now()),
        CounterState.closed);
    final left = (await repo.watchSlots().first)
        .where((s) => s.time.isAfter(repo.now()));
    expect(left, isEmpty);
    repo.staffToggleCounter();
    expect((await slot('16:45')).free, greaterThan(0));
  });

  test('a watched number appears once staff record it', () async {
    final seen = <ParcelPhase?>[];
    final sub =
        repo.watchParcel('new 123').listen((view) => seen.add(view?.phase));
    await pumpEventQueue();
    repo.staffRecordParcel('NEW123');
    await pumpEventQueue();
    await sub.cancel();
    expect(seen, [null, ParcelPhase.ready]);
  });

  test('the demo opens during counter hours at any time of day', () async {
    for (final hour in [0, 3, 12, 23]) {
      final late = DemoRepository(startedAt: DateTime(2026, 12, 23, hour, 50));
      final counter = await late.watchCounter().first;
      expect(counter!.stateAt(DateTime(2026, 12, 23, 10, 12)),
          CounterState.open);
      late.dispose();
    }
  });
}

class _LaterDemo extends DemoRepository {
  int days = 0;

  @override
  DateTime now() => super.now().add(Duration(days: days));
}
