import 'package:equify/room_background.dart';
import 'package:equify/signature_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Selects the supplied day and night images', () {
    expect(roomAssetFor(Brightness.light), roomDayAsset);
    expect(roomAssetFor(Brightness.dark), roomNightAsset);
  });

  testWidgets('Wallpaper and hero update with the inherited theme',
      (tester) async {
    Widget page(Brightness brightness) => MaterialApp(
      theme: EquifySignature.theme(brightness),
      home: const Scaffold(body: RoomBackdrop(
        child: Column(children: [
          RoomHero(height: 158),
          Text('Mes tâches'),
        ]),
      )),
    );

    await tester.pumpWidget(page(Brightness.light));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('wallpaper-$roomDayAsset')), findsOneWidget);
    expect(find.byKey(const ValueKey('hero-$roomDayAsset')), findsOneWidget);
    expect(find.text('Mes tâches'), findsOneWidget);

    await tester.pumpWidget(page(Brightness.dark));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('wallpaper-$roomNightAsset')), findsOneWidget);
    expect(find.byKey(const ValueKey('hero-$roomNightAsset')), findsOneWidget);
    expect(find.byKey(const ValueKey('hero-$roomDayAsset')), findsNothing);
    expect(find.text('Mes tâches'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
