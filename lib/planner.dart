import 'package:flutter/material.dart';
import 'calendar.dart';
import 'household_data.dart';

const exchangeStates = {
  'pending': 'En attente', 'accepted': 'Accepté', 'declined': 'Refusé',
  'cancelled': 'Retiré', 'obsolete': 'Caduc',
};

typedef TaskAction = void Function(RowData task, String action);
typedef Lookup = String Function(dynamic id);

List<RowData> exchangeChoices(List<RowData> week, String user, Set<String> reserved) => week
    .where((a) => a['user_id'] != user && a['completed_at'] == null && !reserved.contains(a['id'])).toList();

class WeekNavigator extends StatelessWidget {
  const WeekNavigator({super.key, required this.week, required this.onWeek});
  final DateTime week;
  final ValueChanged<DateTime> onWeek;
  @override
  Widget build(BuildContext context) => Column(children: [
    Row(children: [
      IconButton(tooltip: 'Semaine précédente', icon: const Icon(Icons.chevron_left),
          onPressed: () => onWeek(week.subtract(const Duration(days: 7)))),
      Expanded(child: Text(weekLabel(week), textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
      IconButton(tooltip: 'Semaine suivante', icon: const Icon(Icons.chevron_right),
          onPressed: () => onWeek(week.add(const Duration(days: 7)))),
    ]),
    if (week != weekNow()) TextButton(onPressed: () => onWeek(weekNow()), child: const Text('Revenir à cette semaine')),
  ]);
}

class AssignmentTile extends StatelessWidget {
  const AssignmentTile({super.key, required this.task, required this.title, required this.person,
    required this.mine, required this.onAction, this.pending = false});
  final RowData task;
  final String title, person;
  final bool mine, pending;
  final TaskAction onAction;
  @override
  Widget build(BuildContext context) {
    final done = task['completed_at'] != null;
    final due = dueDay(task['due_at'] as String);
    final late = !done && DateTime.parse(task['due_at'] as String).isBefore(DateTime.now());
    final scheme = Theme.of(context).colorScheme;
    // A single tap completes a task. Extra operations are in the overflow.
    final details = <String>[
      if (!mine) person,
      if (late) 'En retard · ${dateLabel(due)}' else dateLabel(due),
      '${done ? task['points'] : task['base_points']} pts',
      if (pending) 'Demande en cours',
    ].join(' · ');
    return Card(child: Padding(
      padding: const EdgeInsets.fromLTRB(5, 4, 3, 4),
      child: Row(children: [
        if (mine && !done) IconButton(
          tooltip: 'Terminer $title',
          icon: Icon(Icons.radio_button_unchecked, color: late ? scheme.error : scheme.primary, size: 27),
          onPressed: () => onAction(task, 'done'),
        ) else Padding(padding: const EdgeInsets.all(12),
          child: Icon(done ? Icons.check_circle : Icons.circle_outlined,
            color: done ? (Theme.of(context).brightness == Brightness.dark ? const Color(0xff57e6aa) : const Color(0xff008450)) : late ? scheme.error : scheme.outline, size: 24)),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 5),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 3),
          Text(details, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 5),
        ])),
        if (done)
          IconButton(tooltip: 'Preuve photographique', icon: const Icon(Icons.photo_camera_outlined),
            onPressed: () => onAction(task, 'proof'))
        else if (mine)
          PopupMenuButton<String>(tooltip: 'Actions pour $title',
            icon: const Icon(Icons.more_vert), onSelected: (action) => onAction(task, action),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'done', child: Text('Marquer comme faite')),
              const PopupMenuItem(value: 'done_photo', child: Text('Terminer avec photo')),
              PopupMenuItem(value: 'exchange', enabled: !pending, child: const Text('Échanger une tâche')),
              PopupMenuItem(value: 'transfer', enabled: !pending, child: const Text('Transférer')),
              PopupMenuItem(value: 'postpone', enabled: !pending, child: const Text('Reporter')),
            ]),
      ]),
    ));
  }
}

class WeeklyAgenda extends StatefulWidget {
  const WeeklyAgenda({super.key, required this.tasks, required this.userId, required this.tile});
  final List<RowData> tasks;
  final String userId;
  final Widget Function(RowData) tile;
  @override
  State<WeeklyAgenda> createState() => _WeeklyAgendaState();
}

