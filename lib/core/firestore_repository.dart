import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'models.dart';
import 'parcel_repository.dart';

typedef _Json = Map<String, dynamic>;

/// Reads and writes the same collections as the staff website:
/// `bungkusan`, `janjitemu`, `slot_jt`, `statusoperasi` and `pengumuman`.
class FirestoreRepository extends ParcelRepository {
  FirestoreRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const _free = 'kosong';
  static const _taken = 'diambil';

  CollectionReference<_Json> get _parcels => _db.collection('bungkusan');
  CollectionReference<_Json> get _bookings => _db.collection('janjitemu');
  CollectionReference<_Json> get _slots => _db.collection('slot_jt');

  @override
  bool get isDemo => false;

  @override
  DateTime now() => DateTime.now();

  @override
  Stream<ParcelView?> watchParcel(String trackingNo) {
    // Staff edits are saved as typed, so also look for the number unchanged.
    final numbers = {normaliseTracking(trackingNo), trackingNo.trim()};
    final parcels = _parcels
        .where('no_pengesanan', whereIn: numbers.toList())
        .limit(1)
        .snapshots();

    return Stream.multi((out) {
      StreamSubscription<Object?>? bookingSub;
      String? bookingFor;

      final parcelSub = parcels.listen((snapshot) {
        final parcel =
            snapshot.docs.isEmpty ? null : _parcel(snapshot.docs.first);
        if (parcel == null || parcel.status != ParcelStatus.booked) {
          bookingSub?.cancel();
          bookingSub = null;
          bookingFor = null;
          out.add(
              parcel == null ? null : ParcelView.of(parcel, null, now()));
          return;
        }
        if (bookingFor == parcel.id) bookingSub?.cancel();
        bookingFor = parcel.id;
        bookingSub = _bookings
            .where('bungkusanID', isEqualTo: parcel.id)
            .snapshots()
            .listen(
              (found) => out.add(
                  ParcelView.of(parcel, _latestBooking(found.docs), now())),
              onError: out.addError,
            );
      }, onError: out.addError);

      out.onCancel = () async {
        await bookingSub?.cancel();
        await parcelSub.cancel();
      };
    });
  }

  @override
  Stream<CounterHours?> watchCounter() =>
      _db.collection('statusoperasi').doc('SO1').snapshots().map((doc) {
        final data = doc.data();
        if (data == null) return null;
        return CounterHours.parse(
          day: data['tarikh'] as String?,
          opens: data['masabuka'] as String?,
          closes: data['masatutup'] as String?,
          updatedAt: _date(data['updated_at']),
        );
      });

  @override
  Stream<List<PickupSlot>> watchSlots() {
    final today = now();
    // Slots from earlier days stay in the database until staff reopen their
    // site, so only ask for today's.
    return _slots
        .where('tarikh', isEqualTo: toStaffDay(today))
        .snapshots()
        .map((snapshot) {
      final slots = <PickupSlot>[];
      for (final doc in snapshot.docs) {
        final time = parseClock(doc.data()['waktu'] as String?, today);
        if (time == null) continue;
        final places = _places(doc.data());
        slots.add(PickupSlot(
          docId: doc.id,
          time: time,
          free: places.where((p) => p['status'] == _free).length,
          total: places.length,
        ));
      }
      return slots..sort((a, b) => a.time.compareTo(b.time));
    });
  }

  @override
  Stream<List<Announcement>> watchAnnouncements() => _db
      .collection('pengumuman')
      .orderBy('masa', descending: true)
      .limit(50)
      .snapshots()
      .map((snapshot) => [
            for (final doc in snapshot.docs)
              Announcement(
                docId: doc.id,
                title: _text(doc.data()['tajuk']),
                body: _text(doc.data()['isi']),
                author: _text(doc.data()['staf']),
                postedAt: _date(doc.data()['masa']) ?? now(),
              ),
          ]);

