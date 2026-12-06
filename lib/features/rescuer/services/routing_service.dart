import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RouteOption {
  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;

  const RouteOption({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
  });

  double get distanceKm => distanceMeters / 1000;

  double get durationMinutes => durationSeconds / 60;
}

class RoutingService {
  static const String _baseUrl =
      'https://router.project-osrm.org/route/v1/driving';

  Future<List<RouteOption>> getRoutes({
    required LatLng origin,
    required LatLng destination,
  }) async {
    // OSRM expects longitude first, then latitude.
    final coordinates =
        '${origin.longitude},${origin.latitude};'
        '${destination.longitude},${destination.latitude}';

    final uri = Uri.parse('$_baseUrl/$coordinates').replace(
      queryParameters: {
        'alternatives': 'true',
        'overview': 'full',
        'geometries': 'geojson',
        'steps': 'false',
      },
    );

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        throw Exception('Routing server error: ${response.statusCode}');
      }

      final data = jsonDecode(response.body);

      if (data['code'] != 'Ok') {
        throw Exception(data['message'] ?? 'No route found.');
      }

      final List routes = data['routes'];

      return routes.map((route) {
        final coordinates = route['geometry']['coordinates'] as List;

        final points = coordinates.map((coordinate) {
          final longitude = (coordinate[0] as num).toDouble();

          final latitude = (coordinate[1] as num).toDouble();

          return LatLng(latitude, longitude);
        }).toList();

        return RouteOption(
          points: points,
          distanceMeters: (route['distance'] as num).toDouble(),
          durationSeconds: (route['duration'] as num).toDouble(),
        );
      }).toList();
    } catch (e) {
      throw Exception('Unable to calculate route: $e');
    }
  }
}
