import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'app_state.dart';
import 'models.dart';

/// Every sentence in the new design, in Malay and English.
///
/// The original design keeps its own Malay text in `lib/classic`.
class Strings {
  const Strings(this.en);

  factory Strings.of(BuildContext context) =>
      Strings(AppScope.of(context).isEnglish);

  final bool en;

  String _(String ms, String english) => en ? english : ms;
  String get _lang => en ? 'en' : 'ms';

  // Navigation
  String get tabParcels => _('Bungkusan', 'Parcels');
  String get tabCounter => _('Kaunter', 'Counter');
  String get tabNews => _('Pengumuman', 'News');
  String get tabSettings => _('Tetapan', 'Settings');
  String get back => _('Kembali', 'Back');
  String get close => _('Tutup', 'Close');

  // Home
  String get homeQuestion =>
      _('Bungkusan dah sampai?', 'Has your parcel arrived?');
  String get trackingLabel => _('Nombor pengesanan', 'Tracking number');
  String get trackingExample =>
      _('Contoh: SPXMY01234', 'Example: SPXMY01234');
  String get trackingEmpty => _('Masukkan nombor pengesanan dahulu.',
      'Enter a tracking number first.');
  String get check => _('Semak', 'Check');
  String get paste => _('Tampal', 'Paste');
  String get myParcels => _('Bungkusan saya', 'My parcels');
  String get noSavedTitle => _('Belum ada bungkusan', 'No parcels yet');
  String get noSavedBody => _(
      'Semak nombor pengesanan di atas. Bungkusan yang dijumpai akan disimpan '
          'di sini.',
      'Check a tracking number above. Parcels you find are kept here.');
  String notRecorded(String number) =>
      _('$number belum direkod', '$number is not recorded yet');
  String get notRecordedBody => _(
      'Kaunter merekod bungkusan selepas kurier menghantarnya. Pantau nombor '
          'ini dan ia akan bertukar kuning di sini bila sampai.',
      'The counter records parcels after the courier drops them off. Watch '
          'this number and it turns yellow here when it arrives.');
  String get watch => _('Pantau nombor ini', 'Watch this number');
  String get watching => _('Belum sampai', 'Not here yet');
  String get stopWatching => _('Berhenti pantau', 'Stop watching');
  String get latestNews => _('Pengumuman terkini', 'Latest news');
  String get tryDemoNumber => _('Data contoh. Cuba', 'Sample data. Try');

  // Parcel
  String phase(ParcelPhase phase) => switch (phase) {
        ParcelPhase.ready => _('Sedia diambil', 'Ready to collect'),
        ParcelPhase.booked => _('Janji temu hari ini', 'Booked for today'),
        ParcelPhase.collected => _('Sudah diambil', 'Collected'),
      };
  String get stepRecorded => _('Direkod', 'Recorded');
  String get stepBooked => _('Janji temu', 'Booked');
  String get stepCollected => _('Diambil', 'Collected');
  String get trackingShort => _('No. pengesanan', 'Tracking no.');
  String get recipient => _('Nama', 'Name');
  String get shelf => _('Lokasi', 'Location');
  String get recorded => _('Direkod', 'Recorded');
  String get staff => _('Direkod oleh', 'Recorded by');
  String get collector => _('Diambil oleh', 'Collected by');
  String get copy => _('Salin', 'Copy');
  String get copied => _('Nombor disalin', 'Number copied');
  String get savedToList => _('Disimpan', 'Saved');
  String get saveToList => _('Simpan dalam senarai', 'Save to my parcels');
  String get removeFromList => _('Buang dari senarai', 'Remove from my parcels');
  String get removed => _('Dibuang dari senarai', 'Removed from my parcels');
  String get undo => _('Batalkan', 'Undo');
  String get chooseTime => _('Pilih masa ambil', 'Choose a time');
  String get changeTime => _('Tukar masa', 'Change time');
  String get showAtCounter => _('Tunjuk di kaunter', 'Show at the counter');
  String get cancelBooking => _('Batal janji temu', 'Cancel booking');
  String get keepBooking => _('Kekalkan', 'Keep it');
  String cancelQuestion(String time) =>
      _('Batal janji temu $time?', 'Cancel your $time booking?');
  String get cancelBody => _(
      'Slot ini akan dibuka kepada pelajar lain. Anda boleh tempah masa baharu '
          'selepas itu.',
      'The slot opens up for other students. You can book a new time '
          'afterwards.');
  String get cancelled => _('Janji temu dibatalkan', 'Booking cancelled');
  String get bookedElsewhere => _(
      'Janji temu ini dibuat dari peranti lain, jadi hanya peranti itu boleh '
          'menukar atau membatalkannya.',
      'This was booked on another device, so only that device can change or '
          'cancel it.');
  String get missedBooking => _(
      'Janji temu sebelum ini sudah tamat. Pilih masa baharu untuk hari ini.',
      'Your earlier booking has expired. Choose a new time for today.');
  String get sayThis =>
      _('Sebut ID ini di kaunter', 'Say this ID at the counter');
  String get photoOf => _('Gambar bungkusan', 'Photo of the parcel');
  String get noPhoto => _('Gambar tidak dapat dibuka', 'Photo unavailable');
  String get parcelGone => _('Rekod bungkusan ini sudah tiada.',
      'This parcel is no longer on record.');

