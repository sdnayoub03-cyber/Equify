import 'dart:io';
import 'dart:ui' as ui;
import 'package:equify/signature_theme.dart';
import 'package:equify/planner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// WCAG relative-luminance contrast, both themes.
double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/InterVariable.ttf'));
    await font.load();
    final icons = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  test('Signature palette uses requested colors and accessible foregrounds', () {
    final light = EquifySignature.theme(Brightness.light);
    final dark = EquifySignature.theme(Brightness.dark);
    expect(light.colorScheme.primary, const Color(0xff0051e8));
    expect(light.scaffoldBackgroundColor, const Color(0xfff4f8ff));
    expect(dark.scaffoldBackgroundColor, const Color(0xff071325));
    for (final stop in ShinePanel.gradientColors) {
      expect(contrast(Colors.white, Color.alphaBlend(Colors.white.withValues(alpha: .06), stop)), greaterThanOrEqualTo(4.5));
    }
    for (final t in [light, dark]) {
      final s = t.colorScheme;
      expect(contrast(s.primary, t.scaffoldBackgroundColor), greaterThanOrEqualTo(4.5));
      expect(contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5));
      expect(contrast(s.onSurface, t.scaffoldBackgroundColor), greaterThanOrEqualTo(4.5));
      expect(contrast(s.onSurfaceVariant, t.scaffoldBackgroundColor), greaterThanOrEqualTo(4.5));
      expect(contrast(s.onPrimaryContainer, s.primaryContainer), greaterThanOrEqualTo(4.5));
      expect(contrast(s.onErrorContainer, s.errorContainer), greaterThanOrEqualTo(4.5));
    }
  });
  for (final brightness in Brightness.values) {
    testWidgets('Signature dashboard components render on a compact phone ($brightness)', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      String? action;
      final today = DateTime.now();
      final task = <String, dynamic>{'id': 'demo', 'due_at': today.add(const Duration(hours: 1)).toIso8601String(), 'base_points': 3};
      final done = <String, dynamic>{'id': 'demo-done', 'due_at': today.toIso8601String(), 'completed_at': today.toIso8601String(), 'points': 2};
      await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(debugShowCheckedModeBanner: false,
        theme: EquifySignature.theme(brightness), home: Scaffold(
          appBar: AppBar(title: const EquifyWordmark(), actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.sync))]),
          body: ListView(padding: const EdgeInsets.all(16), children: [
              DropdownButton<String>(value: 'demo', isExpanded: true, items: const [DropdownMenuItem(value: 'demo',child:Text('Maison'))], onChanged: (_){}),
              Builder(builder: (context) => Text('Aujourd’hui', style: Theme.of(context).textTheme.headlineMedium)),
              const Text('Mardi 15 décembre'), const SizedBox(height: 14),
              const WeeklyScoreCard(points: 12, completed: 4), const SizedBox(height: 20),
              Builder(builder: (context) => Text('À faire aujourd’hui', style: Theme.of(context).textTheme.titleLarge)),
              const SizedBox(height: 8),
              AssignmentTile(task: task, title: 'Faire la vaisselle', person: 'Moi', mine: true, onAction: (_, v) => action = v),
              const SizedBox(height: 20),
              Builder(builder: (context) => Text('Terminées aujourd’hui', style: Theme.of(context).textTheme.titleLarge)),
              const SizedBox(height: 8),
              AssignmentTile(task: done, title: 'Ranger le salon', person: 'Moi', mine: true, onAction: (_, v) => action = v),
              const SizedBox(height: 16), Align(alignment: Alignment.centerLeft, child: OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.calendar_month), label: const Text('Voir le planning'))),
          ]), bottomNavigationBar: NavigationBar(selectedIndex: 0, onDestinationSelected: (_) {}, destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Aujourd’hui'),
            NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'Planning'),
            NavigationDestination(icon: Icon(Icons.groups_outlined), label: 'Foyer'),
            NavigationDestination(icon: Icon(Icons.notifications_outlined), label: 'Alertes'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Réglages'),
          ]),
      ))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('4 corvée(s) terminée(s)'), findsOneWidget);
      if (const bool.fromEnvironment('EQUIFY_PREVIEW')) {
        await tester.runAsync(() async {
          final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final screenshot = await boundary.toImage(pixelRatio: 2);
          final data = await screenshot.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('../preview_v10')..createSync(recursive: true);
          await File('${dir.path}/${brightness.name}.png').writeAsBytes(data!.buffer.asUint8List());
          screenshot.dispose();
        });
      }
      await tester.tap(find.byTooltip('Actions pour Faire la vaisselle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Marquer comme faite'));
      await tester.pumpAndSettle();
      expect(action, 'done');
      expect(tester.takeException(), isNull);
    });
  }
}
