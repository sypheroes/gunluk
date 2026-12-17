import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationResult {
  final String? place;
  final double? lat;
  final double? lng;
  final String? error;
  const LocationResult({this.place, this.lat, this.lng, this.error});

  bool get ok => error == null && lat != null && lng != null;
}

class LocationService {
  LocationService._();

  static Future<LocationResult> fetch() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        return const LocationResult(
            error: 'Konum servisi kapalı. Telefonun konumunu aç.');
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return const LocationResult(
            error: 'Konum izni verilmedi. Ayarlardan izin verebilirsin.');
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );

      String? name;
      try {
        final marks = await placemarkFromCoordinates(
          pos.latitude,
          pos.longitude,
        );
        if (marks.isNotEmpty) name = _buildName(marks.first);
      } catch (_) {
        name = null;
      }
      return LocationResult(
        place: name,
        lat: pos.latitude,
        lng: pos.longitude,
      );
    } catch (_) {
      return const LocationResult(error: 'Konum alınamadı. Tekrar dene.');
    }
  }

  static String? _buildName(Placemark m) {
    final parts = <String>[];
    void add(String? s) {
      final v = s?.trim() ?? '';
      if (v.isEmpty) return;
      // "41" gibi sadece sayı olan ya da artı kodlu adları atla.
      if (RegExp(r'^[0-9\s\-/]+$').hasMatch(v)) return;
      if (v.contains('+') && !v.contains(' ')) return;
      if (parts.any((e) => e.toLowerCase() == v.toLowerCase())) return;
      parts.add(v);
    }

    add(m.name);
    add(m.subLocality);
    add(m.locality);
    if (parts.isEmpty) return null;
    return parts.take(2).join(', ');
  }
}
