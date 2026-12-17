import 'package:flutter/material.dart';

import '../rescuer/presentation/screens/rescuer_incoming_sos_screen.dart';
import '../victim/presentation/screens/victim_sos_screen.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.emergency, size: 64, color: Color(0xff123b5d)),
              const SizedBox(height: 20),
              Text(
                'Disaster Response System',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Goalpara rescue exercise',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.person_pin_circle_outlined,
                    size: 32,
                  ),
                  title: const Text('Victim'),
                  subtitle: const Text(
                    'Send SOS, track your rescue and access first aid',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const VictimSosScreen()),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.health_and_safety, size: 32),
                  title: const Text('Rescuer'),
                  subtitle: const Text(
                    'Accept SOS and navigate around simulated damage',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const RescuerIncomingSosScreen(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
