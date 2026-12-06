import 'package:flutter/material.dart';

import '../administrator/presentation/screens/sos_dispatch_screen.dart';
import '../../core/services/api_service.dart';
import '../rescuer/presentation/screens/rescuer_navigation_screen.dart';
import '../victim/presentation/screens/victim_sos_screen.dart';
import '../administrator/presentation/screens/incoming_sos_screen.dart';
import '../rescuer/presentation/screens/rescuer_incoming_sos_screen.dart';

const Color navy = Color(0xFF123B5D);
const Color pageBackground = Color(0xFFF5F7FA);

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.emergency, size: 65, color: navy),
                const SizedBox(height: 18),
                const Text(
                  'DISASTER RESPONSE SYSTEM',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Satellite-based damage assessment and rescue navigation',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 38),
                const Text(
                  'Select your role',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                _roleCard(
                  context,
                  icon: Icons.admin_panel_settings,
                  title: 'Administrator',
                  subtitle: 'Manage disaster assessments and rescue operations',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AdministratorDashboard(),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                _roleCard(
                  context,
                  icon: Icons.person_pin_circle_outlined,
                  title: 'Victim',
                  subtitle: 'Send an emergency SOS with your location',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const VictimSosScreen()),
                  ),
                ),

                const SizedBox(height: 16),
                const SizedBox(height: 16),
                _roleCard(
                  context,
                  icon: Icons.health_and_safety,
                  title: 'Rescuer',
                  subtitle: 'View assigned missions and navigate to locations',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RescuerDashboard()),
                  ),
                ),
                const SizedBox(height: 25),
                const Text(
                  'PROTOTYPE • DEMONSTRATION MODE',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircleAvatar(
                radius: 27,
                backgroundColor: const Color(0xFFE5EEF5),
                child: Icon(icon, color: navy, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ADMINISTRATOR DASHBOARD

class AdministratorDashboard extends StatefulWidget {
  const AdministratorDashboard({super.key});

  @override
  State<AdministratorDashboard> createState() => _AdministratorDashboardState();
}

class _AdministratorDashboardState extends State<AdministratorDashboard> {
  late Future<Map<String, dynamic>> _statsFuture;
  late Future<List<Map<String, dynamic>>> _assessmentsFuture;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  void _loadDashboardData() {
    _statsFuture = ApiService().getDashboardStats();
    _assessmentsFuture = ApiService().getAssessments();
  }

  void _retryDashboardData() {
    setState(_loadDashboardData);
  }

  Color _statusColor(String status) {
    final value = status.toLowerCase();

    if (value.contains('verified') ||
        value.contains('completed') ||
        value.contains('processed')) {
      return Colors.green;
    }

    if (value.contains('pending') || value.contains('review')) {
      return Colors.orange;
    }

    if (value.contains('failed') || value.contains('error')) {
      return Colors.red;
    }

    return Colors.blue;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Administrator Dashboard')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Disaster Management Overview',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 7),
            const Text(
              'Monitor damage assessments and coordinate rescue activities.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 22),

            // LIVE DASHBOARD STATISTICS
            FutureBuilder<Map<String, dynamic>>(
              future: _statsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (snapshot.hasError) {
                  return _apiErrorCard(
                    'Unable to load dashboard statistics.',
                    snapshot.error.toString(),
                  );
                }

                final data = snapshot.data ?? <String, dynamic>{};

                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _StatCard(
                      title: 'Active Disasters',
                      value: '${data['active_disasters'] ?? 0}',
                      icon: Icons.warning_amber,
                      color: Colors.orange,
                    ),
                    _StatCard(
                      title: 'Buildings Affected',
                      value: '${data['buildings_affected'] ?? 0}',
                      icon: Icons.business,
                      color: Colors.red,
                    ),
                    _StatCard(
                      title: 'Severe Damage',
                      value: '${data['severe_damage_count'] ?? 0}',
                      icon: Icons.crisis_alert,
                      color: Colors.deepOrange,
                    ),
                    _StatCard(
                      title: 'Blocked Roads',
                      value: '${data['blocked_road_segments'] ?? 0}',
                      icon: Icons.block,
                      color: Colors.blue,
                    ),
                    _StatCard(
                      title: 'Rescue Missions',
                      value: '${data['rescue_missions'] ?? 0}',
                      icon: Icons.health_and_safety,
                      color: Colors.green,
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 28),

            const Text(
              'Disaster Assessment Requests',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // LIVE ASSESSMENT DATA
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _assessmentsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (snapshot.hasError) {
                  return _apiErrorCard(
                    'Unable to load assessments.',
                    snapshot.error.toString(),
                  );
                }

                final assessments = snapshot.data ?? <Map<String, dynamic>>[];

                if (assessments.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(18),
                      child: Text('No assessment requests available.'),
                    ),
                  );
                }

                return Column(
                  children: assessments.map((assessment) {
                    final id = assessment['id']?.toString() ?? 'N/A';
                    final type =
                        assessment['type']?.toString() ?? 'Unknown Assessment';
                    final region =
                        assessment['region']?.toString() ?? 'Unknown Region';
                    final status =
                        assessment['status']?.toString() ?? 'Unknown Status';
                    final polygons = assessment['total_polygons'] ?? 0;

                    final color = _statusColor(status);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => InformationScreen(
                              title: type,
                              location: region,
                              status: status,
                              color: color,
                              description:
                                  'Assessment ID: $id\n\n'
                                  'Assessment Type: $type\n\n'
                                  'Region: $region\n\n'
                                  'Processing Status: $status\n\n'
                                  'Total Polygons: $polygons',
                            ),
                          ),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: color.withAlpha(25),
                          child: Icon(Icons.assessment_outlined, color: color),
                        ),
                        title: Text(
                          type,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('$region\n$status • $polygons polygons'),
                        isThreeLine: true,
                        trailing: const Icon(Icons.arrow_forward_ios, size: 15),
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const IncomingSosScreen()),
                ),
                icon: const Icon(Icons.notifications_active),
                label: const Text('View Incoming SOS Requests'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade800,
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RescuerDashboard()),
                ),
                icon: const Icon(Icons.health_and_safety),
                label: const Text('View Rescuer Dashboard'),
              ),
            ),

            const SizedBox(height: 15),

            const Center(
              child: Text(
                'DASHBOARD STATISTICS AND ASSESSMENTS FROM BACKEND',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _apiErrorCard(String title, String error) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(
              error,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _retryDashboardData,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// RESCUER DASHBOARD

class RescuerDashboard extends StatefulWidget {
  const RescuerDashboard({super.key});

  @override
  State<RescuerDashboard> createState() => _RescuerDashboardState();
}

class _RescuerDashboardState extends State<RescuerDashboard> {
  late Future<Map<String, dynamic>> _priorityMissionFuture;

  @override
  void initState() {
    super.initState();
    _loadPriorityMission();
  }

  void _loadPriorityMission() {
    _priorityMissionFuture = ApiService().getPriorityMission();
  }

  void _retryPriorityMission() {
    setState(_loadPriorityMission);
  }

  Color _priorityColor(String priority) {
    final value = priority.toLowerCase();

    if (value.contains('high') || value.contains('critical')) {
      return Colors.red;
    }

    if (value.contains('medium')) {
      return Colors.orange;
    }

    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rescuer Dashboard')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome, Rescuer',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 7),
            const Text(
              'Your assigned missions and emergency information.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 20),

            // INCOMING SOS REQUESTS
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RescuerIncomingSosScreen(),
                  ),
                ),
                icon: const Icon(Icons.notifications_active),
                label: const Text(
                  'View Incoming SOS Requests',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // The total count is illustrative until a missions-list API exists.
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Row(
                  children: [
                    Icon(Icons.assignment, size: 35, color: navy),
                    SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Assigned Missions',
                            style: TextStyle(color: Colors.black54),
                          ),
                          Text(
                            '03',
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Illustrative count',
                            style: TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Priority Mission',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // PRIORITY MISSION FROM FASTAPI
            FutureBuilder<Map<String, dynamic>>(
              future: _priorityMissionFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Unable to load priority mission.',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            snapshot.error.toString(),
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: _retryPriorityMission,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Retry'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final mission = snapshot.data ?? <String, dynamic>{};

                final missionId = mission['mission_id']?.toString() ?? 'N/A';
                final priority = mission['priority']?.toString() ?? 'Unknown';
                final location =
                    mission['location']?.toString() ?? 'Unknown location';
                final buildingDamage =
                    mission['building_damage']?.toString() ?? 'N/A';
                final roadCondition =
                    mission['road_condition']?.toString() ?? 'N/A';
                final distance = mission['distance_km']?.toString() ?? 'N/A';
                final travelTime =
                    mission['est_travel_time']?.toString() ?? 'N/A';

                final priorityColor = _priorityColor(priority);

                final missionDescription =
                    'Mission ID: $missionId\n\n'
                    'Priority: $priority\n\n'
                    'Location: $location\n\n'
                    'Building Damage: $buildingDamage\n\n'
                    'Road Condition: $roadCondition\n\n'
                    'Distance: $distance\n\n'
                    'Estimated Travel Time: $travelTime';

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Mission $missionId',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: priorityColor.withAlpha(25),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                priority,
                                style: TextStyle(
                                  color: priorityColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        _missionDetailRow(
                          Icons.location_on,
                          'Location',
                          location,
                        ),
                        const SizedBox(height: 10),

                        _missionDetailRow(
                          Icons.business,
                          'Building damage',
                          buildingDamage,
                        ),
                        const SizedBox(height: 10),

                        _missionDetailRow(
                          Icons.route,
                          'Road condition',
                          roadCondition,
                        ),
                        const SizedBox(height: 10),

                        _missionDetailRow(
                          Icons.straighten,
                          'Distance',
                          distance == 'N/A' ? distance : '$distance km',
                        ),
                        const SizedBox(height: 10),

                        _missionDetailRow(
                          Icons.access_time,
                          'Estimated travel time',
                          travelTime,
                        ),
                        const SizedBox(height: 18),

                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => InformationScreen(
                                  title: 'Mission $missionId',
                                  location: location,
                                  status: priority,
                                  color: priorityColor,
                                  description: missionDescription,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.info_outline),
                            label: const Text('View Mission Details'),
                          ),
                        ),

                        const SizedBox(height: 8),

                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const RescuerNavigationScreen(),
                              ),
                            ),
                            icon: const Icon(Icons.navigation),
                            label: const Text('Open Rescue Navigation'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: navy,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 18),

            const Text(
              'Other Assigned Missions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            _missionTile(
              context,
              'Mission #RES-002',
              'Medium priority • Awaiting dispatch',
              Colors.orange,
            ),

            _missionTile(
              context,
              'Mission #RES-003',
              'Low priority • Assigned',
              Colors.green,
            ),

            const SizedBox(height: 12),

            const Center(
              child: Text(
                'PRIORITY MISSION FROM BACKEND • Other assignments are illustrative',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _missionDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: navy),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(color: Colors.black87, fontSize: 13),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(text: value),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _missionTile(
    BuildContext context,
    String title,
    String subtitle,
    Color color,
  ) {
    return Card(
      child: ListTile(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => InformationScreen(
              title: title,
              location: 'Demonstration rescue area',
              status: 'Assigned',
              color: color,
              description: subtitle,
            ),
          ),
        ),
        leading: Icon(Icons.location_on, color: color),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 15),
      ),
    );
  }
}

// REUSABLE DETAILS SCREEN

class InformationScreen extends StatelessWidget {
  final String title;
  final String location;
  final String status;
  final Color color;
  final String description;

  const InformationScreen({
    super.key,
    required this.title,
    required this.location,
    required this.status,
    required this.color,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.crisis_alert, size: 48, color: navy),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 18),
            _detailRow(Icons.location_on, 'Location', location),
            const SizedBox(height: 15),
            _detailRow(Icons.flag, 'Status', status, color),
            const SizedBox(height: 24),
            const Text(
              'Assessment / Mission Information',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: const TextStyle(
                fontSize: 14,
                height: 1.6,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 25),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7E6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'PROTOTYPE INFORMATION • This screen uses illustrative '
                'data and is not connected to a live assessment service.',
                style: TextStyle(fontSize: 11, color: Colors.brown),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(
    IconData icon,
    String label,
    String value, [
    Color color = navy,
  ]) {
    return Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 12),
        Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
        Expanded(child: Text(value)),
      ],
    );
  }
}

// REUSABLE STATISTICS CARD

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 27),
              const SizedBox(height: 12),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// SHOW MESSAGE

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
