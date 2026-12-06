import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/services/api_service.dart';

class SosDispatchScreen extends StatefulWidget {
  const SosDispatchScreen({super.key});

  @override
  State<SosDispatchScreen> createState() => _SosDispatchScreenState();
}

class _SosDispatchScreenState extends State<SosDispatchScreen> {
  final _formKey = GlobalKey<FormState>();

  final _victimLatController = TextEditingController();
  final _victimLonController = TextEditingController();
  final _responderLatController = TextEditingController();
  final _responderLonController = TextEditingController();

  final ApiService _apiService = ApiService();

  bool _isDispatching = false;
  Map<String, dynamic>? _dispatchResult;
  String? _errorMessage;

  static const Color navy = Color(0xFF153F60);

  @override
  void dispose() {
    _victimLatController.dispose();
    _victimLonController.dispose();
    _responderLatController.dispose();
    _responderLonController.dispose();
    super.dispose();
  }

  String? _validateCoordinate(String? value, double minimum, double maximum) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }

    final number = double.tryParse(value.trim());

    if (number == null || !number.isFinite) {
      return 'Enter a valid number';
    }

    if (number < minimum || number > maximum) {
      return 'Range: $minimum to $maximum';
    }

    return null;
  }

  Future<void> _dispatchSos() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    final victimLocation = LatLng(
      double.parse(_victimLatController.text.trim()),
      double.parse(_victimLonController.text.trim()),
    );

    final responderBase = LatLng(
      double.parse(_responderLatController.text.trim()),
      double.parse(_responderLonController.text.trim()),
    );

    setState(() {
      _isDispatching = true;
      _dispatchResult = null;
      _errorMessage = null;
    });

    try {
      final result = await _apiService.dispatchSosMission(
        victimLocation: victimLocation,
        responderBase: responderBase,
      );

      if (!mounted) return;

      setState(() {
        _dispatchResult = result;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isDispatching = false;
        });
      }
    }
  }

  Widget _coordinateField({
    required String label,
    required TextEditingController controller,
    required double minimum,
    required double maximum,
  }) {
    return Expanded(
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        validator: (value) => _validateCoordinate(value, minimum, maximum),
        decoration: InputDecoration(
          labelText: label,
          hintText: 'Enter $label',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  Widget _locationSection({
    required String title,
    required IconData icon,
    required Color color,
    required TextEditingController latitudeController,
    required TextEditingController longitudeController,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                _coordinateField(
                  label: 'Latitude',
                  controller: latitudeController,
                  minimum: -90,
                  maximum: 90,
                ),
                const SizedBox(width: 12),
                _coordinateField(
                  label: 'Longitude',
                  controller: longitudeController,
                  minimum: -180,
                  maximum: 180,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    final result = _dispatchResult!;

    final status = result['status']?.toString() ?? 'UNKNOWN';
    final isRouteReady = status == 'ROUTE_READY';
    final isIsolated = status == 'CRITICAL_ISOLATION';

    final color = isRouteReady
        ? Colors.green
        : isIsolated
        ? Colors.red
        : Colors.orange;

    final distance = result['distance_m'];

    return Card(
      color: color.withValues(alpha: 0.07),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isRouteReady
                      ? Icons.check_circle
                      : isIsolated
                      ? Icons.warning_amber_rounded
                      : Icons.info_outline,
                  color: color,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    status.replaceAll('_', ' '),
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              result['message']?.toString() ?? 'No message returned.',
              style: const TextStyle(fontSize: 14),
            ),
            if (distance is num) ...[
              const SizedBox(height: 12),
              Text(
                'Route distance: ${(distance / 1000).toStringAsFixed(2)} km',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
            if (result['blocked_road_segments'] != null) ...[
              const SizedBox(height: 8),
              Text('Blocked road segments: ${result['blocked_road_segments']}'),
            ],
            if (isRouteReady) ...[
              const SizedBox(height: 12),
              const Text(
                'A safe route is available. This response confirms route readiness; it does not confirm that a rescue team has physically been dispatched.',
                style: TextStyle(fontSize: 12),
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
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Text('SOS Mission Dispatch'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 750),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.emergency, size: 48, color: Colors.red),
                    const SizedBox(height: 12),
                    const Text(
                      'Emergency Rescue Dispatch',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Enter the victim location and responder base '
                      'coordinates to calculate a disaster-aware rescue route.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 24),

                    _locationSection(
                      title: 'Victim Location',
                      icon: Icons.location_on,
                      color: Colors.red,
                      latitudeController: _victimLatController,
                      longitudeController: _victimLonController,
                    ),

                    const SizedBox(height: 16),

                    _locationSection(
                      title: 'Responder Base',
                      icon: Icons.local_hospital,
                      color: navy,
                      latitudeController: _responderLatController,
                      longitudeController: _responderLonController,
                    ),

                    const SizedBox(height: 20),

                    ElevatedButton.icon(
                      onPressed: _isDispatching ? null : _dispatchSos,
                      icon: _isDispatching
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.emergency_share),
                      label: Text(
                        _isDispatching
                            ? 'Calculating Safe Route...'
                            : 'Dispatch SOS Mission',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: navy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),

                    if (_errorMessage != null) ...[
                      const SizedBox(height: 20),
                      Card(
                        color: Colors.red.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(color: Colors.red.shade900),
                          ),
                        ),
                      ),
                    ],

                    if (_dispatchResult != null) ...[
                      const SizedBox(height: 20),
                      _buildResultCard(),
                    ],

                    const SizedBox(height: 18),
                    const Text(
                      'Coordinate order: Latitude, Longitude. '
                      'Use the coordinates for your actual demonstration area.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
