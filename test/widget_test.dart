import 'package:flutter_test/flutter_test.dart';
import 'package:disaster_response_app/app.dart';

void main() {
  testWidgets('Role selection exposes victim and rescuer only', (tester) async {
    await tester.pumpWidget(const DisasterResponseApp());
    expect(find.text('Victim'), findsOneWidget);
    expect(find.text('Rescuer'), findsOneWidget);
    expect(find.text('Administrator'), findsNothing);
  });
}
