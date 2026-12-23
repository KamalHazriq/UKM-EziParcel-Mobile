import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_repository.dart';
import 'models.dart';
import 'parcel_repository.dart';

enum AppDesign { modern, classic }

enum DataSource { demo, live }

/// Something that happened to a saved parcel while the app was open.
class ParcelEvent {
  const ParcelEvent(this.view, this.previous);

  final ParcelView view;

  /// Null when the parcel was not recorded before, so it has just arrived.
  final ParcelPhase? previous;
}

/// Settings, saved parcels and the active backend.
class AppState extends ChangeNotifier {
  AppState({
    this._prefs,
    required this._openLive,
    this._openDemo = _defaultDemo,
    this._defaultSource = DataSource.demo,
  }) {
    _design = _read(_kDesign, AppDesign.values, AppDesign.modern);
    _themeMode = _read(_kTheme, ThemeMode.values, ThemeMode.system);
    _locale = Locale(_prefs?.getString(_kLanguage) == 'en' ? 'en' : 'ms');
    _useRepository(_openDemo());
  }

  static ParcelRepository _defaultDemo() =>
      DemoRepository(latency: const Duration(milliseconds: 350));

  static const _kDesign = 'design';
  static const _kTheme = 'theme';
  static const _kLanguage = 'language';
  static const _kSource = 'source';
  static const _kSaved = 'saved_parcels';
  static const _kBookings = 'my_bookings';
  static const _kSeen = 'announcements_seen';

  final SharedPreferences? _prefs;
  final Future<ParcelRepository> Function() _openLive;
  final ParcelRepository Function() _openDemo;
  final DataSource _defaultSource;

  late AppDesign _design;
  late ThemeMode _themeMode;
  late Locale _locale;
  late ParcelRepository _repository;

  final _events = StreamController<ParcelEvent>.broadcast();
  final Map<String, StreamSubscription<ParcelView?>> _parcelSubs = {};
  final Map<String, ParcelView?> _views = {};
  final Set<String> _loaded = {};
  List<String> _saved = [];
  Set<String> _myBookings = {};
  StreamSubscription<List<Announcement>>? _postSub;
  List<Announcement> _posts = const [];
  late DateTime _seenPostsAt;
  bool _switching = false;
  bool _disposed = false;

  AppDesign get design => _design;
  ThemeMode get themeMode => _themeMode;
  Locale get locale => _locale;
  bool get isEnglish => _locale.languageCode == 'en';
  ParcelRepository get repository => _repository;
  DataSource get source =>
      _repository.isDemo ? DataSource.demo : DataSource.live;
  bool get switchingSource => _switching;
  Stream<ParcelEvent> get events => _events.stream;

  /// Opens the backend chosen last time. Returns false if it could not start,
  /// in which case the app stays on the demo data.
  Future<bool> restoreSource() {
    final wanted = _read(_kSource, DataSource.values, _defaultSource);
    if (wanted == DataSource.demo) return Future.value(true);
    return setSource(wanted, remember: false);
  }

  Future<bool> setSource(DataSource source, {bool remember = true}) async {
    if (source == this.source || _switching) return true;
    _switching = true;
    notifyListeners();
    try {
      _useRepository(
          source == DataSource.live ? await _openLive() : _openDemo());
      if (remember) await _write(_kSource, source.name);
      return true;
    } catch (error) {
      debugPrint('Could not open the $source backend: $error');
      return false;
    } finally {
      _switching = false;
      if (!_disposed) notifyListeners();
    }
  }

  void resetDemo() {
    if (!_repository.isDemo) return;
    _useRepository(_openDemo());
    notifyListeners();
  }

  void _useRepository(ParcelRepository next) {
    final hadPrevious = _parcelSubs.isNotEmpty || _postSub != null;
    for (final sub in _parcelSubs.values) {
      sub.cancel();
    }
    _parcelSubs.clear();
    _views.clear();
    _loaded.clear();
    _postSub?.cancel();
    _posts = const [];
    if (hadPrevious) _repository.dispose();

    _repository = next;
    // Demo parcels start over with the demo, so only real ones are stored.
    _saved = next.isDemo
        ? List.of(DemoRepository.startingParcels)
        : _prefs?.getStringList(_kSaved) ?? [];
    _myBookings = next.isDemo
        ? {'demo-booking-0'}
        : (_prefs?.getStringList(_kBookings) ?? const []).toSet();
    // On first use only recent posts count as unread, not the whole archive.
    final seen = next.isDemo ? null : _prefs?.getString(_kSeen);
    _seenPostsAt = DateTime.tryParse(seen ?? '') ??
        next.now().subtract(Duration(days: next.isDemo ? 1 : 7));

    for (final number in _saved) {
      _follow(number);
    }
    _postSub = next.watchAnnouncements().listen((posts) {
      _posts = posts;
      notifyListeners();
    }, onError: (Object _) {});
  }

