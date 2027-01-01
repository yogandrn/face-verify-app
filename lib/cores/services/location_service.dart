import 'package:geolocator/geolocator.dart';

import '../configs/app_constants.dart';

class LocationException implements Exception {
  const LocationException(this.message);
  final String message;
  @override
  String toString() => message;
}

class LocationService {
  Future<Position> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException('Layanan lokasi mati');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const LocationException('Izin lokasi ditolak');
    }
    if (await Geolocator.getLocationAccuracy() ==
        LocationAccuracyStatus.reduced) {
      throw const LocationException('Aktifkan lokasi presisi di pengaturan');
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    if (position.isMocked) {
      throw const LocationException('Lokasi palsu terdeteksi');
    }
    return position;
  }

  double distanceFromOffice(Position p) => Geolocator.distanceBetween(
    p.latitude,
    p.longitude,
    AppConstants.officeLatitude,
    AppConstants.officeLongitude,
  );

  bool isInsideOffice(double meters) =>
      meters <= AppConstants.officeRadiusMeters;
}
