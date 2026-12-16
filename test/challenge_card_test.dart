import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:equify/challenge_card.dart';

void main() {
  Map<String,dynamic> row(String id, String name, int points, {bool resting=false}) =>
    {'user_id':id,'display_name':name,'points':points,'resting':resting,
     'cycle_end':'2026-12-28','days_remaining':7};
  testWidgets('Pass rests only unlock for the current member at 100 points', (tester) async {
    var clicks=0;
    Widget screen(int points, bool resting) => MaterialApp(home: Scaffold(
      body: SingleChildScrollView(child: ChallengeCard(
        rows:[row('me','Moi',points,resting:resting),row('them','Autre',110)],
        userId:'me', onRest:()=>clicks++, busy:false))));
    await tester.pumpWidget(screen(99,false));
    expect(find.text('1 points avant le pass repos.'),findsOneWidget);
    expect(find.text('Activer mon repos'),findsNothing);
    await tester.pumpWidget(screen(100,false));
    expect(find.text('Activer mon repos'),findsOneWidget);
    await tester.tap(find.text('Activer mon repos'));
    expect(clicks,1);
    await tester.pumpWidget(screen(100,true));
    expect(find.text('Repos actif jusqu’au prochain cycle.'),findsOneWidget);
    expect(find.text('Activer mon repos'),findsNothing);
  });
}
