// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_farm/firebase_options.dart';
import 'package:smart_farm/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app loads bottom navigation tabs', (WidgetTester tester) async {
    // Inject a deterministic auth stream (no user) so the Login screen appears
    await tester.pumpWidget(SmartFarmApp(authStateStream: Stream.value(null)));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Login'), findsWidgets);
    expect(find.text('Welcome back to your smart farm.'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });
}
