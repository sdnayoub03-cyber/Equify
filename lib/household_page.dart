import 'dart:async';
import 'dart:collection' show IterableExtensions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'calendar.dart';
import 'household_data.dart';
import 'legacy.dart';
import 'planner.dart';
import 'planner_simulation.dart';
import 'challenge_card.dart';
import 'push.dart';
import 'photo_proof.dart';
import 'tutorial_video.dart';
import 'signature_theme.dart';
import 'simple_ui.dart';
import 'room_background.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

enum _Detail { alerts, settings, catalogue, ranking, requests, manage }

class HouseholdPage extends StatefulWidget {
  const HouseholdPage({super.key, required this.userId, required this.prefs, required this.dark, required this.onTheme});
  final String userId;
  final SharedPreferences prefs;
  final bool dark;
  final ValueChanged<bool> onTheme;
  @override
  State<HouseholdPage> createState() => _HouseholdPageState();
}

class _HouseholdPageState extends State<HouseholdPage> with WidgetsBindingObserver {
  final db = Supabase.instance.client;
  late final repo = HouseholdRepository(db);
  String? homeId, error;
  RealtimeChannel? _alertsChannel;
  Timer? _alertsTimer;
  final push = EquifyPush.instance;
  StreamSubscription<String>? _pushTokenSub;
  StreamSubscription<RemoteMessage>? _pushMessageSub;
  StreamSubscription<RemoteMessage>? _pushOpenSub;
  bool pushBusy = false;
  bool get pushEnabled => widget.prefs.getBool(push.preference(uid)) ?? false;
  String? pushStatus;
  Future<void> syncPush({bool request = false, String? token}) async {
    if (!push.available || pushBusy || (!request && !pushEnabled)) return;
    setState(() { pushBusy = true; pushStatus = null; });
    try {
      await push.register(widget.prefs, uid, request: request, token: token);
      await widget.prefs.setBool(push.preference(uid), true);
      if (mounted) setState(() => pushStatus = 'Téléphone enregistré. Envoi disponible une fois le serveur FCM activé.');
    } catch (_) {
      if (mounted) setState(() => pushStatus = 'Enregistrement impossible : vérifie Internet et les autorisations Android.');
    } finally { if (mounted) setState(() => pushBusy = false); }
  }
  Future<void> disablePush() async {
    if (pushBusy) return;
    setState(() => pushBusy = true);
    try {
      await push.unregister(widget.prefs, uid);
      await widget.prefs.setBool(push.preference(uid), false);
      if (mounted) setState(() => pushStatus = null);
    } catch (_) {
      if (mounted) setState(() => pushStatus = 'Impossible de désactiver. Réessaie en ligne.');
    } finally { if (mounted) setState(() => pushBusy = false); }
  }
  void openPush(RemoteMessage _) {
    if (mounted) { setState(() => detail = _Detail.alerts); scheduleAlertsRefresh(); }
  }
  int tab = 0, revision = 0;
  bool loading = true, writing = false, followCurrentWeek = true;
  _Detail? detail;
  DateTime week = weekNow();
  List<RowData> homes = [];
  HouseholdData data = const HouseholdData();
  String get uid => widget.userId;
  String get signupName {
    final value = db.auth.currentUser?.userMetadata?['display_name'];
    return value is String ? value.trim() : '';
  }
  bool get busy => loading || writing;
  bool get autoPlan => homes.where((h) => h['id'] == homeId).firstOrNull?['auto_plan'] == true;
  bool get admin => homes.any((h) => h['id'] == homeId && h['owner_id'] == uid);
  RowData? get me => data.members.where((m) => m['user_id'] == uid).firstOrNull;
  String nameOf(dynamic id) => data.members.where((m) => m['user_id'] == id).firstOrNull?['display_name'] as String? ?? 'Membre';
  String titleOf(dynamic id) => data.chores.where((c) => c['id'] == id).firstOrNull?['title'] as String? ?? 'Corvée';
  Set<String> get reserved => {
    for (final r in data.requests.where((r) => r['status'] == 'pending')) r['assignment_id'] as String,
    for (final e in data.exchanges.where((e) => e['status'] == 'pending')) ...[
      e['offered_assignment_id'] as String, e['requested_assignment_id'] as String,
    ],
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _alertsChannel = db.channel('equify-inbox:$uid').onPostgresChanges(
      event: PostgresChangeEvent.insert, schema: 'public', table: 'equify_notifications',
      filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: uid),
      callback: (payload) {
        if (mounted && payload.newRecord['household_id'] == homeId) scheduleAlertsRefresh();
      },
    ).subscribe();
    refresh();
    if (push.available) {
      _pushTokenSub = FirebaseMessaging.instance.onTokenRefresh.listen((token) => syncPush(token: token));
      _pushMessageSub = FirebaseMessaging.onMessage.listen((_) {
        if (mounted && pushEnabled) { toast('Nouvelle alerte Equify'); scheduleAlertsRefresh(); }
      });
      _pushOpenSub = FirebaseMessaging.onMessageOpenedApp.listen(openPush);
      FirebaseMessaging.instance.getInitialMessage().then((m) { if (m != null) openPush(m); }).catchError((_) {});
      if (pushEnabled) WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) syncPush(); });
    }
  }
  void scheduleAlertsRefresh() {
    _alertsTimer?.cancel();
    _alertsTimer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      if (busy) { scheduleAlertsRefresh(); } else { refresh(); }
    });
  }
  @override
  void dispose() {
    _alertsTimer?.cancel();
    _pushTokenSub?.cancel();
    _pushMessageSub?.cancel();
    _pushOpenSub?.cancel();
    final channel = _alertsChannel;
    if (channel != null) db.removeChannel(channel);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !busy) refresh();
  }

  void toast(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
  String problem(Object e) => e is PostgrestException ? e.message : e is AuthException ? e.message : 'Connexion impossible. Vérifie Internet puis réessaie.';
  Future<void> refresh() async {
    if (!mounted) return;
    final ticket = ++revision;
    final today = algerDay(DateTime.now());
    final wanted = homeId;
    final selectedWeek = followCurrentWeek ? startOfWeek(today) : week;
    setState(() { loading = true; error = null; });
    try {
      final hs = await repo.homes();
      final h = hs.any((v) => v['id'] == wanted) ? wanted : hs.firstOrNull?['id'] as String?;
      final snapshot = h == null ? const HouseholdData() : await repo.load(h, uid, selectedWeek, today);
      if (mounted && ticket == revision) setState(() { homes = hs; homeId = h; week = selectedWeek; data = snapshot; });
    } catch (e) {
      if (mounted && ticket == revision) setState(() => error = problem(e));
    } finally {
      if (mounted && ticket == revision) setState(() => loading = false);
    }
  }
  Future<void> act(Future<void> Function() operation) async {
    if (!mounted || busy) return;
    setState(() => writing = true);
    try { await operation(); } catch (e) { toast(problem(e)); }
    finally {
      if (mounted) {
        await refresh();
        if (mounted) setState(() => writing = false);
      }
    }
  }
  void changeWeek(DateTime next) {
    if (busy) return;
    setState(() { week = next; followCurrentWeek = next == weekNow(); });
    refresh();
  }

  Future<String?> prompt(String heading, {String label = 'Nom', String initial = '', int max = 100}) async {
    String value = initial;
    final form = GlobalKey<FormState>();
    return showDialog<String>(context: context, builder: (d) => AlertDialog(title: Text(heading),
      content: Form(key: form, child: TextFormField(initialValue: initial, autofocus: true, maxLength: max,
          decoration: InputDecoration(labelText: label), onChanged: (v) => value = v,
          validator: (v) => (v ?? '').trim().isEmpty ? 'Ce champ est obligatoire.' : null)),
      actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
        FilledButton(onPressed: () { if (form.currentState!.validate()) Navigator.pop(d, value.trim()); }, child: const Text('Valider'))]));
  }
  Future<void> createHome() async {
    final name = await prompt('Créer un foyer');
    if (name == null || !mounted) return;
    final person = signupName.isNotEmpty ? signupName : await prompt('Ton prénom', max: 60);
    if (person == null || !mounted) return;
    await act(() async {
      final h = await db.from('households').insert({'name': name}).select('id').single();
      homeId = h['id'] as String;
      await db.rpc('equify_member', params: {'h': homeId, 'n': person, 'absent': null});
      if (mounted) setState(() { tab = 2; detail = null; });
      toast('Foyer créé ! Invite maintenant les autres membres.');
    });
  }
  Future<void> joinHome() async {
    final code = await prompt('Rejoindre un foyer', label: 'Code à 6 caractères', max: 6);
    if (code == null || !mounted) return;
    final name = signupName.isNotEmpty ? signupName : await prompt('Ton prénom', max: 60);
    if (name == null || !mounted) return;
    await act(() async {
      final id = await db.rpc('equify_join', params: {'c': code, 'n': name});
      if (id == null) { toast('Code invalide, expiré, déjà utilisé ou trop de tentatives.'); return; }
      homeId = id as String;
      if (mounted) setState(() { tab = 2; detail = null; });
      toast('Tu as rejoint le foyer !');
    });
  }
  Future<void> invite() => act(() async {
    if (!admin || homeId == null) return;
    // Reuse valid, unused codes. A failed or interrupted request does not lose
    // previously generated codes: the next opening loads them from the server.
    final active = asRows(await db.from('household_invites')
        .select('code,expires_at').eq('household_id', homeId!)
        .isFilter('used_at', null).gt('expires_at', DateTime.now().toUtc().toIso8601String())
        .order('created_at'));
    final codes = active.map((r) => r['code'] as String).toList();
    while (codes.length < 3) {
      final code = await db.rpc('equify_invite', params: {'h': homeId});
      codes.add(code as String);
    }
    if (!mounted) return;
    await showDialog<void>(context: context, builder: (d) => AlertDialog(
      title: const Text('Inviter des membres'),
      content: SizedBox(width: 360, child: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Partage un code différent avec chaque personne.'),
        const SizedBox(height: 12),
        for (var i = 0; i < codes.length; i++)
          Card(child: ListTile(title: SelectableText(codes[i],
            style: Theme.of(d).textTheme.titleLarge?.copyWith(letterSpacing: 3)),
            subtitle: Text('Invitation ${i + 1} · une personne'),
            trailing: IconButton(tooltip: 'Copier ce code', icon: const Icon(Icons.copy),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: codes[i]));
                toast('Code copié.');
              }))),
        const Text('Chaque code est utilisable une fois, pendant 7 jours.'),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Fermer')),
        FilledButton.icon(onPressed: () async {
          await Clipboard.setData(ClipboardData(text: codes.join('\n')));
          toast('Codes copiés.');
          if (d.mounted) Navigator.pop(d);
        }, icon: const Icon(Icons.copy_all), label: const Text('Copier les codes'))],
    ));
  });

  Future<void> editChore([RowData? old]) async {
    String title = old?['title'] ?? '', description = old?['description'] ?? '', frequency = old?['frequency'] ?? 'weekly';
    int points = old?['difficulty'] ?? 10;
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: Text(old == null ? 'Nouvelle corvée' : 'Modifier la corvée'),
      content: SingleChildScrollView(child: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(initialValue: title, maxLength: 120, decoration: const InputDecoration(labelText: 'Nom de la tâche'),
          onChanged: (v) => title = v, validator: (v) => (v ?? '').trim().isEmpty ? 'Donne un titre à la corvée.' : null),
        const SizedBox(height: 12), DropdownButtonFormField<int>(initialValue: points, decoration: const InputDecoration(labelText: 'Difficulté'),
          items: const [DropdownMenuItem(value: 10, child: Text('Facile · 10 pts')), DropdownMenuItem(value: 20, child: Text('Moyenne · 20 pts')),
            DropdownMenuItem(value: 30, child: Text('Difficile · 30 pts'))], onChanged: (v) => points = v!),
        const SizedBox(height: 12), DropdownButtonFormField<String>(initialValue: frequency, decoration: const InputDecoration(labelText: 'Fréquence'),
          items: const [DropdownMenuItem(value: 'once', child: Text('Une fois')), DropdownMenuItem(value: 'daily', child: Text('Quotidienne')),
            DropdownMenuItem(value: 'weekly', child: Text('Hebdomadaire'))], onChanged: (v) => frequency = v!),
        ExpansionTile(tilePadding: EdgeInsets.zero, title: const Text('Description (facultatif)'),
          children: [TextFormField(initialValue: description, decoration: const InputDecoration(labelText: 'Description'), onChanged: (v) => description = v)]),
      ]))), actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
        FilledButton(onPressed: () { if (form.currentState!.validate()) Navigator.pop(d, true); }, child: const Text('Enregistrer'))]));
    if (ok != true || !mounted) return;
    await act(() async {
      final values = {'title': title.trim(), 'description': description.trim(), 'difficulty': points, 'frequency': frequency};
      if (old == null) { await db.from('chores').insert({...values, 'household_id': homeId}); }
      else { await db.from('chores').update(values).eq('id', old['id']); }
    });
  }
  Future<void> plan() => act(() async {
    final n = await db.rpc('equify_plan', params: {'h': homeId, 'w': dayKey(week)});
    toast(n == 0 ? 'Aucune nouvelle attribution. Vérifie les corvées actives et les disponibilités.' : '$n attribution(s) ajoutée(s) au planning.');
  });
  Future<void> exchange(RowData task) => act(() async {
    final taskWeek = startOfWeek(dueDay(task['due_at'] as String));
    final tasks = taskWeek == week ? data.week : await repo.assignmentsFor(homeId!, taskWeek);
    final options = exchangeChoices(tasks, uid, reserved);
    if (options.isEmpty) { toast('Aucune corvée disponible chez un autre membre pour la semaine du ${dateLabel(taskWeek)}.'); return; }
    if (!mounted) return;
    final choice = await selectExchange(context, task, options, titleOf, nameOf);
    if (choice == null || !mounted) return;
    await db.rpc('equify_offer_exchange', params: {'offered': task['id'], 'requested': choice['id']});
    toast('Proposition envoyée à ${nameOf(choice['user_id'])}.');
  });
  Future<void> complete(RowData task, {bool withPhoto = false}) async {
    if (data.exchanges.any((e) => e['status'] == 'pending' && (e['offered_assignment_id'] == task['id'] || e['requested_assignment_id'] == task['id']))) {
      final confirm = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: const Text('Terminer cette corvée ?'),
        content: const Text('Cela rendra la proposition d’échange caduque.'), actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Marquer comme faite'))]));
      if (confirm != true || !mounted) return;
    }
    bool completed = false;
    await act(() async {
      final points = await db.rpc('equify_complete', params: {'a': task['id']});
      completed = true;
      toast('Corvée terminée · $points points');
    });
    if (completed && withPhoto && mounted) await openProof(task);
  }
  Future<void> openProof(RowData task) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => PhotoProofPage(
      assignmentId: task['id'] as String, title: titleOf(task['chore_id']),
      canEdit: task['user_id'] == uid, userId: uid, prefs: widget.prefs)));
  }
  Future<void> requestChange(RowData task, bool postpone) async {
    String? target, due;
    if (postpone) {
      final first = dueDay(task['due_at'] as String).add(const Duration(days: 1));
      final picked = await showDatePicker(context: context, initialDate: first, firstDate: first, lastDate: first.add(const Duration(days: 90)), helpText: 'Choisir une nouvelle échéance');
      if (picked == null || !mounted) return;
      due = dueInstant(picked).toIso8601String();
    } else {
      final others = data.members.where((m) => m['user_id'] != uid);
      if (others.isEmpty) { toast('Invite un autre membre dans le foyer.'); return; }
      target = await showDialog<String>(context: context, builder: (d) => SimpleDialog(title: const Text('Proposer un transfert à'), children: [
        for (final m in others) SimpleDialogOption(onPressed: () => Navigator.pop(d, m['user_id']), child: Text(m['display_name'] as String)),
      ]));
      if (target == null || !mounted) return;
    }
    await act(() async {
      await db.rpc('equify_request', params: {'a': task['id'], 'k': postpone ? 'postpone' : 'swap', 't': target, 'd': due});
      toast('Demande envoyée.');
    });
  }
  void taskAction(RowData task, String action) {
    switch (action) {
      case 'done': complete(task); return;
      case 'done_photo': complete(task, withPhoto: true); return;
      case 'proof': openProof(task); return;
      case 'exchange': exchange(task); return;
      case 'transfer': requestChange(task, false); return;
      case 'postpone': requestChange(task, true); return;
    }
  }
  Future<void> reply(RowData offer, String decision) => act(() async {
    final status = await db.rpc('equify_reply_exchange', params: {'exchange_id': offer['id'], 'decision': decision});
    toast(status == 'accepted' ? 'Échange accepté. Les deux plannings sont à jour.' : 'Échange ${exchangeStates[status]?.toLowerCase() ?? status}.');
  });
  Future<void> setAbsence() async {
    final today = algerDay(DateTime.now());
    final date = await showDatePicker(context: context, initialDate: today, firstDate: today, lastDate: today.add(const Duration(days: 365)), helpText: 'Absent jusqu’au (inclus)');
    if (date == null || !mounted) return;
    await member(nameOf(uid), dayKey(date));
  }
  Future<void> member(String name, dynamic until) => act(() async {
    await db.rpc('equify_member', params: {'h': homeId, 'n': name, 'absent': until});
  });
  Future<void> activateChallengeRest() async {
    if (busy || homeId == null) return;
    final accepted = await showDialog<bool>(context: context, builder: (dialog) =>
      AlertDialog(title: const Text('Activer ton pass repos ?'),
        content: const Text('Tu seras en repos jusqu’au prochain cycle. Les tâches restantes seront redistribuées, si un autre membre est disponible. Le repos ne peut pas être annulé.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Activer')),
        ]));
    if (accepted != true || !mounted) return;
    await act(() async {
      final moved = await db.rpc('equify_activate_rest',params: {'h':homeId});
      toast('Repos actif · $moved corvée(s) redistribuée(s).');
    });
  }
  Future<void> setReward() async {
    final name = await prompt('Récompense du ${dateLabel(week)}', initial: data.rewards.firstOrNull?['label'] ?? '', label: 'Ex. choisir le film', max: 200);
    if (name == null || !mounted) return;
    await act(() async { await db.from('weekly_rewards').upsert({'household_id': homeId, 'week_start': dayKey(week), 'label': name}, onConflict: 'household_id,week_start'); });
  }

  Widget heading(String text) => Padding(padding: const EdgeInsets.fromLTRB(2, 20, 2, 8),
      child: Text(text, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)));
  Widget title(String text) => Text(text, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800));
  Widget tile(RowData task) => AssignmentTile(key: ValueKey(task['id']), task: task, title: titleOf(task['chore_id']),
      person: task['user_id'] == uid ? 'Moi' : nameOf(task['user_id']), mine: task['user_id'] == uid,
      pending: reserved.contains(task['id']), onAction: taskAction);
  void showDetail(_Detail next) => setState(() => detail = next);
  void selectTab(int next) => setState(() { tab = next; detail = null; });
  String get householdName => homes.where((h) => h['id'] == homeId).firstOrNull?['name'] as String? ?? 'Mon foyer';

  List<Widget> todayView() {
    final challenge = data.challenge.where((r) => r['user_id'] == uid).firstOrNull;
    final score = challenge ?? data.currentScores.where((r) => r['user_id'] == uid).firstOrNull;
    return [SimpleTodayView(day: algerDay(DateTime.now()), open: data.due,
      completed: data.doneToday, points: (score?['points'] as num?)?.toInt() ?? 0,
      pointsLabel: challenge == null ? 'cette semaine' : 'ce cycle',
      tile: tile, onPlanning: () { selectTab(1); if (week != weekNow()) changeWeek(weekNow()); })];
  }
  List<Widget> planningView() {
    final start = weekNow();
    final canPlan = !week.isBefore(start) && !week.isAfter(start.add(const Duration(days: 49)));
    return [title('Planning'), const SizedBox(height: 12),
      WeekNavigator(week: week, onWeek: changeWeek),
      if (admin) ...[
        const SizedBox(height: 8),
        if (data.chores.isEmpty)
          FilledButton.icon(onPressed: () => showDetail(_Detail.catalogue),
            icon: const Icon(Icons.add), label: const Text('Ajouter des tâches'))
        else if (canPlan)
          FilledButton.icon(onPressed: plan, icon: const Icon(Icons.auto_awesome_outlined),
            label: const Text('Répartir la semaine')),
        if (data.chores.any((c) => c['active'] == true))
          OutlinedButton.icon(
            onPressed: () => showPlannerSimulation(context, data, week),
            icon: const Icon(Icons.calculate_outlined),
            label: const Text('Simuler en C')),
        if (data.chores.isNotEmpty) Align(alignment: Alignment.centerLeft,
          child: TextButton(onPressed: () => showDetail(_Detail.catalogue), child: const Text('Gérer les tâches'))),
      ],
      const SizedBox(height: 12),
      WeeklyAgenda(key: ValueKey(homeId), tasks: data.week, userId: uid, tile: tile),
    ];
  }
  List<Widget> catalogueView() => [
    if (admin) FilledButton.icon(onPressed: () => editChore(), icon: const Icon(Icons.add),
      label: const Text('Nouvelle tâche')),
    const SizedBox(height: 8),
    if (data.chores.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('Ajoute les tâches de ton foyer.')),
    for (final chore in data.chores) Card(child: ListTile(
      title: Text(chore['title'] as String),
      subtitle: Text('${chore['difficulty']} pts · ${{'once': 'Une fois', 'daily': 'Tous les jours', 'weekly': 'Chaque semaine'}[chore['frequency']]}'),
      onTap: admin ? () => editChore(chore) : null,
      trailing: admin ? Switch(value: chore['active'] as bool, onChanged: (v) => act(() async {
        await db.from('chores').update({'active': v}).eq('id', chore['id']);
      })) : null,
    )),
  ];
  Widget exchangeCard(RowData e) => ExchangeCard(exchange: e, userId: uid, titleOf: titleOf, nameOf: nameOf, onReply: (v) => reply(e, v));
  Widget requestCard(RowData r) {
    final transfer = r['kind'] == 'swap', pending = r['status'] == 'pending';
    final allowed = pending && (transfer ? r['target_user_id'] == uid : admin);
    final task = r['task'] as RowData?;
    final done = task?['completed_at'] != null;
    final detail = transfer ? 'Vers ${nameOf(r['target_user_id'])}' : 'Report au ${dateLabel(dueDay(r['proposed_due_at'] as String))}';
    final state = {'pending': 'En attente', 'accepted': 'Accepté', 'rejected': 'Refusé'}[r['status']] ?? '';
    Future<void> decide(bool yes) => act(() async { await db.rpc('equify_decide', params: {'r': r['id'], 'accept': yes}); });
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${transfer ? 'Transfert' : 'Report'} · ${titleOf(task?['chore_id'])}', style: Theme.of(context).textTheme.titleMedium),
      Text('${nameOf(r['requester_id'])} · $detail · $state'),
      if (allowed) Wrap(spacing: 8, children: [TextButton(onPressed: done ? null : () => decide(true), child: const Text('Accepter')),
        TextButton(onPressed: () => decide(false), child: const Text('Refuser'))]),
    ])));
  }
  int get pendingRequestsCount => data.exchanges.where((e) => e['recipient_id'] == uid && e['status'] == 'pending').length +
    data.requests.where((r) => r['status'] == 'pending' &&
      (r['kind'] == 'swap' ? r['target_user_id'] == uid : admin)).length;

  List<Widget> homeView() => [
    title(householdName),
    const SizedBox(height: 4),
    Text('${data.members.length} membre(s)', style: Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant)),
    const SizedBox(height: 16),
    const RoomHero(height: 182),
    const SizedBox(height: 16),
    if (admin) FilledButton.icon(onPressed: invite, icon: const Icon(Icons.person_add_alt),
      label: const Text('Inviter des membres')),
    if (admin && data.members.length < 4)
      Padding(padding: const EdgeInsets.only(top: 8), child: Text(
        'Invite encore ${4 - data.members.length} personne(s).',
        style: Theme.of(context).textTheme.bodySmall)),
    const SizedBox(height: 12),
    Card(child: Column(children: [
      SimpleLink(icon: Icons.people_outline, title: 'Membres et paramètres', onTap: () => showDetail(_Detail.manage)),
      const Divider(),
      SimpleLink(icon: Icons.emoji_events_outlined, title: 'Classement', onTap: () => showDetail(_Detail.ranking)),
      const Divider(),
      SimpleLink(icon: Icons.swap_horiz, title: 'Demandes et échanges', count: pendingRequestsCount,
        onTap: () => showDetail(_Detail.requests)),
    ])),
    const SizedBox(height: 18),
    OutlinedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(
      builder: (_) => LocalLoans(prefs: widget.prefs))), child: const Text('Prêts et emprunts')),
  ];
  List<Widget> manageView() {
    final until = me?['absent_until'] as String?;
    final away = until != null && until.compareTo(dayKey(algerDay(DateTime.now()))) >= 0;
    return [
      heading('Membres'),
      Card(child: Column(children: [
        for (final m in data.members) ListTile(
          leading: CircleAvatar(child: Text((m['display_name'] as String).isEmpty ? '?' : (m['display_name'] as String).characters.first.toUpperCase())),
          title: Text('${m['display_name']}${m['user_id'] == uid ? ' (moi)' : ''}'),
          subtitle: Text(m['role'] == 'admin' ? 'Administrateur' : 'Membre')),
      ])),
      if (admin) Padding(padding: const EdgeInsets.only(top: 8), child: OutlinedButton.icon(
        onPressed: invite, icon: const Icon(Icons.person_add_alt), label: const Text('Inviter des membres'))),
      heading('Paramètres'),
      Card(child: Column(children: [
        if (admin) SwitchListTile(
          title: const Text('Planning automatique'),
          subtitle: const Text('Dimanche, 20 h'),
          value: autoPlan, onChanged: (v) => act(() async {
            await db.from('households').update({'auto_plan': v}).eq('id', homeId!);
            toast(v ? 'Planning automatique activé' : 'Planning automatique désactivé');
          })),
        if (admin) const Divider(),
        SimpleLink(icon: Icons.event_busy_outlined, title: away ? 'Absent jusqu’au ${dateLabel(DateTime.parse(until), year: true)}' : 'Déclarer une absence',
          onTap: setAbsence),
        if (away) TextButton(onPressed: () => member(nameOf(uid), null), child: const Text('Je suis disponible')),
        const Divider(),
        SimpleLink(icon: Icons.person_outline, title: 'Changer mon prénom', onTap: () async {
          final n = await prompt('Mon prénom', initial: nameOf(uid), max: 60);
          if (n != null && mounted) await member(n, until);
        }),
      ])),
      heading('Autres foyers'),
      Card(child: Column(children: [
        SimpleLink(icon: Icons.add_home_outlined, title: 'Créer un foyer', onTap: createHome),
        const Divider(),
        SimpleLink(icon: Icons.group_add_outlined, title: 'Rejoindre un foyer', onTap: joinHome),
      ])),
    ];
  }
  List<Widget> rankingView() => [
    ChallengeCard(rows: data.challenge,userId: uid,onRest: activateChallengeRest,busy: busy),
    heading('Historique hebdomadaire'),
    WeekNavigator(week: week, onWeek: changeWeek),
    const SizedBox(height: 8),
    if (data.scores.isEmpty) const Text('Aucun point cette semaine.'),
    Card(child: Column(children: [
      for (final s in data.scores) ListTile(leading: CircleAvatar(child: Text('${s['place']}')),
        title: Text('${s['display_name']}${s['user_id'] == uid ? ' (moi)' : ''}'),
        subtitle: Text('${s['completed_count']} tâche(s) terminée(s)'),
        trailing: Text('${s['points']} pts', style: Theme.of(context).textTheme.titleMedium)),
      if (data.rewards.isNotEmpty) ListTile(leading: const Icon(Icons.emoji_events_outlined),
        title: const Text('Récompense'), subtitle: Text(data.rewards.first['label'] as String)),
      if (admin) Padding(padding: const EdgeInsets.all(8), child: TextButton(onPressed: setReward,
        child: Text(data.rewards.isEmpty ? 'Définir une récompense' : 'Modifier la récompense'))),
    ])),
  ];
  List<Widget> requestsView() {
    final pending = data.exchanges.where((e) => e['status'] == 'pending');
    final closed = data.exchanges.where((e) => e['status'] != 'pending');
    final pendingRequests = data.requests.where((r) => r['status'] == 'pending');
    final olderRequests = data.requests.where((r) => r['status'] != 'pending');
    return [
      if (pending.isEmpty && pendingRequests.isEmpty)
        const Padding(padding: EdgeInsets.symmetric(vertical: 32), child: Center(child: Text('Aucune demande en attente.'))),
      ...pending.map(exchangeCard),
      ...pendingRequests.map(requestCard),
      if (closed.isNotEmpty || olderRequests.isNotEmpty) ExpansionTile(
        title: const Text('Historique'), children: [...closed.map(exchangeCard), ...olderRequests.map(requestCard)]),
    ];
  }
  Future<void> markRead([String? id]) => act(() async {
    final query = db.from('equify_notifications').update({'read_at': DateTime.now().toUtc().toIso8601String()})
      .eq('household_id', homeId!).eq('user_id', uid).isFilter('read_at', null);
    if (id == null) { await query; } else { await query.eq('id', id); }
  });
  List<Widget> alertsView() {
    final unread = data.notifications.where((n) => n['read_at'] == null).toList();
    final read = data.notifications.where((n) => n['read_at'] != null).toList();
    Widget notification(RowData n) {
      final fresh = n['read_at'] == null;
      final icon = switch (n['kind']) {'assignment' => Icons.task_alt, 'exchange' => Icons.swap_horiz, 'request' => Icons.event_note, _ => Icons.notifications_outlined};
      final instant = DateTime.parse(n['created_at'] as String);
      return Card(child: ListTile(
        leading: CircleAvatar(child: Icon(icon)),
        title: Text(n['title'] as String, style: TextStyle(fontWeight: fresh ? FontWeight.w700 : FontWeight.normal)),
        subtitle: Text('${n['body']} · ${dateLabel(algerDay(instant))}'),
        trailing: fresh ? IconButton(tooltip: 'Marquer comme lue', onPressed: () => markRead(n['id'] as String), icon: const Icon(Icons.mark_email_read_outlined)) : null,
      ));
    }
    return [
      if (unread.isNotEmpty) Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: () => markRead(), icon: const Icon(Icons.done_all), label: const Text('Tout marquer comme lu'))),
      if (unread.isEmpty && read.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Text('Aucune notification pour le moment.')),
      if (unread.isNotEmpty) ...[heading('Non lues · ${unread.length}'), ...unread.map(notification)],
      if (read.isNotEmpty) ...[heading('Lues récemment'), ...read.map(notification)],
      const SizedBox(height: 12), OutlinedButton.icon(onPressed: () => setState(() { tab = 2; detail = _Detail.requests; }), icon: const Icon(Icons.groups_outlined), label: const Text('Voir les demandes du foyer'))
    ];
  }
  List<Widget> settings() => [ListTile(leading: const Icon(Icons.person_outline), title: Text(db.auth.currentUser?.email ?? 'Compte')),
    SwitchListTile(title: const Text('Notifications système'),
      subtitle: Text(!push.available ? 'Firebase non configuré dans cette version.' : pushStatus ?? 'Sur ce téléphone, même si Equify est fermé.'),
      value: pushEnabled, onChanged: !push.available || pushBusy ? null : (v) { if (v) { syncPush(request: true); } else { disablePush(); } }),
    SwitchListTile(title: const Text('Mode sombre'), value: widget.dark, onChanged: widget.onTheme),
    ListTile(leading: const Icon(Icons.ondemand_video_outlined), title: const Text('Revoir le tutoriel vidéo'),
      subtitle: const Text('Découvrir les fonctions d’Equify'),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (routeContext) =>
        TutorialVideoPage(replay: true, onClose: () => Navigator.of(routeContext).pop())))),
    ListTile(leading: const Icon(Icons.inventory_2_outlined), title: const Text('Mes prêts et emprunts'), subtitle: const Text('Carnet local partagé sur cet appareil'),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LocalLoans(prefs: widget.prefs)))),
    ListTile(leading: const Icon(Icons.logout), title: const Text('Se déconnecter'), onTap: pushBusy ? null : () async {
      try { if (push.available && pushEnabled) { await push.unregister(widget.prefs, uid); await widget.prefs.setBool(push.preference(uid), false); } await db.auth.signOut(); } catch (e) { toast(problem(e)); }
    }),
  ];
  @override
  Widget build(BuildContext context) {
    final knownHome = homes.any((h) => h['id'] == homeId);
    final List<Widget> content;
    final settingsOpen = detail == _Detail.settings;
    final screenTitle = switch (detail) {
      _Detail.alerts => 'Alertes', _Detail.settings => 'Réglages',
      _Detail.catalogue => 'Mes tâches du foyer', _Detail.ranking => 'Classement',
      _Detail.requests => 'Demandes', _Detail.manage => 'Gérer le foyer',
      null => null,
    };
    if (settingsOpen) { content = settings(); }
    else if (error != null) { content = [title('Connexion interrompue'), Text(error!), FilledButton(onPressed: refresh, child: const Text('Réessayer'))]; }
    else if (loading) { content = [const SizedBox(height: 48), const Center(child: CircularProgressIndicator())]; }
    else if (homeId == null) { content = [
      const SizedBox(height: 12),
      const RoomHero(height: 244),
      const SizedBox(height: 24),
      title('Bienvenue'),
      const SizedBox(height: 8),
      const Text('Crée ton foyer ou rejoins tes proches.'),
      const SizedBox(height: 24),
      FilledButton.icon(onPressed: createHome, icon: const Icon(Icons.add), label: const Text('Créer un foyer')),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: joinHome, child: const Text('J’ai un code d’invitation')),
    ]; }
    else if (detail != null) { content = switch (detail!) {
      _Detail.alerts => alertsView(), _Detail.settings => settings(), _Detail.catalogue => catalogueView(),
      _Detail.ranking => rankingView(), _Detail.requests => requestsView(), _Detail.manage => manageView(),
    }; }
    else { content = switch (tab) { 0 => todayView(), 1 => planningView(), _ => homeView() }; }
    final unread = data.notifications.where((n) => n['read_at'] == null).length;
    return PopScope(
      canPop: detail == null,
      onPopInvokedWithResult: (popped, _) { if (!popped && detail != null) setState(() => detail = null); },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: detail != null ? BackButton(onPressed: () => setState(() => detail = null)) : null,
          title: screenTitle == null ? const EquifyWordmark() : Text(screenTitle),
          actions: [
            if (detail == null && knownHome)
              IconButton(tooltip: 'Alertes', onPressed: () => showDetail(_Detail.alerts),
                icon: Badge.count(count: unread, isLabelVisible: unread > 0, child: const Icon(Icons.notifications_outlined))),
            if (detail == null)
              IconButton(tooltip: 'Réglages', icon: const Icon(Icons.account_circle_outlined),
                onPressed: () => showDetail(_Detail.settings)),
          ],
        ),
        body: RoomBackdrop(child: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640),
          child: Column(children: [
            if (writing) const LinearProgressIndicator(),
            if (knownHome && detail == null && homes.length > 1)
              Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: DropdownButton<String>(value: homeId,
                isExpanded: true, items: [for (final h in homes) DropdownMenuItem(value: h['id'] as String, child: Text(h['name'] as String))],
                onChanged: busy ? null : (next) {
                  if (next == null || next == homeId) return;
                  setState(() { homeId = next; data = const HouseholdData(); });
                  refresh();
                })),
            Expanded(child: RefreshIndicator(onRefresh: () async { if (!busy) await refresh(); },
              child: IgnorePointer(ignoring: busy && !settingsOpen,
                child: ListView(key: PageStorageKey('$homeId/$tab/$detail'), physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 24), children: content))),
            ),
          ]),
        )))),
        bottomNavigationBar: detail == null && knownHome ? EquifyNavigation(
          index: tab, pending: pendingRequestsCount, onChanged: selectTab) : null,
      ),
    );
  }
}
