import 'package:geolocator/geolocator.dart';

import 'models.dart';

/// Reads the phone's GPS once, at the moment of a punch.
/// Never throws: when location can't be read, the punch is still saved
/// with a note saying why.
class LocationService {
  static Future<PunchMark> currentMark() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const PunchMark(
          ok: false,
          msg: 'Location services are turned off',
        );
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied) {
        return const PunchMark(ok: false, msg: 'Location permission denied');
      }
      if (perm == LocationPermission.deniedForever) {
        return const PunchMark(
          ok: false,
          msg: 'Location permission blocked in Settings',
        );
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return PunchMark(
        ok: true,
        lat: p.latitude,
        lng: p.longitude,
        acc: p.accuracy.round(),
      );
    } catch (_) {
      return const PunchMark(ok: false, msg: 'Location could not be found');
    }
  }
}
