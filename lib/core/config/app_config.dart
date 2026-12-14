/// Compile-time 2-Flavor configuration (`testing` vs `production`).
///
/// Build commands:
/// - Testing build (default): `flutter run` or `flutter build apk --dart-define=APP_FLAVOR=testing`
/// - Production build:        `flutter build apk --release --dart-define=APP_FLAVOR=production`
class AppConfig {
  static const String flavor =
      String.fromEnvironment('APP_FLAVOR', defaultValue: 'testing');

  static bool get isTestingBuild => flavor != 'production';
  static bool get isProductionBuild => flavor == 'production';
  static String get appTitle =>
      isProductionBuild ? 'VHS — Vehicle Health' : 'VHS (Testing Build)';
}
