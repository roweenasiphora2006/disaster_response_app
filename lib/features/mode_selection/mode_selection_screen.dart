/*import 'package:flutter/material.dart';

import '../authentication/role_selection_screen.dart';

class ModeSelectionScreen extends StatelessWidget {
  const ModeSelectionScreen({super.key});

  static const Color _navy = Color(0xff123b5d);

  void _openGoalparaDemo(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
    );
  }

  void _openRealTimeInformation(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RealTimeModeSetupScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 20),
                  const Icon(Icons.emergency, size: 68, color: _navy),
                  const SizedBox(height: 18),
                  Text(
                    'Disaster Response System',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold, color: _navy),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Choose how you want to experience the system',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: Colors.black54),
                  ),
                  const SizedBox(height: 32),
                  _ModeCard(
                    icon: Icons.satellite_alt,
                    title: 'Goalpara Demo',
                    subtitle: 'Explore the Goalpara disaster-response exercise using predefined locations, mapped damage data and simulated rescue movement.',
                    tag: 'Demonstration mode',
                    buttonText: 'Open Goalpara Demo',
                    onTap: () => _openGoalparaDemo(context),
                  ),
                  const SizedBox(height: 18),
                  _ModeCard(
                    icon: Icons.my_location,
                    title: 'Real-Time Mode',
                    subtitle: 'Use device GPS for live victim and rescuer locations, real SOS transmission and dynamic navigation.',
                    tag: 'Live GPS mode',
                    buttonText: 'Explore Real-Time Mode',
                    onTap: () => _openRealTimeInformation(context),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'The Goalpara demonstration uses a prepared regional dataset. '
                    'Real-Time Mode will use live device locations and a separate '
                    'routing workflow.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.buttonText,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String tag;
  final String buttonText;
  final VoidCallback onTap;

  static const Color _navy = Color(0xff123b5d);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: _navy.withValues(alpha: 0.09),
                  child: Icon(icon, color: _navy, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        tag,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(subtitle, style: const TextStyle(height: 1.45)),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onTap,
              icon: const Icon(Icons.arrow_forward),
              label: Text(buttonText),
              style: FilledButton.styleFrom(
                backgroundColor: _navy,
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RealTimeModeSetupScreen extends StatelessWidget {
  const RealTimeModeSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Real-Time Mode')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.location_searching,
                  size: 72,
                  color: ModeSelectionScreen._navy,
                ),
                const SizedBox(height: 20),
                Text(
                  'Live response environment',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'This mode will use the phone GPS to capture the victim and '
                  'rescuer locations, transmit live SOS coordinates and support '
                  'dynamic routing. We are setting up this workflow separately '
                  'so it does not interfere with the working Goalpara demo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.5),
                ),
                const SizedBox(height: 20),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SetupItem(text: 'Victim GPS acquisition'),
                        _SetupItem(text: 'Live SOS location sharing'),
                        _SetupItem(text: 'Rescuer GPS updates'),
                        _SetupItem(text: 'Dynamic route and hospital lookup'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Back to mode selection'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SetupItem extends StatelessWidget {
  const _SetupItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.radio_button_unchecked, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
*/