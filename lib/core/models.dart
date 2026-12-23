import 'package:intl/intl.dart';

/// Data shared with the staff website. Field names and status strings in
/// Firestore are Malay and must not change, because both apps read them.

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// The staff website stores days with JavaScript's `Date.toDateString()`,
/// for example `Thu Jul 16 2026`.
final DateFormat _staffDay = DateFormat('EEE MMM dd yyyy', 'en_US');

String toStaffDay(DateTime day) => _staffDay.format(day);

DateTime? parseStaffDay(String? value) =>
    value == null ? null : _staffDay.tryParse(value.trim());

/// Puts an `HH:mm` string on [day]. Returns null when it is not a time.
DateTime? parseClock(String? value, DateTime day) {
  final parts = value?.split(':');
  if (parts == null || parts.length < 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  return DateTime(day.year, day.month, day.day, hour, minute);
}

String toClock(DateTime time) => DateFormat('HH:mm', 'en_US').format(time);

/// Tracking numbers are matched without spaces and in capitals.
String normaliseTracking(String input) =>
    input.replaceAll(RegExp(r'\s+'), '').toUpperCase();

enum ParcelStatus {
  ready('Sedia Diambil'),
  booked('Sila Ambil'),
  collected('Sudah Diambil');

  const ParcelStatus(this.stored);

  /// The value of `status_bungkusan` in Firestore.
  final String stored;

  static ParcelStatus parse(String? value) => values.firstWhere(
        (s) => s.stored == value,
        orElse: () => ParcelStatus.ready,
      );
}

class Parcel {
  const Parcel({
    required this.docId,
    required this.id,
    required this.trackingNo,
    required this.name,
    required this.status,
    this.location = '',
    this.staff = '',
    this.photo = '',
    this.recordedAt,
    this.bookingId,
  });

  final String docId;

  /// The number written on the parcel, for example `B0142`.
  final String id;
  final String trackingNo;
  final String name;
  final ParcelStatus status;
  final String location;
  final String staff;
  final String photo;
  final DateTime? recordedAt;

  /// The booking that holds this parcel, or the last one that did.
  final String? bookingId;

  Parcel withStatus(ParcelStatus status) => Parcel(
        docId: docId,
        id: id,
        trackingNo: trackingNo,
        name: name,
        status: status,
        location: location,
        staff: staff,
        photo: photo,
        recordedAt: recordedAt,
        bookingId: bookingId,
      );
}

class Appointment {
  const Appointment({
    required this.docId,
    required this.parcelId,
    required this.time,
    required this.collector,
    required this.createdAt,
  });

  final String docId;
  final String parcelId;

  /// `HH:mm`. Bookings are always for the day they were made.
  final String time;
  final String collector;
  final DateTime createdAt;

  bool isFor(DateTime day) => sameDay(createdAt, day);

  DateTime at(DateTime day) => parseClock(time, day) ?? day;
}

/// Where a parcel is, from the student's point of view.
enum ParcelPhase { ready, booked, collected }

/// A parcel together with its booking, if it has a current one.
class ParcelView {
  const ParcelView({
    required this.parcel,
    required this.phase,
    this.appointment,
    this.missedBooking = false,
  });

  factory ParcelView.of(Parcel parcel, Appointment? appointment, DateTime now) {
    if (parcel.status == ParcelStatus.collected) {
      return ParcelView(parcel: parcel, phase: ParcelPhase.collected);
    }
    if (parcel.status == ParcelStatus.booked && appointment != null) {
      if (appointment.isFor(now)) {
        return ParcelView(
          parcel: parcel,
          phase: ParcelPhase.booked,
          appointment: appointment,
        );
      }
      // The staff website only clears old bookings while someone has it open,
      // so a booking from an earlier day can still be in the database.
      return ParcelView(
        parcel: parcel,
        phase: ParcelPhase.ready,
        missedBooking: true,
      );
    }
    return ParcelView(parcel: parcel, phase: ParcelPhase.ready);
  }

  final Parcel parcel;
  final ParcelPhase phase;
  final Appointment? appointment;
  final bool missedBooking;
}

class PickupSlot {
  const PickupSlot({
    required this.docId,
    required this.time,
    required this.free,
    required this.total,
  });

  final String docId;
  final DateTime time;
  final int free;
  final int total;

  bool get isFull => free <= 0;
}

class CounterHours {
  const CounterHours({
    required this.day,
    required this.opens,
    required this.closes,
    this.updatedAt,
  });

  /// Returns null when the record has no usable hours.
  static CounterHours? parse({
    required String? day,
    required String? opens,
    required String? closes,
    DateTime? updatedAt,
  }) {
    final date = parseStaffDay(day);
    if (date == null) return null;
    final from = parseClock(opens, date);
    var to = parseClock(closes, date);
    if (from == null || to == null) return null;
    // Staff can pick 00:00 as closing time, which means the end of the day.
    if (!to.isAfter(from)) to = to.add(const Duration(days: 1));
    return CounterHours(
        day: date, opens: from, closes: to, updatedAt: updatedAt);
  }

  final DateTime day;
  final DateTime opens;
  final DateTime closes;
  final DateTime? updatedAt;

  CounterState stateAt(DateTime now) {
    if (!now.isBefore(opens) && now.isBefore(closes)) return CounterState.open;
    if (!sameDay(day, now)) return CounterState.unknown;
    return now.isBefore(opens) ? CounterState.opensLater : CounterState.closed;
  }
}

/// [unknown] means staff have not posted hours for today.
enum CounterState { open, opensLater, closed, unknown }

class Announcement {
  const Announcement({
    required this.docId,
    required this.title,
    required this.body,
    required this.author,
    required this.postedAt,
  });

  final String docId;
  final String title;
  final String body;
  final String author;
  final DateTime postedAt;
}

enum BookingProblem { slotTaken, parcelUnavailable, offline, denied, unknown }

class BookingException implements Exception {
  const BookingException(this.problem);

  final BookingProblem problem;

  @override
  String toString() => 'BookingException(${problem.name})';
}
