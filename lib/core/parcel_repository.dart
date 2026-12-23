import 'models.dart';

/// Everything the app needs from a backend.
///
/// [FirestoreRepository] talks to the database shared with the staff website.
/// [DemoRepository] keeps sample data in memory so anyone can try the app.
abstract class ParcelRepository {
  bool get isDemo;

  /// The time the app should treat as now.
  DateTime now();

  /// Emits null while no parcel has this tracking number.
  Stream<ParcelView?> watchParcel(String trackingNo);

  /// Emits null when staff have never posted any hours.
  Stream<CounterHours?> watchCounter();

  /// Today's slots in time order, including full and past ones.
  Stream<List<PickupSlot>> watchSlots();

  /// Newest first.
  Stream<List<Announcement>> watchAnnouncements();

  /// Books [slot] for [parcel] and returns the booking. Pass the current
  /// booking as [replacing] to move it. Throws [BookingException].
  Future<Appointment> book(
    Parcel parcel,
    PickupSlot slot, {
    required String collector,
    Appointment? replacing,
  });

  /// Cancels [appointment] and frees its slot. Throws [BookingException].
  Future<void> cancel(Parcel parcel, Appointment appointment);

  /// Turns the stored photo reference into a URL that can be displayed.
  Future<String?> photoUrl(String reference);

  void dispose() {}
}
