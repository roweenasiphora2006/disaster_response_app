import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/services/api_service.dart';
import 'rescuer_navigation_screen.dart';

class RescuerIncomingSosScreen extends StatefulWidget {
  const RescuerIncomingSosScreen({super.key});

  @override
  State<RescuerIncomingSosScreen> createState() =>
      _RescuerIncomingSosScreenState();
}

class _RescuerIncomingSosScreenState extends State<RescuerIncomingSosScreen> {
  final ApiService _apiService = ApiService();

  static const String rescuerId = 'RESCUER-001';
  static const String rescuerName = 'Rescue Team';

  List<Map<String, dynamic>> sosRequests = [];

  bool isLoading = true;
  bool isAccepting = false;
  bool isRefreshing = false;

  String? errorMessage;
  Timer? refreshTimer;

  @override
  void initState() {
    super.initState();

    loadSosRequests();

    // Automatically refresh incoming SOS requests every 5 seconds.
    refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => loadSosRequests(),
    );
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> loadSosRequests() async {
    if (isRefreshing) return;

    isRefreshing = true;

    try {
      final requests = await _apiService.getRescuerSosRequests(
        rescuerId: rescuerId,
      );

      if (!mounted) return;

      setState(() {
        sosRequests = requests;
        errorMessage = null;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    } finally {
      isRefreshing = false;
    }
  }

  Future<void> acceptSos(Map<String, dynamic> sos) async {
    if (isAccepting) return;

    final requestId = sos['id']?.toString();

    if (requestId == null || requestId.isEmpty) return;

    setState(() {
      isAccepting = true;
    });

    try {
      final result = await _apiService.acceptSosRequest(
        requestId: requestId,
        rescuerId: rescuerId,
      );

      final request = Map<String, dynamic>.from(result['request']);

      final location = request['victim_location'];

      if (location is! List || location.length < 2) {
        throw Exception('Invalid victim location received from backend.');
      }

      final latitude = (location[0] as num).toDouble();
      final longitude = (location[1] as num).toDouble();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('SOS accepted! Opening rescue navigation...'),
          backgroundColor: Colors.green,
        ),
      );

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RescuerNavigationScreen(
            victimLocation: LatLng(latitude, longitude),
          ),
        ),
      );

      if (mounted) {
        await loadSosRequests();
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to accept SOS: $e'),
          backgroundColor: Colors.red,
        ),
      );

      await loadSosRequests();
    } finally {
      if (mounted) {
        setState(() {
          isAccepting = false;
        });
      }
    }
  }

  int get pendingCount {
    return sosRequests
        .where((request) => request['status'] == 'PENDING')
        .length;
  }

  String formatTimestamp(dynamic value) {
    if (value == null) return 'Time unavailable';

    try {
      final date = DateTime.parse(value.toString()).toLocal();

      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return value.toString();
    }
  }

  Color statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return Colors.orange;
      case 'ASSIGNED':
        return Colors.blue;
      case 'IN_PROGRESS':
        return Colors.purple;
      case 'COMPLETED':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Widget buildSosCard(Map<String, dynamic> sos) {
    final status = sos['status']?.toString() ?? 'UNKNOWN';

    final location = sos['victim_location'];

    String coordinates = 'Location unavailable';

    if (location is List && location.length >= 2) {
      coordinates = '${location[0]}, ${location[1]}';
    }

    final assignedRescuer = sos['assigned_rescuer_name']?.toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red,
                  size: 28,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Emergency SOS',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor(status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: statusColor(status),
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Text(
              'Request ID: ${sos['id'] ?? 'Unknown'}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                const Icon(Icons.location_on, color: Colors.red, size: 19),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    coordinates,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 9),

            Row(
              children: [
                const Icon(Icons.access_time, size: 18, color: Colors.grey),
                const SizedBox(width: 7),
                Text(
                  formatTimestamp(sos['created_at']),
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),

            if (assignedRescuer != null) ...[
              const SizedBox(height: 9),
              Text('Assigned to: $assignedRescuer'),
            ],

            if (status == 'PENDING') ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: isAccepting ? null : () => acceptSos(sos),
                  icon: const Icon(Icons.check_circle),
                  label: Text(isAccepting ? 'Accepting...' : 'Accept SOS'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'Incoming SOS Requests',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loadSosRequests,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh SOS requests',
          ),
        ],
      ),

      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF123B5D),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  rescuerName,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Rescuer ID: RESCUER-001',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 14),
                Text(
                  'Pending SOS Requests: $pendingCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : errorMessage != null && sosRequests.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off,
                            size: 45,
                            color: Colors.red,
                          ),
                          const SizedBox(height: 12),
                          Text(errorMessage!, textAlign: TextAlign.center),
                          const SizedBox(height: 14),
                          ElevatedButton(
                            onPressed: loadSosRequests,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : sosRequests.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notifications_none,
                          size: 65,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No incoming SOS requests',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'New requests will appear automatically.',
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: loadSosRequests,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: sosRequests.length,
                      itemBuilder: (context, index) {
                        return buildSosCard(sosRequests[index]);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
