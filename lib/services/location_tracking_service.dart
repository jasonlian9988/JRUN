import 'package:geolocator/geolocator.dart';
import 'package:geolocator_android/geolocator_android.dart';

enum LocationAccessResult { granted, serviceDisabled, denied, deniedForever }

/// Wraps geolocator. Android only: location updates run inside a foreground
/// service (with a notification) so tracking can continue with the screen off.
class LocationTrackingService {
  /// Checks that GPS is on and asks for the location permission if needed.
  Future<LocationAccessResult> ensureAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccessResult.serviceDisabled;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return LocationAccessResult.deniedForever;
    }
    if (permission == LocationPermission.denied) {
      return LocationAccessResult.denied;
    }
    return LocationAccessResult.granted; // whileInUse or always
  }

  /// A fix roughly every 2 seconds. Cancelling the subscription stops the
  /// foreground service.
  /// With [foreground] false the stream runs without the foreground service
  /// (used only to diagnose problems in the GPS lab).
  Stream<Position> getLocationStream({bool foreground = true}) {
    final settings = AndroidSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 0,
      intervalDuration: const Duration(seconds: 2),
      foregroundNotificationConfig: foreground
          ? const ForegroundNotificationConfig(
              notificationTitle: 'JRun is tracking your run',
              notificationText: 'Tap to return to JRun.',
              enableWakeLock: true,
            )
          : null,
    );
    return Geolocator.getPositionStream(locationSettings: settings);
  }

  /// One-shot position request, used by the GPS lab diagnostics.
  Future<Position> getOnce() => Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(accuracy: LocationAccuracy.best),
      ).timeout(const Duration(seconds: 25));
}