  // Booking
  String get morning => _('Pagi', 'Morning');
  String get midday => _('Tengah hari', 'Midday');
  String get afternoon => _('Petang', 'Afternoon');
  String get evening => _('Malam', 'Evening');
  String free(int count) => _('$count kosong', '$count free');
  String get full => _('Penuh', 'Full');
  String get whoCollects => _('Siapa yang ambil?', 'Who is collecting?');
  String get myself => _('Saya sendiri', 'I am');
  String get someoneElse => _('Wakil saya', 'Someone else');
  String get collectorName => _('Nama wakil', 'Their name');
  String get collectorHint => _(
      'Mesti sama dengan nama pada kad matrik mereka.',
      'It must match their student card.');
  String get collectorMissing =>
      _('Masukkan nama wakil.', 'Enter their name.');
  String bookAt(String time) => _('Tempah $time', 'Book $time');
  String moveTo(String time) => _('Tukar ke $time', 'Move to $time');
  String get saveChanges => _('Simpan perubahan', 'Save changes');
  String get yourTime => _('Masa anda', 'Your time');
  String get pickATime => _('Pilih masa dahulu', 'Pick a time first');
  String booked(String time) =>
      _('Janji temu $time ditempah', '$time is booked for you');
  String get noSlotsTitle =>
      _('Tiada slot untuk hari ini', 'No slots left today');
  String get noSlotsBody => _(
      'Slot dibuka apabila staf menetapkan waktu kaunter pada pagi hari. Semak '
          'semula esok, atau datang terus semasa kaunter dibuka.',
      'Slots open when staff set the counter hours each morning. Check again '
          'tomorrow, or walk in while the counter is open.');
  String problem(BookingProblem problem) => switch (problem) {
        BookingProblem.slotTaken => _(
            'Slot itu baru diambil orang lain. Pilih masa lain.',
            'Someone just took that slot. Pick another time.'),
        BookingProblem.parcelUnavailable => _(
            'Bungkusan ini sudah ditempah atau diambil. Semak statusnya.',
            'This parcel is already booked or collected. Check its status.'),
        BookingProblem.offline => _(
            'Tiada sambungan internet. Sambung semula dan cuba lagi.',
            'No internet connection. Reconnect and try again.'),
        BookingProblem.denied => _(
            'Pangkalan data tidak membenarkan perubahan ini. Hubungi kaunter.',
            'The database did not allow this change. Contact the counter.'),
        BookingProblem.unknown => _(
            'Perubahan tidak disimpan. Cuba lagi sebentar lagi.',
            'The change was not saved. Try again shortly.'),
      };

