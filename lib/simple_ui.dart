import 'package:flutter/material.dart';
import 'calendar.dart';
import 'household_data.dart';
import 'signature_theme.dart';
import 'room_background.dart';

/// The main navigation is deliberately limited to everyday activities.
class EquifyNavigation extends StatelessWidget {
  const EquifyNavigation({super.key, required this.index, required this.onChanged,
    this.pending = 0});
  final int index, pending;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(border: Border(top: BorderSide(
      color: Theme.of(context).colorScheme.outlineVariant))),
    child: NavigationBar(selectedIndex: index, onDestinationSelected: onChanged,
      destinations: [
        const NavigationDestination(icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded), label: 'Aujourd’hui'),
        const NavigationDestination(icon: Icon(Icons.calendar_today_outlined),
          selectedIcon: Icon(Icons.calendar_today_rounded), label: 'Planning'),
        NavigationDestination(icon: Badge.count(count: pending, isLabelVisible: pending > 0,
          child: const Icon(Icons.groups_outlined)), label: 'Foyer'),
      ]),
  );
}

class SimpleLink extends StatelessWidget {
  const SimpleLink({super.key, required this.icon, required this.title, this.subtitle,
    required this.onTap, this.count = 0});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
    leading: Icon(icon),
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: count > 0
        ? Badge.count(count: count, child: const Icon(Icons.chevron_right))
        : const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

/// Compact day view: tasks are shown first; details stay below them.
class SimpleTodayView extends StatelessWidget {
  const SimpleTodayView({super.key, required this.day, required this.open,
    required this.completed, required this.points, required this.tile,
    required this.onPlanning, this.householdName = '', this.pointsLabel = 'cette semaine'});
  final DateTime day;
  final List<RowData> open, completed;
  final int points;
  final Widget Function(RowData) tile;
  final VoidCallback onPlanning;
  final String householdName;
  final String pointsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = open.length + completed.length;
    final progress = total == 0 ? 0.0 : completed.length / total;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Aujourd’hui', style: theme.textTheme.headlineMedium),
      const SizedBox(height: 4),
      Text(weekdayLabel(day), style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
      const SizedBox(height: 20),
      ShinePanel(padding: EdgeInsets.zero, child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const RoomHero(height: 158, borderRadius: BorderRadius.zero),
          Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(open.isEmpty ? 'Tout est à jour' : '${open.length} à faire',
              style: theme.textTheme.titleLarge?.copyWith(color: Colors.white))),
            Text('${completed.length}/$total', style: theme.textTheme.titleMedium?.copyWith(color: Colors.white)),
          ]),
          const SizedBox(height: 12),
          ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(height: 7,
            child: LayoutBuilder(builder: (context, constraints) => Stack(children: [
              const Positioned.fill(child: ColoredBox(color: Color(0x559ed8ff))),
              if (progress > 0) Align(alignment: Alignment.centerLeft,
                child: Container(width: constraints.maxWidth * progress,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(8),
                    gradient: const LinearGradient(colors: [Color(0xffefffff), Color(0xff67edff)]),
                    boxShadow: const [BoxShadow(color: Color(0x9967edff), blurRadius: 7)]))),
            ])))),
          const SizedBox(height: 9),
          Text('$points pts $pointsLabel', style: theme.textTheme.bodySmall?.copyWith(color: Colors.white)),
          ])),
        ])),
      const SizedBox(height: 22),
      Text('Mes tâches', style: theme.textTheme.titleLarge),
      const SizedBox(height: 7),
      if (open.isEmpty)
        Card(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          child: Column(children: [
            Icon(Icons.check_circle_outline, size: 36, color: scheme.primary),
            const SizedBox(height: 8),
            const Text('Aucune tâche à faire aujourd’hui.', textAlign: TextAlign.center),
            TextButton(onPressed: onPlanning, child: const Text('Voir le planning')),
          ]))),
      ...open.map(tile),
      if (completed.isNotEmpty) ...[
        const SizedBox(height: 12),
        ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 2),
          childrenPadding: EdgeInsets.zero,
          shape: const Border(),
          collapsedShape: const Border(),
          title: Text('Terminées (${completed.length})', style: theme.textTheme.titleMedium),
          children: completed.map(tile).toList(),
        ),
      ],
    ]);
  }
}
