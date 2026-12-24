import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// A delivery spot: the map point plus the readable address for it.
class DeliveryLocation {
  final LatLng point;
  final String street;
  final String city;

  const DeliveryLocation({required this.point, this.street = '', this.city = ''});

  /// Reads the map saved in Firestore. Returns null if nothing is saved.
  static DeliveryLocation? fromMap(Object? data) {
    if (data is! Map) return null;
    final lat = data['lat'];
    final lng = data['lng'];
    if (lat is! num || lng is! num) return null;
    return DeliveryLocation(
      point: LatLng(lat.toDouble(), lng.toDouble()),
      street: data['street']?.toString() ?? '',
      city: data['city']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'lat': point.latitude,
        'lng': point.longitude,
        'street': street,
        'city': city,
      };
}

class LocationService {
  /// Asks for permission and returns the phone's current position.
  /// Throws a String message that can be shown to the user.
  static Future<LatLng> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw 'Please turn on location (GPS)';
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw 'Location permission denied';
    }
    if (permission == LocationPermission.deniedForever) {
      throw 'Allow location for this app in phone settings';
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } catch (_) {
      throw 'Could not get your location, try again or tap on the map';
    }
  }

  /// Turns a map point into street and city using OpenStreetMap (Nominatim).
  /// If it fails, the point is still returned so the user can type the address.
  static Future<DeliveryLocation> addressFor(LatLng point) async {
    try {
      final url = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': '${point.latitude}',
        'lon': '${point.longitude}',
        'accept-language': 'en',
      });
      final response = await http.get(url, headers: {
        'User-Agent': 'ShopEase/1.0 (com.example.assignment1)',
      }).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return DeliveryLocation(point: point);

      final body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final a = (body['address'] as Map<String, dynamic>?) ?? {};
      final street = [a['house_number'], a['road'], a['neighbourhood'], a['suburb']]
          .whereType<String>()
          .join(', ');
      final city = a['city'] ?? a['town'] ?? a['village'] ?? a['county'] ?? '';
      return DeliveryLocation(
        point: point,
        street: street.isNotEmpty ? street : body['display_name']?.toString() ?? '',
        city: city.toString(),
      );
    } catch (_) {
      return DeliveryLocation(point: point);
    }
  }
}