  // Counter
  String get counterOpen => _('Buka', 'Open');
  String get counterClosed => _('Tutup', 'Closed');
  String get counterUnknown => _('Belum pasti', 'Not posted');
  String closesIn(String time, String left) =>
      _('Tutup $time, lagi $left', 'Closes $time, in $left');
  String opensIn(String time, String left) =>
      _('Buka $time, lagi $left', 'Opens $time, in $left');
  String closedSince(String time) =>
      _('Kaunter ditutup sejak $time', 'The counter closed at $time');
  String get noHoursToday => _('Staf belum menetapkan waktu untuk hari ini',
      'Staff have not posted hours for today');
  String get hoursToday => _('Waktu hari ini', 'Today');
  String get lastPosted => _('Waktu terakhir ditetapkan', 'Last posted hours');
  String get hours => _('Waktu', 'Hours');
  String get date => _('Tarikh', 'Date');
  String get updated => _('Dikemas kini', 'Updated');
  String until(String from, String to) =>
      '${_whole(from)} ${_('hingga', 'to')} ${_whole(to)}';
  String get quietTimes => _('Bila paling lapang?', 'When is it quietest?');
  String get quietTimesBody => _('Tempat kosong yang tinggal bagi setiap jam.',
      'Places left in each hour.');
  String get howItWorks => _('Cara ambil bungkusan', 'How to collect');
  List<(String, String)> get steps => [
        (
          _('Semak nombor pengesanan', 'Check your tracking number'),
          _('Kad kuning bermaksud bungkusan sudah sedia di kaunter.',
              'A yellow slip means it is waiting at the counter.'),
        ),
        (
          _('Tempah masa', 'Book a time'),
          _('Setiap slot 15 minit ada tempat terhad, jadi anda tidak perlu '
                  'beratur lama.',
              'Each 15 minute slot has limited places, so queues stay short.'),
        ),
        (
          _('Sebut ID bungkusan', 'Say your parcel ID'),
          _('Staf mencari bungkusan ikut ID, contohnya B0142.',
              'Staff find parcels by ID, for example B0142.'),
        ),
      ];

  // News
  String get noNewsTitle => _('Tiada pengumuman', 'No news');
  String get noNewsBody => _('Makluman daripada staf kaunter akan muncul di sini.',
      'Notices from counter staff appear here.');
  String get unread => _('Belum dibaca', 'Unread');

  // Settings
  String get designTitle => _('Rekaan', 'Design');
  String get designBody => _(
      'Tukar antara rekaan baharu dan versi asal FYP 2024 bila-bila masa.',
      'Switch between the new design and the original 2024 version any time.');
  String get designNew => _('Baharu', 'New');
  String get designOriginal => _('Asal', 'Original');
  String get language => _('Bahasa', 'Language');
  String get appearance => _('Paparan', 'Appearance');
  String get themeSystem => _('Automatik', 'Automatic');
  String get themeLight => _('Cerah', 'Light');
  String get themeDark => _('Gelap', 'Dark');
  String get dataTitle => _('Data', 'Data');
  String get dataDemo => _('Contoh', 'Sample');
  String get dataLive => _('Sebenar', 'Live');
  String get dataDemoBody => _(
      'Data contoh dalam peranti ini sahaja. Jam bermula 10:12 pagi supaya '
          'kaunter sentiasa buka.',
      'Sample data on this device only. The clock starts at 10:12 am so the '
          'counter is always open.');
  String get dataLiveBody => _(
      'Disambung ke pangkalan data yang sama dengan laman web staf. Tempahan '
          'di sini adalah benar.',
      'Connected to the same database as the staff website. Bookings here are '
          'real.');
  String get dataFailed => _(
      'Pangkalan data sebenar tidak dapat dibuka. Data contoh dipaparkan.',
      'The live database could not be opened. Showing sample data.');
  String get resetDemo => _('Mula semula data contoh', 'Reset sample data');
  String get demoReset => _('Data contoh dimulakan semula', 'Sample data reset');
  String get about => _('Tentang', 'About');
  String get aboutBody => _(
      'Projek tahun akhir di UKM: sistem bungkusan kampus dengan aplikasi '
          'pelajar ini dan laman web untuk staf.',
      'A final year project at UKM: a campus parcel system with this student '
          'app and a website for staff.');
  String get sourceCode => _('Kod sumber', 'Source code');
  String get video => _('Video demo', 'Demo video');
  String get staffSite => _('Laman web staf', 'Staff website');
  String get version => _('Versi', 'Version');

