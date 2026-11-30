import 'package:flutter_test/flutter_test.dart';
import 'package:macro_tracker/main.dart' as app;

void main() {
  testWidgets('opens the app', (tester) async {
    app.main();
    await tester.pump();
    expect(find.text('Macro Tracker'), findsOneWidget);
  });
}
