// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:smart_wake_radio/main.dart';

void main() {
  testWidgets('App démarre et affiche l\'accueil', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartWakeApp());
    // Logo MeloClock (image) ou texte de repli + sous-titre
    expect(find.text('Réveil musical'), findsOneWidget);
  });
}
