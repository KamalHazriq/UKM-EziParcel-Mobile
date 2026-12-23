import 'package:eziparcel_mobile/core/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  CounterHours hours(String day, String opens, String closes) =>
      CounterHours.parse(day: day, opens: opens, closes: closes)!;

  group('counter hours', () {
    test('open between opening and closing time', () {
      final h = hours('Wed Dec 23 2026', '09:00', '17:00');
      expect(h.stateAt(DateTime(2026, 12, 23, 8, 59)), CounterState.opensLater);
      expect(h.stateAt(DateTime(2026, 12, 23, 9)), CounterState.open);
      expect(h.stateAt(DateTime(2026, 12, 23, 16, 59)), CounterState.open);
      expect(h.stateAt(DateTime(2026, 12, 23, 17)), CounterState.closed);
    });

    test('hours posted for an earlier day do not make today open', () {
      final h = hours('Thu Jul 16 2026', '10:30', '12:00');
      expect(h.stateAt(DateTime(2026, 12, 23, 11)), CounterState.unknown);
    });

    test('closing at 00:00 means the end of the day', () {
      final h = hours('Wed Dec 23 2026', '14:00', '00:00');
      expect(h.stateAt(DateTime(2026, 12, 23, 23, 30)), CounterState.open);
      expect(h.stateAt(DateTime(2026, 12, 24, 0, 0)), CounterState.unknown);
    });

    test('unusable values are ignored', () {
      expect(CounterHours.parse(day: null, opens: '09:00', closes: '17:00'),
          isNull);
      expect(
          CounterHours.parse(
              day: 'Wed Dec 23 2026', opens: '', closes: '17:00'),
          isNull);
    });
  });

  test('days match the format the staff website writes', () {
    expect(toStaffDay(DateTime(2026, 7, 1)), 'Wed Jul 01 2026');
    expect(parseStaffDay('Wed Jul 01 2026'), DateTime(2026, 7, 1));
  });

  test('tracking numbers ignore spaces and case', () {
    expect(normaliseTracking(' spxmy 0482 17365b '), 'SPXMY048217365B');
  });

  group('a parcel with a booking', () {
    const parcel = Parcel(
      docId: 'x',
      id: 'B0001',
      trackingNo: 'T1',
      name: 'A',
      status: ParcelStatus.booked,
    );
    Appointment bookedOn(DateTime day) => Appointment(
        docId: 'j',
        parcelId: 'B0001',
        time: '11:30',
        collector: 'A',
        createdAt: day);

    test('is booked on the day it was made', () {
      final now = DateTime(2026, 12, 23, 10);
      final view = ParcelView.of(parcel, bookedOn(now), now);
      expect(view.phase, ParcelPhase.booked);
      expect(view.missedBooking, isFalse);
    });

    test('can be booked again once that day has passed', () {
      final view = ParcelView.of(parcel, bookedOn(DateTime(2026, 12, 22, 10)),
          DateTime(2026, 12, 23, 10));
      expect(view.phase, ParcelPhase.ready);
      expect(view.missedBooking, isTrue);
    });
  });
}