  @override
  Future<Appointment> book(
    Parcel parcel,
    PickupSlot slot, {
    required String collector,
    Appointment? replacing,
  }) =>
      _guard(() async {
        final today = now();
        final slotRef = _slots.doc(slot.docId);
        final parcelRef = _parcels.doc(parcel.docId);
        final bookingRef = _bookings.doc();
        final existing = await _bookings
            .where('bungkusanID', isEqualTo: parcel.id)
            .get();
        final oldSlotRef = replacing != null && replacing.isFor(today)
            ? await _slotRefAt(replacing.time, today)
            : null;

        // One transaction, so two students cannot take the last place and a
        // booking is never half written.
        await _db.runTransaction((tx) async {
          final slotDoc = await tx.get(slotRef);
          final parcelDoc = await tx.get(parcelRef);
          final oldSlotDoc = oldSlotRef == null || oldSlotRef == slotRef
              ? null
              : await tx.get(oldSlotRef);

          final stored = parcelDoc.data()?['status_bungkusan'] as String?;
          if (!parcelDoc.exists || stored == ParcelStatus.collected.stored) {
            throw const BookingException(BookingProblem.parcelUnavailable);
          }
          final bookedElsewhere = stored == ParcelStatus.booked.stored &&
              existing.docs.any((doc) =>
                  doc.id != replacing?.docId && _booking(doc).isFor(today));
          if (bookedElsewhere) {
            throw const BookingException(BookingProblem.parcelUnavailable);
          }

          if (oldSlotRef != slotRef) {
            final places = _places(slotDoc.data());
            if (!_flip(places, from: _free, to: _taken)) {
              throw const BookingException(BookingProblem.slotTaken);
            }
            tx.update(slotRef, {'slots': places});
          }
          if (oldSlotDoc != null && oldSlotDoc.exists) {
            final places = _places(oldSlotDoc.data());
            if (_flip(places, from: _taken, to: _free)) {
              tx.update(oldSlotDoc.reference, {'slots': places});
            }
          }
          for (final doc in existing.docs) {
            tx.delete(doc.reference);
          }
          tx.set(bookingRef, {
            'bungkusanID': parcel.id,
            'nama_bungkusan': parcel.name,
            'masa_jt': toClock(slot.time),
            'wakil_jt': collector,
            'created_at': FieldValue.serverTimestamp(),
          });
          tx.update(
              parcelRef, {'status_bungkusan': ParcelStatus.booked.stored});
        });

        return Appointment(
          docId: bookingRef.id,
          parcelId: parcel.id,
          time: toClock(slot.time),
          collector: collector,
          createdAt: today,
        );
      });

  @override
  Future<void> cancel(Parcel parcel, Appointment appointment) =>
      _guard(() async {
        final today = now();
        final parcelRef = _parcels.doc(parcel.docId);
        final slotRef = appointment.isFor(today)
            ? await _slotRefAt(appointment.time, today)
            : null;

        await _db.runTransaction((tx) async {
          final parcelDoc = await tx.get(parcelRef);
          final slotDoc = slotRef == null ? null : await tx.get(slotRef);

          if (slotDoc != null && slotDoc.exists) {
            final places = _places(slotDoc.data());
            if (_flip(places, from: _taken, to: _free)) {
              tx.update(slotDoc.reference, {'slots': places});
            }
          }
          tx.delete(_bookings.doc(appointment.docId));
          if (parcelDoc.data()?['status_bungkusan'] ==
              ParcelStatus.booked.stored) {
            tx.update(
                parcelRef, {'status_bungkusan': ParcelStatus.ready.stored});
          }
        });
      });

  @override
  Future<String?> photoUrl(String reference) async {
    if (reference.isEmpty) return null;
    if (reference.startsWith('http')) return reference;
    try {
      return await FirebaseStorage.instance
          .refFromURL(reference)
          .getDownloadURL();
    } catch (_) {
      return null;
    }
  }

  Future<DocumentReference<_Json>?> _slotRefAt(
      String time, DateTime day) async {
    final found = await _slots
        .where('tarikh', isEqualTo: toStaffDay(day))
        .where('waktu', isEqualTo: time)
        .limit(1)
        .get();
    return found.docs.isEmpty ? null : found.docs.first.reference;
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on BookingException {
      rethrow;
    } on FirebaseException catch (error) {
      throw BookingException(switch (error.code) {
        'unavailable' || 'deadline-exceeded' => BookingProblem.offline,
        'permission-denied' => BookingProblem.denied,
        'aborted' || 'failed-precondition' => BookingProblem.slotTaken,
        _ => BookingProblem.unknown,
      });
    }
  }

  static bool _flip(List<_Json> places,
      {required String from, required String to}) {
    final index = places.indexWhere((p) => p['status'] == from);
    if (index < 0) return false;
    places[index] = {...places[index], 'status': to};
    return true;
  }

  static List<_Json> _places(_Json? data) => [
        for (final place in (data?['slots'] as List<dynamic>? ?? const []))
          if (place is Map) Map<String, dynamic>.from(place),
      ];

  static Parcel _parcel(DocumentSnapshot<_Json> doc) {
    final data = doc.data() ?? const {};
    return Parcel(
      docId: doc.id,
      id: _text(data['bungkusanID']),
      trackingNo: _text(data['no_pengesanan']),
      name: _text(data['nama_bungkusan']),
      status: ParcelStatus.parse(data['status_bungkusan'] as String?),
      location: _text(data['lokasi_bungkusan']),
      staff: _text(data['staf']),
      photo: _text(data['gambar_bungkusan']),
      recordedAt: _date(data['masa_rekod']),
    );
  }

  Appointment _booking(DocumentSnapshot<_Json> doc) {
    final data = doc.data() ?? const {};
    return Appointment(
      docId: doc.id,
      parcelId: _text(data['bungkusanID']),
      time: _text(data['masa_jt']),
      collector: _text(data['wakil_jt']),
      createdAt: _date(data['created_at']) ?? now(),
    );
  }

  Appointment? _latestBooking(List<DocumentSnapshot<_Json>> docs) {
    if (docs.isEmpty) return null;
    return docs
        .map(_booking)
        .reduce((a, b) => a.createdAt.isAfter(b.createdAt) ? a : b);
  }

  static String _text(Object? value) => value?.toString() ?? '';

  static DateTime? _date(Object? value) =>
      value is Timestamp ? value.toDate() : null;
}
