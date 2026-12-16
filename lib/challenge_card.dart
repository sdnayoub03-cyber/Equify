import 'package:flutter/material.dart';
import 'calendar.dart';
import 'household_data.dart';
import 'native_challenge.dart';

class ChallengeCard extends StatelessWidget {
  const ChallengeCard({super.key, required this.rows, required this.userId,
    required this.onRest, required this.busy});
  final List<RowData> rows;
  final String userId;
  final VoidCallback onRest;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const Card(child: ListTile(
        leading: Icon(Icons.flag_outlined),
        title: Text('Défi des 14 jours'),
        subtitle: Text('Défi indisponible. Vérifie la connexion et la migration Supabase 11.'),
      ));
    }
    final reset = DateTime.parse(rows.first['cycle_end'] as String);
    final days = (rows.first['days_remaining'] as num).toInt();
    final theme = Theme.of(context);
    return Card(child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.emoji_events_outlined, color: theme.colorScheme.primary, size: 28),
          const SizedBox(width: 10),
          Expanded(child: Text('Défi des 14 jours', style: theme.textTheme.titleLarge)),
        ]),
        const SizedBox(height: 6),
        Text('$days jour(s) restant(s) · prochain cycle : ${dateLabel(reset)}'),
        const SizedBox(height: 12),
        for (final row in rows) ...[
          _ChallengeMember(row: row, mine: row['user_id'] == userId,
              onRest: onRest, busy: busy),
          const SizedBox(height: 12),
        ],
        Text('Objectif : 100 points. Le repos est volontaire et dure jusqu’au prochain cycle.',
            style: theme.textTheme.bodySmall),
      ]),
    ));
  }
}

class _ChallengeMember extends StatelessWidget {
  const _ChallengeMember({required this.row, required this.mine,
    required this.onRest, required this.busy});
  final RowData row;
  final bool mine, busy;
  final VoidCallback onRest;

  @override
  Widget build(BuildContext context) {
    final points = (row['points'] as num).toInt();
    final state = NativeChallenge.state(points, row['resting'] == true);
    final missing = NativeChallenge.remaining(points);
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text('${row['display_name']}${mine ? ' (moi)' : ''}',
          style: Theme.of(context).textTheme.titleMedium)),
        Text('$points / 100 pts'),
      ]),
      const SizedBox(height: 6),
      LinearProgressIndicator(value: (points / 100).clamp(0.0,1.0),
        color: state >= 1 ? const Color(0xff13955c) : scheme.primary),
      const SizedBox(height: 6),
      if (state == 2) const Text('Repos actif jusqu’au prochain cycle.')
      else if (state == 1) ...[
        const Text('Pass repos débloqué !'),
        if (mine) FilledButton.icon(
          onPressed: busy ? null : onRest,
          icon: const Icon(Icons.beach_access_outlined), label: const Text('Activer mon repos')),
      ] else Text('$missing points avant le pass repos.'),
    ]);
  }
}
