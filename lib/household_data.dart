import 'package:supabase_flutter/supabase_flutter.dart';
import 'calendar.dart';

typedef RowData = Map<String, dynamic>;
typedef PageQuery = Future<dynamic> Function(int first, int last);

List<RowData> asRows(dynamic value) => (value as List)
    .map((row) => Map<String, dynamic>.from(row as Map)).toList();

Future<List<RowData>> loadPages(PageQuery query, {int size = 200}) async {
  final all = <RowData>[];
  for (int first = 0; ; first += size) {
    final page = asRows(await query(first, first + size - 1));
    all.addAll(page);
    if (page.length < size) return all;
  }
}

class HouseholdData {
  const HouseholdData({this.members = const [], this.chores = const [], this.week = const [],
    this.due = const [], this.doneToday = const [], this.scores = const [], this.currentScores = const [],
    this.requests = const [], this.exchanges = const [], this.rewards = const [], this.notifications = const [], this.challenge = const []});
  final List<RowData> members, chores, week, due, doneToday, scores, currentScores, requests, exchanges, rewards, notifications, challenge;
}

class HouseholdRepository {
  HouseholdRepository(this.db);
  final SupabaseClient db;
  Future<List<RowData>> homes() => loadPages((a, b) => db.from('households').select()
      .order('created_at').order('id').range(a, b));

  Future<List<RowData>> scores(String home, DateTime monday) => loadPages((a, b) =>
      db.rpc('equify_week_scores', params: {'h': home, 'w': dayKey(monday)})
          .order('place').order('display_name').order('user_id').range(a, b));

  Future<List<RowData>> challengeScores(String h) async {
    try {
      return await loadPages((a,b) => db.rpc('equify_challenge_scores', params: {'h':h})
          .order('points',ascending:false).order('display_name').order('user_id').range(a,b));
    } on PostgrestException {
      // Le reste de V15 fonctionne si la migration optionnelle est absente.
      return [];
    }
  }

  Future<List<RowData>> assignmentsFor(String h, DateTime week) {
    final from = startInstant(week).toIso8601String();
    final until = startInstant(week.add(const Duration(days: 7))).toIso8601String();
    return loadPages((a, b) => db.from('assignments').select().eq('household_id', h)
        .gte('due_at', from).lt('due_at', until).order('due_at').order('id').range(a, b));
  }

  Future<HouseholdData> load(String h, String user, DateTime week, DateTime today) async {
    final todayStart = startInstant(today).toIso8601String();
    final tomorrow = startInstant(today.add(const Duration(days: 1))).toIso8601String();
    final currentWeek = startOfWeek(today);
    final weekScores = scores(h, week);
    const requestFields = '*,task:assignments!assignment_requests_assignment_id_fkey(chore_id,due_at,completed_at)';
    const exchangeFields = '*,offered:assignments!equify_exchange_offer_fk(chore_id,due_at,base_points),'
        'requested:assignments!equify_exchange_request_fk(chore_id,due_at,base_points)';
    final lists = await Future.wait<List<RowData>>([
      loadPages((a, b) => db.from('household_members').select().eq('household_id', h).order('joined_at').order('user_id').range(a, b)),
      loadPages((a, b) => db.from('chores').select().eq('household_id', h).order('title').order('id').range(a, b)),
      assignmentsFor(h, week),
      loadPages((a, b) => db.from('assignments').select().eq('household_id', h).eq('user_id', user).isFilter('completed_at', null)
          .lt('due_at', tomorrow).order('due_at').order('id').range(a, b)),
      loadPages((a, b) => db.from('assignments').select().eq('household_id', h).eq('user_id', user)
          .gte('completed_at', todayStart).lt('completed_at', tomorrow).order('completed_at', ascending: false).order('id').range(a, b)),
      weekScores,
      currentWeek == week ? weekScores : scores(h, currentWeek),
      loadPages((a, b) => db.from('assignment_requests').select(requestFields).eq('household_id', h).eq('status', 'pending')
          .order('created_at', ascending: false).order('id').range(a, b)),
      db.from('assignment_requests').select(requestFields).eq('household_id', h).neq('status', 'pending')
          .order('created_at', ascending: false).order('id').limit(15),
      loadPages((a, b) => db.from('chore_exchanges').select(exchangeFields).eq('household_id', h).eq('status', 'pending')
          .order('created_at', ascending: false).order('id').range(a, b)),
      db.from('chore_exchanges').select(exchangeFields).eq('household_id', h).neq('status', 'pending')
          .order('created_at', ascending: false).order('id').limit(15),
      db.from('weekly_rewards').select().eq('household_id', h).eq('week_start', dayKey(week)),
      loadPages((a, b) => db.from('equify_notifications').select().eq('household_id', h).eq('user_id', user)
          .isFilter('read_at', null).order('created_at', ascending: false).order('id').range(a, b)),
      db.from('equify_notifications').select().eq('household_id', h).eq('user_id', user)
          .not('read_at', 'is', null).order('created_at', ascending: false).order('id').limit(50),
      challengeScores(h),
    ]);
    return HouseholdData(members: lists[0], chores: lists[1], week: lists[2], due: lists[3], doneToday: lists[4],
      scores: lists[5], currentScores: lists[6], requests: [...lists[7], ...lists[8]],
      exchanges: [...lists[9], ...lists[10]], rewards: lists[11], notifications: [...lists[12], ...lists[13]], challenge: lists[14]);
  }
}
