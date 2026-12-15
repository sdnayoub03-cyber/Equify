import 'package:flutter_test/flutter_test.dart';
import 'package:equify/planner.dart';
import 'package:equify/household_data.dart';

void main() {
  test('Exchange candidates exclude own, completed and reserved assignments', () {
    final tasks = <RowData>[
      {'id':'1','user_id':'me','completed_at':null},
      {'id':'2','user_id':'them','completed_at':null},
      {'id':'3','user_id':'them','completed_at':'2026-12-01'},
      {'id':'4','user_id':'them','completed_at':null},
    ];
    final candidates = exchangeChoices(tasks,'me',{'4'});
    expect(candidates.map((r)=>r['id']), ['2']);
  });
  test('Pages combine without truncation', () async {
    final source = List.generate(401, (i)=>{'id':i});
    final loaded = await loadPages((a,b) async => source.skip(a).take(b-a+1).toList());
    expect(loaded.length, 401);
    expect(loaded.last['id'], 400);
  });
}
