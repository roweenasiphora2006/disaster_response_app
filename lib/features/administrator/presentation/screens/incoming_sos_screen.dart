import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class IncomingSosScreen extends StatefulWidget {
  const IncomingSosScreen({super.key});

  @override
  State<IncomingSosScreen> createState() => _IncomingSosScreenState();
}

class _IncomingSosScreenState extends State<IncomingSosScreen> {
  static const String apiUrl = 'http://172.17.10.240:8000/api/v1/sos-requests';

  List<Map<String, dynamic>> _requests = [];
  bool _isLoading = true;
  bool _isFetching = false;
  String? _error;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadRequests(showLoading: true);
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _loadRequests(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadRequests({bool showLoading = false}) async {
    if (_isFetching) return;
    _isFetching = true;

    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final response = await http
          .get(Uri.parse(apiUrl))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception('Backend returned status ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Unexpected SOS response format.');
      }

      final List<dynamic> rawRequests = decoded['requests'] ?? [];
      final requests = rawRequests
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

      if (!mounted) return;
      setState(() {
        _requests = requests;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (_requests.isEmpty) _error = e.toString();
        _isLoading = false;
      });
    } finally {
      _isFetching = false;
    }
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return Colors.orange;
      case 'ACCEPTED': // Backward compatibility with older records.
      case 'ASSIGNED':
        return Colors.green;
      case 'IN_PROGRESS':
        return Colors.blue;
      case 'REJECTED':
        return Colors.red;
      case 'COMPLETED':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Unknown time';

    try {
      final date = DateTime.parse(value.toString()).toLocal();

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}  '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return value.toString();
    }
  }

  void _showRequestDetails(Map<String, dynamic> request) {
    final location = request['victim_location'];

    final latitude = location is List && location.length >= 2
        ? location[0].toString()
        : 'N/A';

    final longitude = location is List && location.length >= 2
        ? location[1].toString()
        : 'N/A';

    final requestId = request['id']?.toString() ?? 'N/A';
    final status = request['status']?.toString() ?? 'UNKNOWN';
    final createdAt = _formatDate(request['created_at']);
    final victimName = request['victim_name']?.toString() ?? 'Anonymous';
    final emergencyType =
        request['emergency_type']?.toString() ?? 'General Emergency';
    final description = request['description']?.toString() ?? '';
    final assignedRescuer =
        request['assigned_rescuer_name']?.toString() ?? 'Not assigned';
    final assignedAt = _formatDate(request['assigned_at']);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('SOS Request Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Victim',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(victimName),
              const SizedBox(height: 12),
              const Text(
                'Emergency Type',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(emergencyType),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Description',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(description),
              ],
              const SizedBox(height: 15),
              const Text(
                'Request ID',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              SelectableText(requestId),
              const SizedBox(height: 15),
              const Text(
                'Victim Coordinates',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              SelectableText('Latitude: $latitude\nLongitude: $longitude'),
              const SizedBox(height: 15),
              const Text(
                'Request Status',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(status),
              const SizedBox(height: 15),
              const Text(
                'Received At',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(createdAt),
              const SizedBox(height: 15),
              const Text(
                'Assigned Rescuer',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(assignedRescuer),
              if (request['assigned_at'] != null) ...[
                const SizedBox(height: 12),
                const Text(
                  'Accepted At',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(assignedAt),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> request) {
    final requestId = request['id']?.toString() ?? 'N/A';
    final status = request['status']?.toString() ?? 'UNKNOWN';
    final location = request['victim_location'];

    String coordinates = 'Coordinates unavailable';

    if (location is List && location.length >= 2) {
      coordinates = '${location[0]}, ${location[1]}';
    }

    final color = _statusColor(status);
    final assignedRescuer = request['assigned_rescuer_name']?.toString();
    final assignedAt = request['assigned_at'];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _showRequestDetails(request),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xFFFEE2E2),
                    child: Icon(Icons.emergency, color: Colors.red),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Incoming SOS Alert',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: color.withAlpha(30),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Request ID: $requestId',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 17, color: Colors.red),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      coordinates,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 17, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    _formatDate(request['created_at']),
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
              if (assignedRescuer != null && assignedRescuer.isNotEmpty) ...[
                const SizedBox(height: 9),
                Row(
                  children: [
                    const Icon(
                      Icons.person_pin_circle,
                      size: 17,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Accepted by: $assignedRescuer',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (assignedAt != null) ...[
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        size: 16,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Accepted at: ${_formatDate(assignedAt)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Tap to view details',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.blue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _requests
        .where(
          (request) =>
              (request['status'] ?? '').toString().toUpperCase() == 'PENDING',
        )
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Incoming SOS Requests'),
        actions: [
          IconButton(
            onPressed: _isFetching
                ? null
                : () => _loadRequests(showLoading: true),
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh requests',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadRequests(showLoading: true),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Icon(Icons.cloud_off, size: 55, color: Colors.red),
                  const SizedBox(height: 15),
                  const Text(
                    'Unable to load SOS requests.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 15),
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: () => _loadRequests(showLoading: true),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ),
                ],
              )
            : _requests.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 90),
                  Icon(Icons.inbox_outlined, size: 65, color: Colors.grey),
                  SizedBox(height: 18),
                  Text(
                    'No incoming SOS requests',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'New victim emergency alerts will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.notifications_active,
                          color: Colors.blue,
                          size: 30,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'SOS Overview',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '${_requests.length} total requests • '
                                '$pendingCount pending • Live refresh every 5 sec',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Emergency Alerts',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ..._requests.map(_buildRequestCard),
                ],
              ),
      ),
    );
  }
}
