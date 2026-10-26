/// App-wide constants.
class AppConfig {
  AppConfig._();

  /// TODO: set this to your applicationId (android/app/build.gradle.kts).
  /// OpenStreetMap requires a User-Agent that identifies the app.
  static const userAgentPackageName = 'com.lianyewsheng.jrun';

  /// OSM public tile server. Its usage policy forbids heavy use and offline
  /// pre-downloading, so this is for a small prototype only.
  static const osmTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
}
