import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'models.dart';
import 'parcel_repository.dart';

typedef _Json = Map<String, dynamic>;

/// Reads and writes the same collections as the staff website:
/// `bungkusan`, `janjitemu`, `slot_jt`, `statusoperasi` and `pengumuman`.
///
/// Bookings also carry the links that `firebase/firestore.rules` checks:
/// `janji_dok` on the parcel and slot, `pelajar`, `bungkusan_dok` and
/// `slot_dok` on the booking. `carian` holds the tracking numbers each phone
/// has looked up. The staff website ignores all of these.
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
    final numbers =
        {normaliseTracking(trackingNo), trackingNo.trim()}.toList();

    return Stream.multi((out) {
      StreamSubscription<Object?>? bookingSub;

      final parcelSub = _parcelNumbered(numbers).listen((parcel) {
        bookingSub?.cancel();
        bookingSub = null;
        if (parcel == null || parcel.status != ParcelStatus.booked) {
          out.add(
              parcel == null ? null : ParcelView.of(parcel, null, now()));
          return;
        }
        bookingSub = _watchBooking(parcel).listen(
          (booking) => out.add(ParcelView.of(parcel, booking, now())),
          onError: out.addError,
        );
      }, onError: out.addError);

      out.onCancel = () async {
        await bookingSub?.cancel();
        await parcelSub.cancel();
      };
    });
  }

  Stream<Parcel?> _parcelNumbered(List<String> numbers) => Stream.multi((out) {
        final found = numbers.length == 1
            ? _parcels.where('no_pengesanan', isEqualTo: numbers.single)
            : _parcels.where('no_pengesanan', whereIn: numbers);
        StreamSubscription<Object?>? parcels;

        void listen({required bool asked}) {
          parcels = found.limit(1).snapshots().listen(
            (snapshot) => out.add(
                snapshot.docs.isEmpty ? null : _parcel(snapshot.docs.first)),
            onError: (Object error, StackTrace trace) async {
              try {
                // The rules only show a parcel to a phone that has said which
                // number it is looking for.
                if (!asked &&
                    error is FirebaseException &&
                    error.code == 'permission-denied' &&
                    await _ask(numbers)) {
                  if (out.hasListener) listen(asked: true);
                  return;
                }
                out.addError(error, trace);
              } catch (error, trace) {
                out.addError(error, trace);
              }
            },
          );
        }

        listen(asked: false);
        out.onCancel = () => parcels?.cancel();
      });

  Future<bool> _ask(List<String> numbers) async {
    final student = await _student();
    if (student == null) return false;
    // A transaction fails when offline. A plain save would wait forever.
    await _db.runTransaction((tx) async => tx.set(
        _db.collection('carian').doc(student),
        {'no': FieldValue.arrayUnion(numbers)},
        SetOptions(merge: true)));
    return true;
  }

  Stream<Appointment?> _watchBooking(Parcel parcel) {
    final id = parcel.bookingId;
    if (id != null) {
      return _bookings
          .doc(id)
          .snapshots()
          .map((doc) => doc.exists ? _booking(doc) : null);
    }
    return Stream.fromFuture(_unlinkedBooking(parcel))
        .map((doc) => doc == null ? null : _booking(doc));
  }

  /// Bookings made before parcels stored `janji_dok`. The security rules stop
  /// students from searching bookings, and then there is nothing to show.
  Future<DocumentSnapshot<_Json>?> _unlinkedBooking(Parcel parcel) async {
    try {
      final found =
          await _bookings.where('bungkusanID', isEqualTo: parcel.id).get();
      return found.docs.isEmpty
          ? null
          : found.docs.reduce((a, b) =>
              _booking(a).createdAt.isAfter(_booking(b).createdAt) ? a : b);
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') return null;
      rethrow;
    }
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
  Stream<List<PickupSlot>> watchSlots() => Stream.multi((out) {
        StreamSubscription<Object?>? slots;
        Timer? midnight;

        void listen() {
          final today = now();
          slots?.cancel();
          slots = _slotsOn(today).listen(out.add, onError: out.addError);
          // An app left open overnight moves on to the new day's slots.
          final tomorrow = DateTime(today.year, today.month, today.day + 1);
          midnight = Timer(
              tomorrow.difference(today) + const Duration(seconds: 1), listen);
        }

        listen();
        out.onCancel = () async {
          midnight?.cancel();
          await slots?.cancel();
        };
      });

  // Slots from earlier days stay in the database until staff reopen their
  // site, so only ask for one day.
  Stream<List<PickupSlot>> _slotsOn(DateTime day) => _slots
          .where('tarikh', isEqualTo: toStaffDay(day))
          .snapshots()
          .map((snapshot) {
        final slots = <PickupSlot>[];
        for (final doc in snapshot.docs) {
          final time = parseClock(doc.data()['waktu'] as String?, day);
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
        final student = await _student();
        final time = toClock(slot.time);
        final slotRef = _slots.doc(slot.docId);
        final parcelRef = _parcels.doc(parcel.docId);
        final newRef = _bookings.doc();
        final unlinked = parcel.bookingId == null &&
                parcel.status == ParcelStatus.booked
            ? await _unlinkedBooking(parcel)
            : null;
        final oldSlotRef = replacing != null && replacing.isFor(today)
            ? await _slotRefAt(replacing.time, today)
            : null;

        // One transaction, so two students cannot take the last place, a parcel
        // cannot be booked twice, and a booking is never half written.
        //
        // Problems are kept here and thrown afterwards: in a browser, an error
        // thrown inside a transaction loses its type.
        BookingProblem? problem;
        var bookingRef = newRef;
        await _transact(parcel, (tx) async {
          problem = null;
          bookingRef = newRef;
          final parcelDoc = await tx.get(parcelRef);
          final slotDoc = await tx.get(slotRef);
          final oldSlotDoc = oldSlotRef == null || oldSlotRef == slotRef
              ? null
              : await tx.get(oldSlotRef);

          final stored = parcelDoc.data()?['status_bungkusan'] as String?;
          if (!parcelDoc.exists || stored == ParcelStatus.collected.stored) {
            problem = BookingProblem.parcelUnavailable;
            return;
          }

          final heldBy = parcelDoc.data()?['janji_dok'] as String?;
          // An earlier try was saved, but its answer never reached this phone.
          if (heldBy == newRef.id) return;
          final held = stored != ParcelStatus.booked.stored
              ? null
              : heldBy == null
                  ? unlinked
                  : await tx.get(_bookings.doc(heldBy));
          final holds =
              held != null && held.exists && _booking(held).isFor(today);
          if (holds && held.id != replacing?.docId) {
            problem = BookingProblem.parcelUnavailable;
            return;
          }

          if (holds && _booking(held).time == time) {
            bookingRef = held.reference;
            tx.update(held.reference, {'wakil_jt': collector});
            return;
          }

          final taken = _flip(slotDoc.data(), from: _free, to: _taken);
          if (taken == null) {
            problem = BookingProblem.slotTaken;
            return;
          }
          tx.update(slotRef, {...taken, 'janji_dok': newRef.id});
          if (held != null && held.exists) {
            final freed =
                holds ? _flip(oldSlotDoc?.data(), from: _taken, to: _free) : null;
            if (freed != null) {
              tx.update(oldSlotDoc!.reference, {...freed, 'janji_dok': held.id});
            }
            tx.delete(held.reference);
          }
          tx.set(newRef, {
            'bungkusanID': parcel.id,
            'nama_bungkusan': parcel.name,
            'masa_jt': time,
            'wakil_jt': collector,
            'created_at': FieldValue.serverTimestamp(),
            'bungkusan_dok': parcel.docId,
            'slot_dok': slot.docId,
            'pelajar': ?student,
          });
          tx.update(parcelRef, {
            'status_bungkusan': ParcelStatus.booked.stored,
            'janji_dok': newRef.id,
          });
        });
        if (problem case final problem?) throw BookingException(problem);

        return Appointment(
          docId: bookingRef.id,
          parcelId: parcel.id,
          time: time,
          collector: collector,
          createdAt: today,
        );
      });

  @override
  Future<void> cancel(Parcel parcel, Appointment appointment) =>
      _guard(() async {
        final today = now();
        await _student();
        final parcelRef = _parcels.doc(parcel.docId);
        final bookingRef = _bookings.doc(appointment.docId);
        final slotRef = appointment.isFor(today)
            ? await _slotRefAt(appointment.time, today)
            : null;

        await _transact(parcel, (tx) async {
          final bookingDoc = await tx.get(bookingRef);
          // Already cancelled, perhaps by an earlier try that did go through.
          // Freeing a place again would take it from another student.
          if (!bookingDoc.exists) return;
          final parcelDoc = await tx.get(parcelRef);
          final slotDoc = slotRef == null ? null : await tx.get(slotRef);

          final freed = _flip(slotDoc?.data(), from: _taken, to: _free);
          if (freed != null) {
            tx.update(slotDoc!.reference, {...freed, 'janji_dok': bookingRef.id});
          }
          tx.delete(bookingRef);
          final data = parcelDoc.data();
          if (data?['status_bungkusan'] == ParcelStatus.booked.stored &&
              (data?['janji_dok'] ?? bookingRef.id) == bookingRef.id) {
            tx.update(
                parcelRef, {'status_bungkusan': ParcelStatus.ready.stored});
          }
        });
      });

  /// Runs [write], again if needed. When someone else changes the same slot or
  /// parcel first, the security rules see a write based on old data and refuse
  /// it. A new try reads the new data. A real refusal just repeats.
  Future<void> _transact(
      Parcel parcel, Future<void> Function(Transaction tx) write) async {
    for (var tries = 1;; tries++) {
      // In a browser, an error thrown inside a transaction loses its type.
      FirebaseException? inside;
      try {
        return await _db.runTransaction((tx) async {
          inside = null;
          try {
            await write(tx);
          } on FirebaseException catch (error) {
            inside = error;
            rethrow;
          }
        });
      } catch (error) {
        final cause = inside ?? error;
        if (cause is! FirebaseException ||
            cause.code != 'permission-denied' ||
            tries == 3) {
          throw cause;
        }
        // The parcel may have been on screen since before the rules asked.
        await _ask([parcel.trackingNo]);
      }
    }
  }

  Future<String?>? _signIn;

  /// The anonymous account of this phone, made when the security rules first
  /// need it. They use it so that only this phone can change its bookings.
  ///
  /// Shared, so that several parcels loading at once make one account.
  Future<String?> _student() =>
      _signIn ??= _account().whenComplete(() => _signIn = null);

  Future<String?> _account() async {
    final auth = FirebaseAuth.instanceFor(app: _db.app);
    final user = auth.currentUser ?? await auth.authStateChanges().first;
    if (user != null) return user.uid;
    try {
      return (await auth.signInAnonymously()).user?.uid;
    } on FirebaseAuthException catch (error) {
      if (error.code == 'network-request-failed') rethrow;
      // Anonymous sign-in may be switched off in the Firebase console. Let the
      // rules decide whether the booking is still allowed.
      return null;
    }
  }

  @override
  Future<String?> photoUrl(String reference) async {
    if (reference.isEmpty) return null;
    if (reference.startsWith('http')) return reference;
    try {
      return await FirebaseStorage.instanceFor(app: _db.app)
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
        'unavailable' ||
        'deadline-exceeded' ||
        'network-request-failed' =>
          BookingProblem.offline,
        'permission-denied' => BookingProblem.denied,
        'aborted' || 'failed-precondition' => BookingProblem.slotTaken,
        _ => BookingProblem.unknown,
      });
    }
  }

  /// The slot fields after one place changes, or null if none is [from].
  static _Json? _flip(_Json? slot, {required String from, required String to}) {
    final places = _places(slot);
    final index = places.indexWhere((p) => p['status'] == from);
    if (index < 0) return null;
    places[index] = {...places[index], 'status': to};
    return {'slots': places, 'janji_tempat': index};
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
      bookingId: data['janji_dok'] as String?,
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

  static String _text(Object? value) => value?.toString() ?? '';

  static DateTime? _date(Object? value) =>
      value is Timestamp ? value.toDate() : null;
}
