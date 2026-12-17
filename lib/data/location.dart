import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';

import 'models.dart';

/// Reads the phone's GPS once, at the moment of a punch.
///
/// A punch is only saved when this returns a real position: Time In and
/// Time Out require location (the Firestore rules enforce it too).
class LocationService {
  static Future<PunchMark> currentMark() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return _fail(LocationProblem.servicesOff);
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied) {
        return _fail(LocationProblem.denied);
      }
      if (perm == LocationPermission.deniedForever) {
        return _fail(LocationProblem.blocked);
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return PunchMark(
        ok: true,
        lat: p.latitude,
        lng: p.longitude,
        acc: p.accuracy.round(),
      );
    } catch (_) {
      return _fail(LocationProblem.notFound);
    }
  }

  static PunchMark _fail(LocationProblem p) =>
      PunchMark(ok: false, msg: message(p), problem: p);

  static String message(LocationProblem p) => switch (p) {
    LocationProblem.servicesOff => 'Your phone\'s Location is turned off.',
    LocationProblem.denied => 'Tkeeping was not allowed to use your location.',
    LocationProblem.blocked =>
      'Location access for Tkeeping is turned off in Settings.',
    LocationProblem.notFound => 'Your location could not be found. Move near a window or outside and try again.',
  };

  /// Step-by-step help for turning location on.
  static String howToFix(LocationProblem p) {
    if (kIsWeb) {
      return 'On iPhone: Settings → Privacy & Security → Location Services → turn it on, '
          'then scroll to Safari Websites → While Using the App. Reload Tkeeping and try again.';
    }
    return switch (p) {
      LocationProblem.servicesOff =>
        'Turn on Location in your phone\'s quick settings, then try again.',
      LocationProblem.denied =>
        'Tap the button again and choose "While using the app" when asked.',
      LocationProblem.blocked => 'Open Settings → Permissions → Location → "Allow only while using the app".',
      LocationProblem.notFound =>
        'Make sure Location is on and GPS has a clear view of the sky.',
    };
  }

  /// Opens the right settings screen (not available on the web).
  static Future<void> openSettingsFor(LocationProblem p) async {
    if (kIsWeb) return;
    if (p == LocationProblem.servicesOff || p == LocationProblem.notFound) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }
}