  void _follow(String trackingNo) {
    _parcelSubs[trackingNo] =
        _repository.watchParcel(trackingNo).listen((view) {
      final before = _views[trackingNo];
      final known = !_loaded.add(trackingNo);
      _views[trackingNo] = view;
      if (known && view != null && before?.phase != view.phase) {
        _events.add(ParcelEvent(view, before?.phase));
      }
      notifyListeners();
    }, onError: (Object _) {
      _loaded.add(trackingNo);
      notifyListeners();
    });
  }

  // Settings

  void setDesign(AppDesign value) {
    if (value == _design) return;
    _design = value;
    _write(_kDesign, value.name);
    notifyListeners();
  }

  void setThemeMode(ThemeMode value) {
    _themeMode = value;
    _write(_kTheme, value.name);
    notifyListeners();
  }

  void setEnglish(bool value) {
    _locale = Locale(value ? 'en' : 'ms');
    _write(_kLanguage, _locale.languageCode);
    notifyListeners();
  }

  // Saved parcels

  List<String> get savedNumbers => List.unmodifiable(_saved);
  bool isSaved(String trackingNo) =>
      _saved.contains(normaliseTracking(trackingNo));
  bool isLoaded(String trackingNo) => _loaded.contains(trackingNo);
  ParcelView? savedView(String trackingNo) => _views[trackingNo];

  void save(String trackingNo) {
    final number = normaliseTracking(trackingNo);
    if (number.isEmpty || _saved.contains(number)) return;
    _saved = [number, ..._saved];
    _follow(number);
    _storeSaved();
    notifyListeners();
  }

  void remove(String trackingNo) {
    final number = normaliseTracking(trackingNo);
    if (!_saved.contains(number)) return;
    _saved = [..._saved]..remove(number);
    _parcelSubs.remove(number)?.cancel();
    _views.remove(number);
    _loaded.remove(number);
    _storeSaved();
    notifyListeners();
  }

  void _storeSaved() {
    if (!_repository.isDemo) _prefs?.setStringList(_kSaved, _saved);
  }

  // Bookings. There is no login, so this device can only change the ones it
  // made itself.

  bool isMyBooking(Appointment appointment) =>
      _myBookings.contains(appointment.docId);

  Future<Appointment> book(
    Parcel parcel,
    PickupSlot slot, {
    required String collector,
    Appointment? replacing,
  }) async {
    final booking = await _repository.book(parcel, slot,
        collector: collector, replacing: replacing);
    // Changing only the collector keeps the same booking, so remove first.
    _myBookings = {..._myBookings}
      ..remove(replacing?.docId)
      ..add(booking.docId);
    _storeBookings();
    save(parcel.trackingNo);
    notifyListeners();
    return booking;
  }

  Future<void> cancel(Parcel parcel, Appointment appointment) async {
    await _repository.cancel(parcel, appointment);
    _myBookings = {..._myBookings}..remove(appointment.docId);
    _storeBookings();
    notifyListeners();
  }

  void _storeBookings() {
    if (!_repository.isDemo) {
      _prefs?.setStringList(_kBookings, _myBookings.toList());
    }
  }

  // Announcements

  List<Announcement> get announcements => _posts;

  bool isUnread(Announcement post) =>
      post.postedAt.isAfter(_seenPostsAt);

  int get unreadCount => _posts.where(isUnread).length;

  void markAnnouncementsSeen() {
    if (unreadCount == 0) return;
    _seenPostsAt = _posts.first.postedAt;
    if (!_repository.isDemo) {
      _prefs?.setString(_kSeen, _seenPostsAt.toIso8601String());
    }
    notifyListeners();
  }

  T _read<T extends Enum>(String key, List<T> values, T fallback) {
    final stored = _prefs?.getString(key);
    return values.firstWhere((v) => v.name == stored, orElse: () => fallback);
  }

  Future<void> _write(String key, String value) async {
    try {
      await _prefs?.setString(key, value);
    } catch (_) {
      // Storage can be blocked in a browser. The setting still applies now.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final sub in _parcelSubs.values) {
      sub.cancel();
    }
    _postSub?.cancel();
    _events.close();
    _repository.dispose();
    super.dispose();
  }
}

/// Gives widgets the [AppState] and rebuilds them when it changes.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// For callbacks and `initState`, where rebuilding is not wanted.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
