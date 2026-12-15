import 'dart:io';
import 'dart:ui' as ui;
import 'package:equify/simple_ui.dart';
import 'package:equify/signature_theme.dart';
import 'package:equify/planner.dart';
import 'package:equify/household_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/InterVariable.ttf'))).load();
    await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final brightness in Brightness.values) {
    for (final width in [320.0, 390.0]) {
      testWidgets('Simple day view $brightness $width: direct completion, secondary options, three tabs', (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey();
        final now = DateTime.now();
        String? action;
        int? selected;
        final open = <RowData>[
          {'id':'open1','due_at':now.add(const Duration(hours:1)).toIso8601String(),'base_points':20},
          {'id':'open2','due_at':now.add(const Duration(hours:2)).toIso8601String(),'base_points':10},
        ];
        final done = <RowData>[
          {'id':'done','due_at':now.toIso8601String(),'completed_at':now.toIso8601String(),'points':20},
        ];
        final labels = {'open1':'Faire la vaisselle','open2':'Sortir les poubelles','done':'Ranger le salon'};
        await tester.pumpWidget(RepaintBoundary(key:key, child: MaterialApp(debugShowCheckedModeBanner:false,
          theme:EquifySignature.theme(brightness), home:Scaffold(
            appBar:AppBar(title:const EquifyWordmark(), actions:[
              IconButton(tooltip:'Alertes',icon:const Icon(Icons.notifications_outlined),onPressed:(){}),
              IconButton(tooltip:'Réglages',icon:const Icon(Icons.account_circle_outlined),onPressed:(){}),
            ]),
            body:TickerMode(enabled: false, child: ListView(padding:const EdgeInsets.fromLTRB(18,18,18,24),children:[
              SimpleTodayView(day:now,open:open,completed:done,points:45,
                tile:(row)=>AssignmentTile(task:row,title:labels[row['id']]!,person:'Moi',mine:true,onAction:(_,v)=>action=v),
                onPlanning:()=>selected=1),
            ])),
            bottomNavigationBar:EquifyNavigation(index:0,onChanged:(v)=>selected=v),
          ))));
        await tester.pumpAndSettle();
        expect(tester.takeException(),isNull);
        expect(find.byType(NavigationDestination),findsNWidgets(3));
        expect(find.text('2 à faire'),findsOneWidget);
        expect(find.text('Ranger le salon'),findsNothing);
        if (width == 390 && const bool.fromEnvironment('EQUIFY_PREVIEW')) {
          await tester.runAsync(() async {
            final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
            final shot=await boundary.toImage(pixelRatio:2);
            final png=await shot.toByteData(format:ui.ImageByteFormat.png);
            final dir=Directory('../preview_v11')..createSync(recursive:true);
            await File('${dir.path}/${brightness.name}.png').writeAsBytes(png!.buffer.asUint8List());
            shot.dispose();
          });
        }
        await tester.tap(find.byTooltip('Terminer Faire la vaisselle'));
        expect(action,'done');
        await tester.tap(find.byTooltip('Actions pour Faire la vaisselle')); await tester.pumpAndSettle();
        await tester.tap(find.text('Terminer avec photo')); await tester.pumpAndSettle();
        expect(action,'done_photo');
        await tester.ensureVisible(find.text('Terminées (1)'));
        await tester.tap(find.text('Terminées (1)')); await tester.pumpAndSettle();
        expect(find.text('Ranger le salon'),findsOneWidget);
        await tester.tap(find.text('Planning')); await tester.pumpAndSettle();
        expect(selected,1);
        expect(tester.takeException(),isNull);
      });
    }
  }
}
