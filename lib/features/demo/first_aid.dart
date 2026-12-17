import 'package:flutter/material.dart';

class FirstAidChat extends StatefulWidget {
  const FirstAidChat({super.key});
  @override
  State<FirstAidChat> createState() => _FirstAidChatState();
}

class _FirstAidChatState extends State<FirstAidChat> {
  final input = TextEditingController();
  final messages = <(bool, String)>[];
  static const topics = {
    'Bleeding': 'Call 112 for heavy bleeding. Apply firm, continuous direct pressure with clean cloth or gauze. Follow the dispatcher.',
    'Choking': 'Call 112 if the person cannot breathe, speak or cough effectively. Follow dispatcher first-aid instructions. If they can cough effectively, encourage coughing.',
    'Unconsciousness': 'Check responsiveness and normal breathing. Call 112. If not breathing normally or only gasping, start CPR and follow the dispatcher. Use an AED if available.',
    'Smoke': 'Move to fresh air if you can do so safely. Keep away from smoke-filled buildings. Call 112 for breathing trouble or smoke inhalation.',
    'Fire': 'Leave the building by a safe exit, stay low under smoke, and call 112 from safety. Do not re-enter.',
    'Flood': 'Move to higher ground when safe and follow evacuation instructions. Avoid walking or driving through floodwater.',
    'Landslide': 'Move away from unstable slopes and the slide path if safe. Stay away from damaged structures and follow emergency instructions.',
    'Burns': 'Cool a heat burn with cool running water. Avoid ice or creams. Call 112 for extensive, deep, or electrical burns.',
    'Fracture': 'Keep the injured area supported and still. Avoid moving someone with suspected spine injury unless there is immediate danger. Seek medical help.',
  };

  void send(String message) {
    if (message.trim().isEmpty) return;
    final question = message.toLowerCase();
    final aliases = {
      'Bleeding': ['bleed', 'blood', 'cut'],
      'Choking': ['chok', 'throat'],
      'Unconsciousness': [
        'unconscious',
        'unresponsive',
        'not breathing',
        'cpr',
        'faint',
      ],
      'Smoke': ['smoke'],
      'Fire': ['fire', 'flame'],
      'Flood': ['flood', 'water'],
      'Landslide': ['landslide', 'mudslide', 'slope'],
      'Burns': ['burn', 'scald'],
      'Fracture': ['fracture', 'broken', 'bone'],
    };
    final match = aliases.entries
        .where((entry) => entry.value.any(question.contains))
        .firstOrNull;
    setState(() {
      messages.add((true, message.trim()));
      messages.add((
        false,
        match == null
            ? 'If there is immediate danger, call 112. Choose a topic or describe the injury using one of the listed topics.'
            : topics[match.key]!,
      ));
      input.clear();
    });
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Disaster first aid')),
    body: SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'Guided emergency help · offline topic-based answers. In a real emergency call 112.',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 6,
              children: topics.keys
                  .map(
                    (t) => ActionChip(label: Text(t), onPressed: () => send(t)),
                  )
                  .toList(),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                for (final message in messages)
                  Align(
                    alignment: message.$1
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Card(
                      color: message.$1 ? Colors.blue.shade50 : null,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(message.$2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: input,
                    onSubmitted: send,
                    decoration: const InputDecoration(
                      hintText: 'Describe what happened',
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => send(input.text),
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
