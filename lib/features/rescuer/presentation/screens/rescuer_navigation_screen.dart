import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../demo/goalpara_screen.dart';

class RescuerNavigationScreen extends StatelessWidget {
  const RescuerNavigationScreen({super.key, this.victimLocation});

  final LatLng? victimLocation;

  @override
  Widget build(BuildContext context) => const GoalparaScreen(rescuer: true);
}
