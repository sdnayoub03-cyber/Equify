import 'package:equify/family_scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player/video_player.dart';

void main() {
  Widget scene({required bool reduceMotion, bool enabled = true}) => MaterialApp(
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: TickerMode(
          enabled: enabled,
          child: const FamilyScene(height: 158),
        ),
      ),
    ),
  );

  testWidgets('Family video is not mounted with reduced motion', (tester) async {
    await tester.pumpWidget(scene(reduceMotion: true));
    await tester.pumpAndSettle();
    expect(find.byType(VideoPlayer), findsNothing);
    final poster = tester.widget<Image>(find.byType(Image));
    expect((poster.image as AssetImage).assetName, familyPosterAsset);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Inactive route uses a static poster', (tester) async {
    await tester.pumpWidget(scene(reduceMotion: false, enabled: false));
    await tester.pumpAndSettle();
    expect(find.byType(VideoPlayer), findsNothing);
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
