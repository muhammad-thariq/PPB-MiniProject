import 'package:geolocator/geolocator.dart';

class LocationService {
  /// Requests permission and fetches the current GPS position.
  static Future<Position> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // 1. Check if GPS is turned on in the phone settings
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled. Please turn on GPS.');
    }

    // 2. Check app permissions
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied. Please enable them in settings.');
    }

    // 3. Get the actual location
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high, // High accuracy for attendance tracking
    );
  }
}