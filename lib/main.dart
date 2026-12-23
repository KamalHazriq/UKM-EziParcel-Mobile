import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/app_state.dart';
import 'core/firestore_repository.dart';
import 'core/links.dart';
import 'core/parcel_repository.dart';
import 'firebase_options.dart';

/// The web link opens on sample data so anyone can try it safely. The phone app
/// opens on the real database. Either can be changed in Settings.
const _defaultSource =
    kIsWeb || !liveDataAvailable ? DataSource.demo : DataSource.live;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();

  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (_) {
    // Some browsers block storage. Settings then last until the page closes.
  }

  final state = AppState(
    prefs: prefs,
    openLive: _openFirestore,
    defaultSource: _defaultSource,
  );
  if (liveDataAvailable) await state.restoreSource();
  runApp(EziParcelApp(state: state));
}

Future<ParcelRepository> _openFirestore() async {
  // The staff website is on the same address, and browsers share a Firebase
  // sign-in between pages there. A separate name keeps the student's anonymous
  // account from signing staff out.
  const name = kIsWeb ? 'pelajar' : null;
  final open = Firebase.apps.isNotEmpty;
  final app = open
      ? Firebase.apps.first
      : await Firebase.initializeApp(
          name: name, options: DefaultFirebaseOptions.currentPlatform);
  final firestore = FirebaseFirestore.instanceFor(app: app);
  if (!open) firestore.settings = const Settings(persistenceEnabled: true);
  return FirestoreRepository(firestore: firestore);
}