  // Events
  String arrived(String id) => _('$id sudah sampai', '$id has arrived');
  String collectedEvent(String id) =>
      _('$id sudah diambil', '$id has been collected');
  String get view => _('Lihat', 'View');

  // Errors
  String get loadFailed => _('Maklumat tidak dapat dimuatkan',
      'This could not be loaded');
  String get loadFailedBody => _('Semak sambungan internet, kemudian cuba lagi.',
      'Check your internet connection, then try again.');
  String get retry => _('Cuba lagi', 'Try again');

  // Desktop stage
  String get stageBody => _(
      'Aplikasi pelajar untuk menyemak bungkusan dan menempah masa ambil. Cuba '
          'terus pada telefon di sebelah.',
      'The student app for checking parcels and booking a collection time. '
          'Try it on the phone here.');
  String get stageStaff => _('Jadi staf kaunter', 'Play the counter staff');
  String get stageStaffBody => _(
      'Dalam sistem sebenar, ini dibuat di laman web staf. Telefon bertindak '
          'balas serta-merta.',
      'In the real system this happens on the staff website. The phone reacts '
          'straight away.');
  String get staffRecord => _('Rekod bungkusan baharu', 'Record a new parcel');
  String get staffHandOver => _('Serah bungkusan', 'Hand over a parcel');
  String get staffClose => _('Tutup kaunter', 'Close the counter');
  String get staffOpen => _('Buka kaunter', 'Open the counter');
  String get staffAnnounce => _('Hantar pengumuman', 'Post an announcement');
  String get nothingBooked => _(
      'Tiada janji temu. Tempah satu dahulu.', 'Nothing booked. Book one first.');
  String get openOnPhone => _('Buka di telefon anda', 'Open it on your phone');

  // Dates and times

  /// `11:30 pagi` / `11:30 am`
  String time(DateTime time) {
    final clock = DateFormat('h:mm', 'en_US').format(time);
    if (en) return '$clock ${time.hour < 12 ? 'am' : 'pm'}';
    return '$clock ${switch (time.hour) {
      < 12 => 'pagi',
      < 14 => 'tengah hari',
      < 19 => 'petang',
      _ => 'malam',
    }}';
  }

  String dayName(DateTime day) =>
      '${DateFormat('EEEE', _lang).format(day)}, '
      '${_whole(DateFormat('d MMMM y', _lang).format(day))}';

  /// Keeps words on one line, so a date or a time never breaks in the middle.
  static String _whole(String words) => words.replaceAll(' ', '\u00A0');

  /// `Hari ini`, `Semalam`, `4 hari lepas`, then the date.
  String relativeDay(DateTime day, DateTime now) {
    final days = DateTime(now.year, now.month, now.day)
        .difference(DateTime(day.year, day.month, day.day))
        .inHours ~/
        24;
    if (days <= 0) return _('Hari ini', 'Today');
    if (days == 1) return _('Semalam', 'Yesterday');
    if (days < 7) return _('$days hari lepas', '$days days ago');
    return DateFormat('d MMMM y', _lang).format(day);
  }

  String dayAndTime(DateTime day, DateTime now) =>
      '${relativeDay(day, now)}, ${time(day)}';

  /// `1 jam 18 minit` / `1 h 18 min`
  String span(Duration duration) {
    final minutes = (duration.inSeconds / 60).ceil();
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return [
      if (h > 0) _('$h jam', '$h h'),
      if (m > 0 || h == 0) _('$m minit', '$m min'),
    ].join(' ');
  }

  String bookingCountdown(DateTime at, DateTime now) {
    final left = at.difference(now);
    if (left.inSeconds > 0) return _('lagi ${span(left)}', 'in ${span(left)}');
    if (left.inMinutes > -15) return _('sekarang', 'now');
    return _('masa sudah lepas', 'time has passed');
  }
}
