import 'package:flutter/material.dart';
import 'calendar.dart';
import 'household_data.dart';
import 'native_planner.dart';

/// Simulation locale : une nouvelle corvée fictive, échéance dimanche.
/// Le planning partagé et le serveur Supabase ne sont jamais modifiés.
Future<void> showPlannerSimulation(
    BuildContext context, HouseholdData data, DateTime week) async {
  final members = data.members;
  final chores = data.chores.where((c) => c['active'] == true).toList();
  if (members.isEmpty || chores.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ajoute des membres et des corvées actives.')));
    return;
  }

  final sunday = week.add(const Duration(days: 6));
  final due = dayKey(sunday);
  final charges = members.map((m) => data.week
      .where((a) => a['user_id'] == m['user_id'])
      .fold<int>(0, (sum, a) => sum + (a['base_points'] as num).toInt())).toList();
  final available = members.map((m) {
    final until = m['absent_until'] as String?;
    return until == null || until.compareTo(due) < 0;
  }).toList();

  int selected = 0;
  String? result;
  await showDialog<void>(
    context: context,
    builder: (dialog) => StatefulBuilder(builder: (context, update) {
      final points = (chores[selected]['difficulty'] as num).toInt();
      return AlertDialog(
        title: const Text('Simulation en C'),
        content: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Simulation d’une corvée supplémentaire, échéance : ${dateLabel(sunday)}.'),
            const SizedBox(height: 12),
            DropdownButton<int>(
              isExpanded: true,
              value: selected,
              items: [
                for (var i = 0; i < chores.length; i++)
                  DropdownMenuItem(value: i, child: Text(
                    '${chores[i]['title']} · ${chores[i]['difficulty']} pts',
                    overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (i) { if (i != null) update(() { selected = i; result = null; }); },
            ),
            const Divider(),
            for (var i = 0; i < members.length; i++)
              Text('${members[i]['display_name']} : ${charges[i]} pts'
                  '${available[i] ? '' : ' · absent'}'),
            const SizedBox(height: 12),
            if (result != null) Text(result!, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text('Estimation sur la semaine sélectionnée uniquement. Aucun changement dans le foyer.'),
          ],
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Fermer')),
          FilledButton(
            onPressed: () {
              try {
                final copy = [...charges];
                final i = NativePlanner.attribuer(copy, available, points);
                update(() => result = i < 0
                  ? 'Aucun membre disponible.'
                  : 'Membre recommandé : ${members[i]['display_name']}\nCharge après : ${copy[i]} points.');
              } catch (_) {
                update(() => result = 'Impossible de charger ou d’exécuter le module C.');
              }
            },
            child: const Text('Calculer'),
          ),
        ],
      );
    }),
  );
}
