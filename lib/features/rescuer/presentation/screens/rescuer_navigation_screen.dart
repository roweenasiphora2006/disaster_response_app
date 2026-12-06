import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/services/api_service.dart';
import '../../services/routing_service.dart';

class BuildingInfo {
  final String id;
  final String damage;
  final double area;
  final LatLng center;
  final Color color;
  final List<List<LatLng>> rings;

  const BuildingInfo({
    required this.id,
    required this.damage,
    required this.area,
    required this.center,
    required this.color,
    required this.rings,
  });
}

class RoadInfo {
  final List<LatLng> points;
  final bool isBlocked;
  final String riskLevel;
  final String roadType;

  const RoadInfo({
    required this.points,
    required this.isBlocked,
    required this.riskLevel,
    required this.roadType,
  });
}

class RescuerNavigationScreen extends StatefulWidget {
  final LatLng? victimLocation;

  const RescuerNavigationScreen({super.key, this.victimLocation});
  @override
  State<RescuerNavigationScreen> createState() =>
      _RescuerNavigationScreenState();
}

class _RescuerNavigationScreenState extends State<RescuerNavigationScreen> {
  final ApiService _apiService = ApiService();
  final RoutingService _routingService = RoutingService();

  // Demonstration points only, not actual GPS coordinates.
  static const LatLng rescuerLocation = LatLng(26.1768, 90.6212);
  static const LatLng defaultDestination = LatLng(26.1798, 90.6242);

  LatLng get destination => widget.victimLocation ?? defaultDestination;

  final MapController _mapController = MapController();

  List<RouteOption> routes = [];
  List<BuildingInfo> buildings = [];
  List<RoadInfo> roads = [];

  int selectedRouteIndex = 0;

  bool isLoading = true;
  bool isMapLoading = true;
  bool showBuildings = true;
  bool showRoutes = true;
  bool showRoads = true;

  String? routeError;
  String? mapError;

  int missionStatus = 0;

  final List<String> missionStages = [
    'Assigned',
    'Rescue in Progress',
    'Completed',
  ];

  @override
  void initState() {
    super.initState();
    loadMapData();
    loadRoutes();
  }

