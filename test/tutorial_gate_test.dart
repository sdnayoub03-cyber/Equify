import 'package:equify/tutorial_video.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferences> newPrefs() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }
  Widget app(SharedPreferences prefs, String user) => MaterialApp(
    home: TutorialGate(key: ValueKey(user), userId: user, prefs: prefs,
      tutorialBuilder: (close) => Scaffold(body: TextButton(
        onPressed: close, child: const Text('Passer'))),
      child: const Scaffold(body: Text('Foyer'))),
  );

  testWidgets('First sign-in shows introduction; skipping persists for this account', (tester) async {
    final prefs = await newPrefs();
    await tester.pumpWidget(app(prefs, 'A'));
    expect(find.text('Passer'), findsOneWidget);
    expect(find.text('Foyer'), findsNothing);
    await tester.tap(find.text('Passer'));
    await tester.pumpAndSettle();
    expect(find.text('Foyer'), findsOneWidget);
    expect(hasSeenTutorial(prefs, 'A'), isTrue);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpWidget(app(prefs, 'A'));
    expect(find.text('Foyer'), findsOneWidget);
    expect(find.text('Passer'), findsNothing);
  });
  testWidgets('Second account gets its own introduction', (tester) async {
    final prefs = await newPrefs();
    await prefs.setBool(tutorialSeenKey('A'), true);
    await tester.pumpWidget(app(prefs, 'A'));
    expect(find.text('Foyer'), findsOneWidget);
    await tester.pumpWidget(app(prefs, 'B'));
    expect(find.text('Passer'), findsOneWidget);
    expect(hasSeenTutorial(prefs, 'B'), isFalse);
  });
}
