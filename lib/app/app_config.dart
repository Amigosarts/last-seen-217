/// Single source of truth for Dart-side app configuration.
///
/// When renaming the app, also update `android/app/src/main/res/values/strings.xml`.
abstract final class AppConfig {
  static const String appDisplayName = 'Last Seen: 2:17 AM';
  static const String osName = 'Pebble OS';
  static const int totalChapters = 6;
}
