import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class VictimSosScreen extends StatefulWidget {
  const VictimSosScreen({super.key});

  @override
  State<VictimSosScreen> createState() => _VictimSosScreenState();
}

class _VictimSosScreenState extends State<VictimSosScreen> {
  // Goalpara, Assam - demonstration location.
  static const LatLng goalparaLocation = LatLng(26.1798, 90.6242);

  // Flutter Web running on the same computer as FastAPI.
  static const String apiUrl = 'http://172.17.10.240:8000/api/v1/sos-requests';

  final MapController _mapController = MapController();

  LatLng _victimLocation = goalparaLocation;

  bool _isSendingSOS = false;
  bool _locationManuallySelected = false;

  String get _locationMessage => _locationManuallySelected
      ? 'Demo location selected manually.'
      : 'Demo location: Goalpara, Assam';

  void _selectLocation(TapPosition tapPosition, LatLng location) {
    if (_isSendingSOS) return;

    setState(() {
      _victimLocation = location;
      _locationManuallySelected = true;
    });
  }

  void _resetDemoLocation() {
    if (_isSendingSOS) return;

    setState(() {
      _victimLocation = goalparaLocation;
      _locationManuallySelected = false;
    });

    _mapController.move(goalparaLocation, 13);
  }

  Future<void> _sendSOS() async {
    if (_isSendingSOS) return;

    setState(() {
      _isSendingSOS = true;
    });

    try {
      final response = await http
          .post(
            Uri.parse(apiUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'victim_location': [
                _victimLocation.latitude,
                _victimLocation.longitude,
              ],
            }),
          )
          .timeout(const Duration(seconds: 20));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 201 && responseData['success'] == true) {
        final requestData = responseData['request'];
        final requestId = requestData['id']?.toString() ?? 'Generated';

        if (!mounted) return;

        _showSuccessDialog(requestId);
      } else {
        throw Exception(
          responseData['detail'] ??
              responseData['message'] ??
              'Unable to submit SOS request.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('SOS submission failed: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSendingSOS = false;
        });
      }
    }
  }

  void _showSuccessDialog(String requestId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 60),
        title: const Text('SOS Sent Successfully!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Your emergency request has been '
              'submitted to the response team.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'SOS Request ID',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            SelectableText(requestId, textAlign: TextAlign.center),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text(
          'Emergency SOS',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),

              const Text(
                'Need immediate help?',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              Text(
                'Press the button below to send an '
                'emergency alert with your location.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 30),

              Center(
                child: GestureDetector(
                  onTap: _isSendingSOS ? null : _sendSOS,
                  child: Container(
                    width: 175,
                    height: 175,
                    decoration: BoxDecoration(
                      color: _isSendingSOS
                          ? Colors.red.shade300
                          : const Color(0xFFDC2626),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withValues(alpha: 0.25),
                          blurRadius: 25,
                          spreadRadius: 8,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_isSendingSOS)
                          const CircularProgressIndicator(color: Colors.white)
                        else
                          const Icon(Icons.sos, color: Colors.white, size: 65),
                        const SizedBox(height: 5),
                        Text(
                          _isSendingSOS ? 'SENDING...' : 'SEND SOS',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 35),

              Row(
                children: [
                  const Icon(Icons.location_on, color: Color(0xFFDC2626)),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Victim Location',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _resetDemoLocation,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Reset'),
                  ),
                ],
              ),

              const SizedBox(height: 5),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_on, color: Colors.green),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _locationMessage,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 15),

              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 280,
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: goalparaLocation,
                      initialZoom: 13,
                      onTap: _selectLocation,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName:
                            'com.example.disaster_response_app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _victimLocation,
                            width: 55,
                            height: 55,
                            child: const Icon(
                              Icons.location_pin,
                              color: Colors.red,
                              size: 50,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Tap anywhere on the map to select a '
                'different location in the demonstration area.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),

              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Latitude: '
                  '${_victimLocation.latitude.toStringAsFixed(6)}\n'
                  'Longitude: '
                  '${_victimLocation.longitude.toStringAsFixed(6)}',
                  style: const TextStyle(fontSize: 12, height: 1.6),
                ),
              ),

              const SizedBox(height: 20),

              Text(
                'Your selected location will be shared '
                'with the emergency response team.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),

              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    );
  }
}
