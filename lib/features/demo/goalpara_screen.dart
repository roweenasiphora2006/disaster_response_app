import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'first_aid.dart';

typedef Json = Map<String, dynamic>;

const apiBase = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8000',
);

class GoalparaScreen extends StatefulWidget {
  const GoalparaScreen({super.key, required this.rescuer, this.authToken});
  final bool rescuer;
  final String? authToken;

  @override
  State<GoalparaScreen> createState() => _GoalparaScreenState();
}

class _GoalparaScreenState extends State<GoalparaScreen> {
  final controller = MapController();
  final client = http.Client();
  Json? data;
  Json? mission;
  Json? victimContact;
  Timer? ticker;
  String? error;
  bool satellite = false;
  bool refreshing = false;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    refresh();
    ticker = Timer.periodic(
      const Duration(milliseconds: 700),
      (_) => refresh(),
    );
  }

  @override
  void dispose() {
    ticker?.cancel();
    client.close();
    controller.dispose();
    super.dispose();
  }

  Future<Json> request(String path, [Json? body]) async {
    final uri = Uri.parse('$apiBase/demo/$path');
    final response =
        await (body == null
                ? client.get(uri)
                : client.post(
                    uri,
                    headers: {
                      'Content-Type': 'application/json',
                      if (path == 'sos' && widget.authToken != null)
                        'Authorization': 'Bearer ${widget.authToken}',
                    },
                    body: jsonEncode(body),
                  ))
            .timeout(const Duration(seconds: 5));
    final result = jsonDecode(response.body) as Json;
    if (response.statusCode >= 400) throw Exception(result['error']);
    return result;
  }

  Future<void> refresh() async {
    if (refreshing || busy) return;
    refreshing = true;
    try {
      final map = data ?? await request('map');
      final state = await request('state');
      final contactResult = await request('contact');
      if (mounted && !busy)
        setState(() {
          data = map;
          mission = state['mission'] as Json?;
          victimContact = contactResult['contact'] as Json?;
          error = null;
        });
    } catch (e) {
      if (mounted)
        setState(() => error = 'Cannot connect to demo backend. Retrying...');
    } finally {
      refreshing = false;
    }
  }

  Future<void> action(String name) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final result = await request(name, {
        if (mission != null) 'id': mission!['id'],
      });
      if (mounted)
        setState(() {
          mission = result['mission'] as Json?;
          error = null;
        });
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  LatLng point(dynamic pair) =>
      LatLng((pair[0] as num).toDouble(), (pair[1] as num).toDouble());
  LatLng geoPoint(dynamic pair) =>
      LatLng((pair[1] as num).toDouble(), (pair[0] as num).toDouble());
  LatLng node(String key) => point(data!['nodes'][data![key]]);
  List<LatLng> line(dynamic list) => (list as List).map(point).toList();
  String get status => mission?['status'] as String? ?? 'idle';
  String get statusLabel => switch (status) {
    'pending' => 'SOS sent - awaiting rescuer',
    'to_victim' => 'Rescuer en route to victim',
    'arrived' => 'Rescuer has reached the victim',
    'to_hospital' => 'Transporting victim to hospital',
    'complete' => 'Reached hospital approach',
    _ => 'Ready for SOS',
  };

  List<Polygon> polygons() {
    final result = <Polygon>[];
    for (final f in (data?['features'] as List? ?? [])) {
      final shape = f['geometry'];
      final regions = shape['type'] == 'Polygon'
          ? [shape['coordinates']]
          : shape['coordinates'] as List;
      for (final region in regions) {
        final rings = region as List;
        if (rings.isEmpty) continue;
        final debris = f['kind'] == 'debris';
        final color = debris
            ? Colors.orange
            : f['damage'] == 'intact'
            ? Colors.teal
            : Colors.redAccent;
        result.add(
          Polygon(
            points: (rings.first as List).map(geoPoint).toList(),
            holePointsList: rings
                .skip(1)
                .map((r) => (r as List).map(geoPoint).toList())
                .toList(),
            color: color.withValues(alpha: debris ? .18 : .72),
            borderColor: color,
            borderStrokeWidth: debris ? 1.6 : .6,
          ),
        );
      }
    }
    return result;
  }

  Marker pin(LatLng location, IconData icon, Color color, String label) =>
      Marker(
        point: location,
        width: 42,
        height: 42,
        child: Tooltip(
          message: label,
          child: CircleAvatar(
            backgroundColor: Colors.white,
            foregroundColor: color,
            child: Icon(icon, size: 27),
          ),
        ),
      );

  Widget mapView() {
    final route = mission?['route'];
    final currentRescuer = data == null
        ? null
        : mission == null
        ? node('rescuer')
        : point(mission!['position']);
    final currentVictim = data == null
        ? null
        : status == 'to_hospital' || status == 'complete'
        ? currentRescuer
        : node('victim');
    return Stack(
      children: [
        FlutterMap(
          mapController: controller,
          options: const MapOptions(
            initialCenter: LatLng(26.1788, 90.622),
            initialZoom: 16,
          ),
          children: [
            TileLayer(
              key: ValueKey(satellite),
              urlTemplate: satellite
                  ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                  : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'edu.disaster.response',
            ),
            if (satellite)
              TileLayer(
                urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
                maxNativeZoom: 16,
                userAgentPackageName: 'edu.disaster.response',
              ),
            PolygonLayer(polygons: polygons()),
            PolylineLayer(
              polylines: [
                for (final edge in (data?['edges'] as List? ?? []))
                  if (edge['blocked'] == true)
                    Polyline(
                      points: line(edge['points']),
                      color: Colors.red.shade800,
                      strokeWidth: 5,
                    ),
                if (route != null)
                  Polyline(
                    points: line(route['points']),
                    color: Colors.blue.shade700,
                    strokeWidth: 6,
                    borderColor: Colors.white,
                    borderStrokeWidth: 2,
                  ),
              ],
            ),
            MarkerLayer(
              markers: [
                if (currentVictim != null &&
                    status != 'to_hospital' &&
                    status != 'complete')
                  pin(
                    currentVictim,
                    Icons.person_pin_circle,
                    Colors.red,
                    'Victim demo location',
                  ),
                if (data != null)
                  pin(
                    point(data!['hospital_location']),
                    Icons.local_hospital,
                    Colors.teal,
                    data!['hospital_name'],
                  ),
                if (currentRescuer != null)
                  pin(
                    currentRescuer,
                    Icons.airport_shuttle,
                    Colors.blue.shade800,
                    'Rescuer',
                  ),
              ],
            ),
          ],
        ),
        Positioned(
          top: 10,
          left: 10,
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Satellite'),
                  Switch(
                    value: satellite,
                    onChanged: (v) => setState(() => satellite = v),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 4,
          right: 4,
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.all(3),
            child: Text(
              satellite
                  ? 'Imagery: Esri, Maxar, Earthstar, GIS User Community'
                  : 'OpenStreetMap contributors',
              style: const TextStyle(fontSize: 9),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> callNumber(String? number) async {
    final cleaned = (number ?? '').trim();
    if (cleaned.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Phone number is not available.')),
        );
      }
      return;
    }

    final uri = Uri(scheme: 'tel', path: cleaned);
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to open the phone dialler on this device.'),
        ),
      );
    }
  }

  Widget contactCard() {
    final contact = victimContact;
    final emergency = contact?['emergency_contact'] as Json?;
    if (contact == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(14),
          child: Text(
            'Victim contact details will appear here when the SOS is linked to a registered account.',
          ),
        ),
      );
    }

    Widget contactRow({
      required IconData icon,
      required String title,
      required String subtitle,
      required String? phone,
    }) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: const Color(0xff123b5d)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: FilledButton.tonalIcon(
          onPressed: phone == null || phone.trim().isEmpty
              ? null
              : () => callNumber(phone),
          icon: const Icon(Icons.call, size: 18),
          label: const Text('Call'),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Emergency contacts',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            const SizedBox(height: 8),
            contactRow(
              icon: Icons.person,
              title: (contact['name'] ?? 'Victim').toString(),
              subtitle:
                  'Victim · ${(contact['phone'] ?? 'No phone').toString()}'
                  '${contact['blood_group'] == null ? '' : ' · Blood group ${contact['blood_group']}'}',
              phone: contact['phone']?.toString(),
            ),
            if (emergency != null) ...[
              const Divider(),
              contactRow(
                icon: Icons.contact_phone,
                title: (emergency['contact_name'] ?? 'Emergency contact')
                    .toString(),
                subtitle:
                    '${(emergency['relationship'] ?? 'Emergency contact').toString()} · '
                    '${(emergency['contact_phone'] ?? 'No phone').toString()}',
                phone: emergency['contact_phone']?.toString(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget panel() {
    final route = mission?['route'];
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(
          'Goalpara, Assam',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'Demonstration incident · fixed locations and simulated damage',
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 5,
          children: const [
            _Legend(Colors.teal, 'Intact'),
            _Legend(Colors.redAccent, 'Damaged'),
            _Legend(Colors.orange, 'Debris'),
            _Legend(Colors.red, 'Blocked roads'),
            _Legend(Colors.blue, 'Rescue route'),
          ],
        ),
        const SizedBox(height: 16),
        if (error != null)
          Text(error!, style: const TextStyle(color: Colors.red)),
        if (data == null) const LinearProgressIndicator(),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                if (mission != null) Text('SOS #${mission!['id']}'),
                if (route != null)
                  Text('Route distance: ${route['distance']} m'),
                if (status == 'to_victim' || status == 'to_hospital')
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: LinearProgressIndicator(),
                  ),
                if (status == 'arrived' ||
                    status == 'to_hospital' ||
                    status == 'complete')
                  Text(
                    'Destination: ${data?['hospital_name'] ?? 'Hospital'} (road approach)',
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (!widget.rescuer) ...[
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              minimumSize: const Size.fromHeight(54),
            ),
            onPressed:
                busy ||
                    data == null ||
                    (status != 'idle' && status != 'complete')
                ? null
                : () => action('sos'),
            icon: const Icon(Icons.sos),
            label: const Text('Send SOS'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FirstAidChat()),
            ),
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('First aid & disaster help'),
          ),
          const Text(
            'Demo SOS is shared with the rescuer role. For a real emergency, call 112.',
          ),
        ] else ...[
          if (mission != null) ...[contactCard(), const SizedBox(height: 8)],
          if (status == 'pending')
            FilledButton.icon(
              onPressed: busy ? null : () => action('accept'),
              icon: const Icon(Icons.check),
              label: const Text('Accept SOS'),
            ),
          if (status == 'arrived')
            FilledButton.icon(
              onPressed: busy ? null : () => action('hospital'),
              icon: const Icon(Icons.local_hospital),
              label: const Text('Route to nearest hospital'),
            ),
          if (status == 'idle')
            const Text('Waiting for incoming SOS requests.'),
          if (status == 'complete')
            const Text(
              'Demo mission completed. A new SOS can be sent from the Victim screen.',
            ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.rescuer ? 'Rescuer' : 'Victim')),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= 800
            ? Row(
                children: [
                  Expanded(child: mapView()),
                  SizedBox(width: 355, child: panel()),
                ],
              )
            : Column(
                children: [
                  Expanded(flex: 6, child: mapView()),
                  Expanded(flex: 5, child: panel()),
                ],
              ),
      ),
    ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label);
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, size: 11, color: color),
      const SizedBox(width: 4),
      Text(label),
    ],
  );
}