class _WeeklyAgendaState extends State<WeeklyAgenda> {
  bool mine = true;
  @override
  Widget build(BuildContext context) {
    final days = <DateTime, List<RowData>>{};
    for (final task in widget.tasks) {
      if (mine && task['user_id'] != widget.userId) continue;
      days.putIfAbsent(dueDay(task['due_at'] as String), () => []).add(task);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: true, label: Text('Mes tâches')),
          ButtonSegment(value: false, label: Text('Tout le foyer')),
        ],
        selected: {mine}, onSelectionChanged: (v) => setState(() => mine = v.single),
        showSelectedIcon: false,
      ),
      if (days.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Text(
          widget.tasks.isEmpty ? 'Aucune tâche planifiée cette semaine.' : 'Tu n’as aucune tâche cette semaine.')),
      for (final date in days.keys.toList()..sort()) ...[
        Padding(padding: const EdgeInsets.fromLTRB(4, 16, 4, 4), child: Text(weekdayLabel(date),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold))),
        ...days[date]!.map(widget.tile),
      ],
    ]);
  }
}

Future<RowData?> selectExchange(BuildContext context, RowData offered, List<RowData> choices,
    Lookup titleOf, Lookup nameOf) {
  return showModalBottomSheet<RowData>(context: context, isScrollControlled: true, showDragHandle: true,
    builder: (sheet) => _ExchangeSheet(offered: offered, choices: choices, titleOf: titleOf, nameOf: nameOf));
}

class _ExchangeSheet extends StatefulWidget {
  const _ExchangeSheet({required this.offered, required this.choices, required this.titleOf, required this.nameOf});
  final RowData offered;
  final List<RowData> choices;
  final Lookup titleOf, nameOf;
  @override
  State<_ExchangeSheet> createState() => _ExchangeSheetState();
}

class _ExchangeSheetState extends State<_ExchangeSheet> {
  RowData? selected;
  String detail(RowData row) => '${dateLabel(dueDay(row['due_at'] as String))} · ${row['base_points']} pts';
  @override
  Widget build(BuildContext context) => SafeArea(child: SizedBox(height: MediaQuery.sizeOf(context).height * .75,
    child: Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Échanger deux corvées', style: Theme.of(context).textTheme.headlineSmall),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.north_east),
          title: Text('Tu proposes ${widget.titleOf(widget.offered['chore_id'])}'), subtitle: Text(detail(widget.offered))),
      const Divider(), const Text('Quelle corvée prends-tu en échange ?'), const SizedBox(height: 6),
      Expanded(child: ListView.builder(itemCount: widget.choices.length, itemBuilder: (_, i) {
        final row = widget.choices[i];
        final chosen = selected?['id'] == row['id'];
        return ListTile(contentPadding: EdgeInsets.zero, selected: chosen,
          leading: Icon(chosen ? Icons.radio_button_checked : Icons.radio_button_off),
          title: Text(widget.titleOf(row['chore_id'])), subtitle: Text('${widget.nameOf(row['user_id'])} · ${detail(row)}'),
          onTap: () => setState(() => selected = row));
      })),
      FilledButton(onPressed: selected == null ? null : () => Navigator.pop(context, selected),
          child: const Text('Envoyer la proposition')),
    ]))));
}

class ExchangeCard extends StatelessWidget {
  const ExchangeCard({super.key, required this.exchange, required this.userId, required this.titleOf,
    required this.nameOf, required this.onReply});
  final RowData exchange;
  final String userId;
  final Lookup titleOf, nameOf;
  final ValueChanged<String> onReply;
  Widget taskLine(BuildContext context, String label, RowData task) => Padding(padding: const EdgeInsets.only(top: 5),
    child: Text('$label ${titleOf(task['chore_id'])} · ${dateLabel(dueDay(task['due_at'] as String))} · ${task['base_points']} pts'));
  @override
  Widget build(BuildContext context) {
    final sent = exchange['requester_id'] == userId;
    final partner = nameOf(exchange[sent ? 'recipient_id' : 'requester_id']);
    final state = exchange['status'] as String;
    final given = exchange[sent ? 'offered' : 'requested'] as RowData;
    final received = exchange[sent ? 'requested' : 'offered'] as RowData;
    return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(sent ? 'Proposition envoyée à $partner' : 'Proposition de $partner', style: Theme.of(context).textTheme.titleMedium),
      Text(exchangeStates[state] ?? state, style: TextStyle(color: Theme.of(context).colorScheme.primary)),
      taskLine(context, 'Tu confies', given), taskLine(context, 'Tu prends', received),
      if (state == 'obsolete') const Padding(padding: EdgeInsets.only(top: 6), child: Text('Une attribution ou une disponibilité a changé.')),
      if (state == 'pending') Padding(padding: const EdgeInsets.only(top: 8), child: Wrap(spacing: 8, children: sent
          ? [TextButton(onPressed: () => onReply('cancel'), child: const Text('Retirer la proposition'))]
          : [FilledButton(onPressed: () => onReply('accept'), child: const Text('Accepter l’échange')),
             TextButton(onPressed: () => onReply('decline'), child: const Text('Refuser'))])),
    ])));
  }
}