  Future<void> loadMapData() async {
    setState(() {
      isMapLoading = true;
      mapError = null;
    });

    try {
      final geoJson = await _apiService.getMapGeoJson();
      final features = geoJson['features'];

      if (features is! List) {
        throw Exception('GeoJSON response does not contain a features list.');
      }

      final parsedBuildings = <BuildingInfo>[];
      final parsedRoads = <RoadInfo>[];

      for (int i = 0; i < features.length; i++) {
        final feature = features[i];

        if (feature is! Map) continue;

        final properties = feature['properties'];
        final geometry = feature['geometry'];

        if (properties is! Map || geometry is! Map) continue;

        final type = properties['type']?.toString().toLowerCase();
        final geometryType = geometry['type']?.toString();
        final coordinates = geometry['coordinates'];

        if (type == 'building') {
          final building = _parseBuilding(
            properties,
            geometryType,
            coordinates,
            i,
          );

          if (building != null) {
            parsedBuildings.add(building);
          }
        } else if (type == 'road') {
          final road = _parseRoad(properties, geometryType, coordinates);

          if (road != null) {
            parsedRoads.add(road);
          }
        }
      }

      if (!mounted) return;

      setState(() {
        buildings = parsedBuildings;
        roads = parsedRoads;
        isMapLoading = false;
      });

      _mapController.move(destination, 16);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isMapLoading = false;
        mapError = e.toString();
      });
    }
  }

  BuildingInfo? _parseBuilding(
    Map properties,
    String? geometryType,
    dynamic coordinates,
    int index,
  ) {
    final rings = <List<LatLng>>[];

    try {
      if (geometryType == 'Polygon' && coordinates is List) {
        for (final ring in coordinates) {
          final points = _parseCoordinateList(ring);

          if (points.length >= 3) {
            rings.add(points);
          }
        }
      } else if (geometryType == 'MultiPolygon' && coordinates is List) {
        for (final polygon in coordinates) {
          if (polygon is! List) continue;

          for (final ring in polygon) {
            final points = _parseCoordinateList(ring);

            if (points.length >= 3) {
              rings.add(points);
            }
          }
        }
      }

      if (rings.isEmpty) return null;

      final damageClass =
          properties['damage_class']?.toString().toLowerCase() ??
          'unclassified';

      final String damage;
      final Color color;

      switch (damageClass) {
        case 'intact':
          damage = 'Intact';
          color = Colors.green;
          break;

        case 'damaged':
          damage = 'Damaged';
          color = Colors.orange;
          break;

        case 'severe':
        case 'severe_damage':
        case 'severely_damaged':
          damage = 'Severe damage';
          color = Colors.red;
          break;

        default:
          damage = 'Unclassified';
          color = Colors.blueGrey;
      }

      final allPoints = rings.expand((ring) => ring).toList();

      final latitude =
          allPoints.map((point) => point.latitude).reduce((a, b) => a + b) /
          allPoints.length;

      final longitude =
          allPoints.map((point) => point.longitude).reduce((a, b) => a + b) /
          allPoints.length;

      final areaValue = properties['area'] ?? properties['area_m2'];

      return BuildingInfo(
        id:
            properties['id']?.toString() ??
            properties['building_id']?.toString() ??
            'BUILDING-${index + 1}',
        damage: damage,
        area: areaValue is num ? areaValue.toDouble() : 0,
        center: LatLng(latitude, longitude),
        color: color,
        rings: rings,
      );
    } catch (_) {
      return null;
    }
  }

  RoadInfo? _parseRoad(
    Map properties,
    String? geometryType,
    dynamic coordinates,
  ) {
    if (geometryType != 'LineString') return null;

    final points = _parseCoordinateList(coordinates);

    if (points.length < 2) return null;

    final isBlocked = properties['is_blocked'] == true;

    final riskLevel =
        properties['risk_level']?.toString().toLowerCase() ?? 'unknown';

    return RoadInfo(
      points: points,
      isBlocked: isBlocked,
      riskLevel: riskLevel,
      roadType: properties['highway']?.toString() ?? 'Road',
    );
  }

  // GeoJSON coordinates are [longitude, latitude].
  // LatLng requires (latitude, longitude).
  List<LatLng> _parseCoordinateList(dynamic coordinates) {
    if (coordinates is! List) return [];

    final points = <LatLng>[];

    for (final coordinate in coordinates) {
      if (coordinate is! List || coordinate.length < 2) continue;

      final longitude = coordinate[0];
      final latitude = coordinate[1];

      if (longitude is! num || latitude is! num) continue;

      points.add(LatLng(latitude.toDouble(), longitude.toDouble()));
    }

    return points;
  }

  Future<void> loadRoutes() async {
    setState(() {
      isLoading = true;
      routeError = null;
    });

    try {
      final result = await _routingService.getRoutes(
        origin: rescuerLocation,
        destination: destination,
      );

      if (!mounted) return;

      setState(() {
        routes = result;
        selectedRouteIndex = 0;
        isLoading = false;
      });

      _mapController.move(destination, 16);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        routeError = e.toString();
      });
    }
  }

  void selectAlternativeRoute() {
    if (routes.length < 2) return;

    setState(() {
      selectedRouteIndex = (selectedRouteIndex + 1) % routes.length;
    });
  }

  void updateMissionStatus() {
    if (missionStatus >= missionStages.length - 1) return;

    setState(() {
      missionStatus++;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Mission status updated: ${missionStages[missionStatus]}',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void showBuildingDetails(BuildingInfo building) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'BUILDING INFORMATION',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                building.id,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.circle, color: building.color, size: 16),
                  const SizedBox(width: 9),
                  Text(
                    building.damage,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: building.color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.square_foot, color: Colors.blueGrey),
                  const SizedBox(width: 9),
                  Text(
                    building.area > 0
                        ? 'Area: ${building.area.toStringAsFixed(1)} m²'
                        : 'Area: Not provided by backend',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Building classification from backend GeoJSON.',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Widget legendItem(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget layerButton({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF123B5D) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF123B5D)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: active ? Colors.white : Colors.black87),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: active ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Polygon> get buildingPolygons {
    final polygons = <Polygon>[];

    for (final building in buildings) {
      if (building.rings.isEmpty) continue;

      polygons.add(
        Polygon(
          points: building.rings.first,
          holePointsList: building.rings.length > 1
              ? building.rings.skip(1).toList()
              : const [],
          color: building.color.withAlpha(100),
          borderColor: building.color,
          borderStrokeWidth: 1.5,
        ),
      );
    }

    return polygons;
  }

  List<Polyline> get roadPolylines {
    return roads.map((road) {
      final color = road.isBlocked || road.riskLevel == 'blocked'
          ? Colors.red
          : road.riskLevel == 'high'
          ? Colors.orange
          : Colors.blueGrey;

      return Polyline(
        points: road.points,
        color: color,
        strokeWidth: road.isBlocked ? 4 : 2.5,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final RouteOption? selectedRoute = routes.isNotEmpty
        ? routes[selectedRouteIndex]
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rescue Navigation',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              'DISASTER RESPONSE SYSTEM',
              style: TextStyle(fontSize: 9, letterSpacing: 1.5),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(initialCenter: destination, initialZoom: 16),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.disaster_response_app',
              ),

              if (showRoads && roads.isNotEmpty)
                PolylineLayer(polylines: roadPolylines),

              if (showBuildings && buildings.isNotEmpty)
                PolygonLayer(polygons: buildingPolygons),

              if (showRoutes && routes.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    for (int i = 0; i < routes.length; i++)
                      Polyline(
                        points: routes[i].points,
                        color: i == selectedRouteIndex
                            ? Colors.blue
                            : Colors.grey.withAlpha(150),
                        strokeWidth: i == selectedRouteIndex ? 6 : 3,
                      ),
                  ],
                ),

              MarkerLayer(
                markers: [
                  Marker(
                    point: rescuerLocation,
                    width: 45,
                    height: 45,
                    child: const Icon(
                      Icons.my_location,
                      color: Colors.blue,
                      size: 32,
                    ),
                  ),
                  Marker(
                    point: destination,
                    width: 45,
                    height: 45,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 42,
                    ),
                  ),
                ],
              ),

              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ],
              ),
            ],
          ),

          // Backend map data status
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Row(
                  children: [
                    Icon(
                      isMapLoading
                          ? Icons.sync
                          : mapError != null
                          ? Icons.error_outline
                          : Icons.layers,
                      color: isMapLoading
                          ? Colors.orange
                          : mapError != null
                          ? Colors.red
                          : Colors.green,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isMapLoading
                            ? 'Loading backend map data...'
                            : mapError != null
                            ? 'Unable to load backend map data'
                            : '${buildings.length} buildings • '
                                  '${roads.length} roads loaded',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh map data',
                      onPressed: isMapLoading ? null : loadMapData,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Map layer controls
          Positioned(
            top: 80,
            right: 12,
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MAP LAYERS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    layerButton(
                      icon: Icons.business,
                      label: 'Buildings',
                      active: showBuildings,
                      onTap: () {
                        setState(() {
                          showBuildings = !showBuildings;
                        });
                      },
                    ),
                    const SizedBox(height: 7),
                    layerButton(
                      icon: Icons.alt_route,
                      label: 'Roads',
                      active: showRoads,
                      onTap: () {
                        setState(() {
                          showRoads = !showRoads;
                        });
                      },
                    ),
                    const SizedBox(height: 7),
                    layerButton(
                      icon: Icons.route,
                      label: 'Routes',
                      active: showRoutes,
                      onTap: () {
                        setState(() {
                          showRoutes = !showRoutes;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Map legend
          Positioned(
            left: 12,
            top: 80,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'LEGEND',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 7),
                    legendItem(Colors.green, 'Intact'),
                    legendItem(Colors.orange, 'Damaged'),
                    legendItem(Colors.blueGrey, 'Unclassified'),
                    legendItem(Colors.red, 'Blocked road'),
                    legendItem(Colors.blue, 'Selected route'),
                    legendItem(Colors.grey, 'Other route'),
                  ],
                ),
              ),
            ),
          ),

          // Map error message
          if (mapError != null)
            Positioned(
              left: 12,
              right: 12,
              top: 230,
              child: Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Map data error: $mapError',
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ),
            ),

          // Collapsible rescue mission panel
          Positioned.fill(
            child: DraggableScrollableSheet(
              initialChildSize: 0.20,
              minChildSize: 0.17,
              maxChildSize: 0.68,
              snap: true,
              snapSizes: const [0.20, 0.68],
              builder: (context, scrollController) {
                return Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(22),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 12,
                        offset: Offset(0, -3),
                      ),
                    ],
                  ),
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                    children: [
                      // Drag handle
                      Center(
                        child: Container(
                          width: 42,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade400,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'ACTIVE RESCUE MISSION',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 10),

                      const Row(
                        children: [
                          Icon(Icons.location_on, color: Colors.red),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Goalpara Demonstration Area',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 5),

                      const Text(
                        'Rescuer and destination markers are demonstration points.',
                        style: TextStyle(fontSize: 10, color: Colors.grey),
                      ),

                      const SizedBox(height: 14),

                      Text(
                        'MISSION STATUS: '
                        '${missionStages[missionStatus].toUpperCase()}',
                        style: TextStyle(
                          color: missionStatus == 2
                              ? Colors.green
                              : const Color(0xFF123B5D),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Mission progress
                      Row(
                        children: List.generate(
                          missionStages.length,
                          (index) => Expanded(
                            child: Container(
                              margin: const EdgeInsets.only(right: 4),
                              height: 6,
                              decoration: BoxDecoration(
                                color: index <= missionStatus
                                    ? Colors.green
                                    : Colors.grey.shade300,
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Route details
                      if (isLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (routeError != null)
                        Text(
                          routeError!,
                          style: const TextStyle(color: Colors.red),
                        )
                      else if (selectedRoute != null)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${selectedRoute.distanceKm.toStringAsFixed(2)} km',
                                  style: const TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Text(
                                  'OSRM road distance',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${selectedRoute.durationMinutes.toStringAsFixed(0)} min',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Text(
                                  'Estimated travel time',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                      const SizedBox(height: 16),

                      // Start rescue / complete mission
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: missionStatus == 2
                              ? null
                              : updateMissionStatus,
                          icon: Icon(
                            missionStatus == 2
                                ? Icons.check_circle
                                : Icons.play_arrow,
                          ),
                          label: Text(
                            missionStatus == 0
                                ? 'Start Rescue'
                                : missionStatus == 1
                                ? 'Mark Mission Completed'
                                : 'Mission Completed',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF123B5D),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Alternative route
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: isLoading
                              ? null
                              : routeError != null
                              ? loadRoutes
                              : routes.length < 2
                              ? null
                              : selectAlternativeRoute,
                          icon: const Icon(Icons.alt_route),
                          label: Text(
                            routeError != null
                                ? 'Retry Route'
                                : 'View Alternative Route',
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Center(
                        child: Text(
                          'BACKEND GEOJSON • OSRM DEMONSTRATION ROUTE',
                          style: TextStyle(fontSize: 9, color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
