import 'package:elytra/core/meal_time.dart';
import 'package:elytra/features/chat/chat_history_rebuild.dart';
import 'package:elytra/features/chat/chat_history_repository.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_lookup.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/chat_fixtures.dart';
import '../helpers/recipe_fixtures.dart';

class FakeHistoryRepo implements ChatHistoryRepository {
  ChatSessionRow? latest;
  List<Map<String, dynamic>> rows = [];
  int deleteCalls = 0;

  @override
  Future<ChatSessionRow?> latestSession() async => latest;
  @override
  Future<List<Map<String, dynamic>>> recentMessages(String sessionId, {int limit = 60}) async => rows;
  @override
  Future<void> deleteAll() async => deleteCalls++;
}

const today = '2026-12-04';

RestoredChat rebuild(List<Map<String, dynamic>> rows, Map<String, LookupResult> recipes,
        {MealType meal = MealType.lunch, List<Allergen> allergens = const []}) =>
    rebuildChat(rows, recipes, sessionId: 's', today: today, meal: meal, allergens: allergens);

void main() {
  test('H2 hai lượt gợi ý hôm nay: chỉ lượt mới nhất có hành động; rejected từ tin user gần nhất', () {
    final rows = [
      userRow('Gợi ý món', at: '2026-12-04T05:00:00Z', intent: 'recommend'),
      botRow(intent: 'recommend', ids: ['a', 'b'], at: '2026-12-04T05:00:05Z'),
      userRow('', at: '2026-12-04T05:01:00Z', intent: 'recommend', rejected: ['a']),
      botRow(intent: 'recommend', ids: ['c'], at: '2026-12-04T05:01:05Z'),
    ];
    final r = rebuild(rows, found(['a', 'b', 'c']));
    final bots = r.turns.whereType<AssistantTurn>().toList();
    expect(bots.map((b) => b.actionable), [false, true]);
    expect(r.currentRecipe!.id, 'c');
    expect(r.rejectedIds, ['a']);
    expect(r.turns.whereType<UserTurn>().last.text, 'Gợi ý món'); // content rỗng → nhãn theo intent
    expect(r.turns.whereType<DateDivider>(), isEmpty);
  });

  test('H3 phiên hôm qua: vạch ngày, rejected rỗng, giữ session, không hành động', () {
    final rows = [
      userRow('x', at: '2026-12-03T12:00:00Z', rejected: ['a']),
      botRow(intent: 'recommend', ids: ['b'], at: '2026-12-03T12:00:05Z'),
    ];
    final r = rebuild(rows, found(['b']));
    expect(r.turns.first, isA<DateDivider>());
    expect((r.turns.first as DateDivider).date, '2026-12-03');
    expect(r.rejectedIds, isEmpty);
    expect(r.sessionId, 's');
    expect(r.currentRecipe, isNull);
  });

  test('vạch ngày theo giờ VN: 17:30Z ngày 3 là ngày 4 ở VN', () {
    final rows = [botRow(intent: 'out_of_scope', at: '2026-12-03T17:30:00Z')];
    expect(rebuild(rows, {}).turns.whereType<DateDivider>(), isEmpty);
  });

  test('H4/H11 món gỡ và món lỗi', () {
    final rows = [botRow(intent: 'recommend', ids: ['a', 'g', 'f'], at: '2026-12-04T05:00:00Z')];
    final r = rebuild(rows, {
      'a': LookupFound(recipe(id: 'a')),
      'g': const LookupGone(),
      'f': const LookupFailed(),
    });
    final cards = (r.turns.single as AssistantTurn).cards;
    expect(cards[1], isA<CardGone>());
    expect(cards[2], isA<CardFailed>());
  });

  test('H5 đủ loại tin', () {
    final rows = [
      botRow(intent: 'recommend', budgetStatus: 'goal_reached', at: '2026-12-04T01:00:00Z'),
      botRow(intent: 'nutrition', recipeId: 'a', fallback: true, at: '2026-12-04T01:01:00Z'),
      botRow(loggedItemId: 'li1', at: '2026-12-04T01:02:00Z'),
      botRow(intent: 'out_of_scope', at: '2026-12-04T01:03:00Z'),
    ];
    final r = rebuild(rows, {'a': LookupFound(recipe(id: 'a', allergens: {1}))},
        allergens: [const Allergen(id: 1, nameVi: 'Sữa')]);
    final k = r.turns.whereType<AssistantTurn>().toList();
    expect(k.map((t) => t.kind), [
      AssistantKind.goalReached,
      AssistantKind.nutrition,
      AssistantKind.logged,
      AssistantKind.outOfScope,
    ]);
    expect(k[1].fallback, isTrue);
    expect(k[1].info!.allergens, ['Sữa']);
    expect(k.every((t) => t.restored), isTrue);
  });

  test('H6 tin lạ bị bỏ qua', () {
    final rows = [
      {'role': 'system', 'content': 'x', 'created_at': '2026-12-04T01:00:00Z'},
      {'role': 'assistant', 'content': 42, 'metadata': null, 'created_at': '2026-12-04T01:00:01Z'},
      {'role': 'assistant', 'content': 'ok', 'metadata': 'rác', 'created_at': 'không phải ngày'},
      botRow(intent: 'out_of_scope', at: '2026-12-04T01:00:02Z'),
    ];
    expect(rebuild(rows, {}).turns, hasLength(1));
  });

  test('H7 recipeIdsIn gộp, không lặp', () {
    final rows = [
      botRow(intent: 'recommend', ids: ['a', 'b'], at: '2026-12-04T01:00:00Z'),
      botRow(intent: 'recommend', ids: ['b', 'c'], at: '2026-12-04T01:01:00Z'),
      botRow(intent: 'nutrition', recipeId: 'a', at: '2026-12-04T01:02:00Z'),
    ];
    expect(recipeIdsIn(rows), {'a', 'b', 'c'});
  });

  test('H16 món đầu đã gỡ hoặc lỗi: không hành động, currentRecipe null', () {
    final rows = [botRow(intent: 'recommend', ids: ['x', 'b'], at: '2026-12-04T05:00:00Z')];
    for (final bad in <LookupResult>[const LookupGone(), const LookupFailed()]) {
      final r = rebuild(rows, {'x': bad, 'b': LookupFound(recipe(id: 'b'))});
      expect(r.turns.whereType<AssistantTurn>().any((t) => t.actionable), isFalse);
      expect(r.currentRecipe, isNull);
    }
  });

  test('H12 gợi ý hôm nay rồi đã ghi: không hành động', () {
    final rows = [
      botRow(intent: 'recommend', ids: ['a'], at: '2026-12-04T01:00:00Z'),
      botRow(loggedItemId: 'x', at: '2026-12-04T01:01:00Z'),
    ];
    expect(rebuild(rows, found(['a'])).currentRecipe, isNull);
  });

  test('H13 thẻ bữa trưa, đang chọn bữa tối: chỉ xem, rejected rỗng', () {
    final rows = [
      userRow('x', at: '2026-12-04T05:00:00Z', intent: 'recommend', rejected: ['z']),
      botRow(intent: 'recommend', ids: ['a'], mealType: 'lunch', at: '2026-12-04T05:00:05Z'),
    ];
    final r = rebuild(rows, found(['a']), meal: MealType.dinner);
    expect(r.currentRecipe, isNull);
    expect(r.rejectedIds, isEmpty);
  });

  test('H14 tin user recommend gần nhất có rejected rỗng thì rejected rỗng', () {
    final rows = [
      userRow('x', at: '2026-12-04T05:00:00Z', intent: 'recommend', rejected: ['a']),
      botRow(intent: 'recommend', ids: ['b'], at: '2026-12-04T05:00:05Z'),
      userRow('y', at: '2026-12-04T05:01:00Z', intent: 'recommend', rejected: []),
      botRow(intent: 'recommend', ids: ['c'], at: '2026-12-04T05:01:05Z'),
    ];
    expect(rebuild(rows, found(['b', 'c'])).rejectedIds, isEmpty);
  });

  test('H15 lượt lưu 10 id: chỉ tra và dựng 4 id đầu', () {
    final ids = [for (var i = 0; i < 10; i++) 'r$i'];
    final rows = [botRow(intent: 'recommend', ids: ids, at: '2026-12-04T01:00:00Z')];
    expect(recipeIdsIn(rows), {'r0', 'r1', 'r2', 'r3'});
    final r = rebuild(rows, found(ids.take(4).toList()));
    expect((r.turns.single as AssistantTurn).cards, hasLength(4));
  });

  test('H1/H7 loader: không phiên → empty; có phiên → resolve đúng 1 lần', () async {
    final hr = FakeHistoryRepo();
    var calls = 0;
    final loader = ChatHistoryLoader(
      repo: hr,
      resolve: (ids) async {
        calls++;
        return {for (final id in ids) id: LookupFound(recipe(id: id, allergens: {1}))};
      },
      allergens: () => const [Allergen(id: 1, nameVi: 'Sữa')],
    );
    expect((await loader.restore(today: today, meal: MealType.lunch)).sessionId, isNull);
    expect(calls, 0);
    hr.latest = const ChatSessionRow(id: 's');
    hr.rows = [botRow(intent: 'recommend', ids: ['a', 'a'], at: '2026-12-04T01:00:00Z')];
    final r = await loader.restore(today: today, meal: MealType.lunch);
    expect(calls, 1);
    expect(r.sessionId, 's');
    hr.rows = [botRow(intent: 'nutrition', recipeId: 'n', at: '2026-12-04T01:00:00Z')];
    final n = await loader.restore(today: today, meal: MealType.lunch);
    expect((n.turns.single as AssistantTurn).info!.allergens, ['Sữa']);
    await loader.deleteAll();
    expect(hr.deleteCalls, 1);
  });

  test('tin user có metadata null bị bỏ qua (spec §5.4)', () {
    final rows = [
      {'role': 'user', 'content': 'lạ', 'metadata': null, 'created_at': '2026-12-04T05:00:00Z'},
      userRow('Gợi ý món', at: '2026-12-04T05:00:01Z', intent: 'recommend'),
      botRow(intent: 'recommend', ids: ['a'], at: '2026-12-04T05:00:05Z'),
    ];
    final r = rebuild(rows, found(['a']));
    expect(r.turns.whereType<UserTurn>().map((u) => u.text), ['Gợi ý món']);
  });

  test('ghép rejected bỏ qua dòng trợ lý không nhận ra', () {
    final rows = [
      userRow('', at: '2026-12-04T05:00:00Z', intent: 'recommend', rejected: ['x']),
      // Dòng lạ (intent không biết) mang bữa khác: không được dùng để ghép
      botRow(intent: 'unknown', mealType: 'dinner', at: '2026-12-04T05:00:03Z'),
      botRow(intent: 'recommend', ids: ['a'], mealType: 'lunch', at: '2026-12-04T05:00:05Z'),
    ];
    final r = rebuild(rows, found(['a']));
    expect(r.rejectedIds, ['x']);
  });

  test('tin user recommend hôm qua có rejected: không giữ rejected sang hôm nay', () {
    final rows = [
      userRow('', at: '2026-12-03T12:00:00Z', intent: 'recommend', rejected: ['a']),
      botRow(intent: 'recommend', ids: ['b'], at: '2026-12-03T12:00:05Z'),
    ];
    expect(rebuild(rows, found(['b'])).rejectedIds, isEmpty);
  });

  test('phiên kéo từ hôm qua sang hôm nay: chỉ lượt hôm nay có hành động, có vạch ngày', () {
    final rows = [
      userRow('Gợi ý món', at: '2026-12-03T12:00:00Z', intent: 'recommend'),
      botRow(intent: 'recommend', ids: ['a'], at: '2026-12-03T12:00:05Z'),
      userRow('Gợi ý món', at: '2026-12-04T05:00:00Z', intent: 'recommend'),
      botRow(intent: 'recommend', ids: ['b'], at: '2026-12-04T05:00:05Z'),
    ];
    final r = rebuild(rows, found(['a', 'b']));
    expect(r.turns.whereType<DateDivider>().map((d) => d.date), ['2026-12-03', '2026-12-04']);
    expect(r.turns.whereType<AssistantTurn>().map((t) => t.actionable), [false, true]);
    expect(r.currentRecipe!.id, 'b');
  });

  test('đạt mục tiêu sau lượt gợi ý: thẻ trước không còn hành động', () {
    final rows = [
      botRow(intent: 'recommend', ids: ['a'], at: '2026-12-04T05:00:00Z'),
      botRow(intent: 'recommend', budgetStatus: 'goal_reached', at: '2026-12-04T05:10:00Z'),
    ];
    final r = rebuild(rows, found(['a']));
    expect(r.turns.whereType<AssistantTurn>().where((t) => t.actionable), isEmpty);
    expect(r.currentRecipe, isNull);
  });

  test('tin user accept rỗng hiện "Ăn món này"', () {
    final rows = [userRow('', at: '2026-12-04T05:00:00Z', intent: 'accept')];
    expect(rebuild(rows, {}).turns.whereType<UserTurn>().single.text, 'Ăn món này');
  });

  test('đã ghi rồi gợi ý mới: lượt gợi ý mới có hành động', () {
    final rows = [
      botRow(intent: 'recommend', ids: ['a'], at: '2026-12-04T05:00:00Z'),
      botRow(loggedItemId: 'li1', at: '2026-12-04T05:01:00Z'),
      botRow(intent: 'recommend', ids: ['b'], at: '2026-12-04T05:02:00Z'),
    ];
    final r = rebuild(rows, found(['a', 'b']));
    expect(r.turns.whereType<AssistantTurn>().where((t) => t.actionable).single.recipeId, 'b');
    expect(r.currentRecipe!.id, 'b');
  });
  test('ngoài phạm vi sau lượt gợi ý: thẻ không còn hành động (khớp lúc chat trực tiếp)', () {
    final rows = [
      botRow(intent: 'recommend', ids: ['a'], at: '2026-12-04T05:00:00Z'),
      botRow(intent: 'out_of_scope', at: '2026-12-04T05:01:00Z'),
    ];
    final r = rebuild(rows, found(['a']));
    expect(r.turns.whereType<AssistantTurn>().where((t) => t.actionable), isEmpty);
    expect(r.currentRecipe, isNull);
  });

  test('hỏi cách nấu sau lượt gợi ý: thẻ vẫn hành động', () {
    final rows = [
      botRow(intent: 'recommend', ids: ['a'], at: '2026-12-04T05:00:00Z'),
      botRow(intent: 'how_to_cook', recipeId: 'a', at: '2026-12-04T05:01:00Z'),
    ];
    final r = rebuild(rows, found(['a']));
    expect(r.turns.whereType<AssistantTurn>().where((t) => t.actionable).single.recipeId, 'a');
    expect(r.currentRecipe!.id, 'a');
  });
}
