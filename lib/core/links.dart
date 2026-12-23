/// Public links shown in Settings, and build-time switches.
abstract final class Links {
  static const version = '2.0.0';
  static const source = 'https://github.com/KamalHazriq/UKM-EziParcel-Mobile';
  static const staffSite = 'https://kamalhazriq.github.io/UKM-EziParcel-Web/';
  static const video = 'https://youtu.be/ov0ujFm-8zQ';

  /// Where this build is hosted. Set with
  /// `--dart-define=EZIPARCEL_URL=https://...` to show a QR code beside the
  /// phone on wide screens.
  static const app = String.fromEnvironment('EZIPARCEL_URL');
}

/// Off for hosts that block outside connections, where only sample data works.
const liveDataAvailable =
    bool.fromEnvironment('EZIPARCEL_LIVE', defaultValue: true);
