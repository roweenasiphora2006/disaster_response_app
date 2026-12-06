import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class ApiService {
  // Change this when running on an emulator or physical device.
  static const String _baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://172.17.10.240:8000',
  );

  static const Duration _timeout = Duration(seconds: 60);

  Uri _buildUri(String path, [Map<String, String>? query]) {
    return Uri.parse('$_baseUrl$path').replace(queryParameters: query);
  }

  // Common GET request handler
  Future<dynamic> _get(String path, {Map<String, String>? query}) async {
    try {
      final response = await http
          .get(_buildUri(path, query), headers: {'Accept': 'application/json'})
          .timeout(_timeout);

      return _handleResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('GET request failed: $e');
    }
  }

  // Common POST request handler
  Future<dynamic> _post(String path, Map<String, dynamic> body) async {
    try {
      final response = await http
          .post(
            _buildUri(path),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);

      return _handleResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('POST request failed: $e');
    }
  }

  // Handle backend responses and errors
  dynamic _handleResponse(http.Response response) {
    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = response.body;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data is Map
          ? data['detail']?.toString() ?? 'Unknown backend error'
          : data.toString();

      throw ApiException(message, statusCode: response.statusCode);
    }

    return data;
  }

  // 1. Administrator dashboard statistics
  Future<Map<String, dynamic>> getDashboardStats() async {
    final data = await _get('/api/v1/dashboard/stats');
    return Map<String, dynamic>.from(data);
  }

  // 2. Disaster assessment requests
  Future<List<Map<String, dynamic>>> getAssessments() async {
    final data = await _get('/api/v1/assessments');

    return List<Map<String, dynamic>>.from(
      (data as List).map((item) => Map<String, dynamic>.from(item)),
    );
  }

  // 3. Priority rescue mission
  Future<Map<String, dynamic>> getPriorityMission() async {
    final data = await _get('/api/v1/missions/priority');
    return Map<String, dynamic>.from(data);
  }

  // 4. Building damage and road GeoJSON
  Future<Map<String, dynamic>> getMapGeoJson() async {
    final data = await _get('/api/v1/map/geojson');
    return Map<String, dynamic>.from(data);
  }

  // 5. Enriched GIS analytics
  Future<Map<String, dynamic>> getEnrichedMap({
    double debrisRadius = 30,
    double debrisThreshold = 0.25,
    double gridCellSize = 100,
  }) async {
    final data = await _get(
      '/api/v1/analytics/enriched-map',
      query: {
        'debris_base_radius_m': debrisRadius.toString(),
        'debris_probability_threshold': debrisThreshold.toString(),
        'grid_cell_size_m': gridCellSize.toString(),
      },
    );

    return Map<String, dynamic>.from(data);
  }

  // 6. Disaster-aware route calculation
  Future<Map<String, dynamic>> calculateRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    final data = await _post('/api/v1/routing/calculate', {
      'origin': [origin.latitude, origin.longitude],
      'destination': [destination.latitude, destination.longitude],
    });

    return Map<String, dynamic>.from(data);
  }

  // 7. SOS mission dispatch
  Future<Map<String, dynamic>> dispatchSosMission({
    required LatLng victimLocation,
    required LatLng responderBase,
  }) async {
    final data = await _post('/api/v1/missions/sos-dispatch', {
      'victim_location': [victimLocation.latitude, victimLocation.longitude],
      'responder_base': [responderBase.latitude, responderBase.longitude],
    });

    return Map<String, dynamic>.from(data);
  }

  // 8. Fetch incoming SOS requests for the rescuer
  Future<List<Map<String, dynamic>>> getRescuerSosRequests({
    required String rescuerId,
  }) async {
    final data = await _get('/api/v1/rescuers/$rescuerId/sos-requests');

    return List<Map<String, dynamic>>.from(
      (data['requests'] as List).map((item) => Map<String, dynamic>.from(item)),
    );
  }

  // 9. Accept an incoming SOS request
  Future<Map<String, dynamic>> acceptSosRequest({
    required String requestId,
    required String rescuerId,
  }) async {
    final data = await _post('/api/v1/sos-requests/$requestId/accept', {
      'rescuer_id': rescuerId,
    });

    return Map<String, dynamic>.from(data);
  }

  // 10. Fetch available demo rescuers
  Future<List<Map<String, dynamic>>> getRescuers() async {
    final data = await _get('/api/v1/rescuers');

    return List<Map<String, dynamic>>.from(
      (data['rescuers'] as List).map((item) => Map<String, dynamic>.from(item)),
    );
  }
}

// Custom API exception
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() {
    if (statusCode != null) {
      return 'API Error ($statusCode): $message';
    }

    return 'API Error: $message';
  }
}
