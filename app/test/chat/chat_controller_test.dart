import 'dart:async';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/features/chat/chat_controller.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/chat/chat_repository.dart';
import 'package:elytra/features/meal_logs/meal_log_models.dart';
import 'package:elytra/features/meal_logs/meal_log_repository.dart';
import 'package:elytra/features/meal_logs/request_keys.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/chat_fixtures.dart';
import '../helpers/fake_chat_history.dart';
import '../helpers/fake_chat_repository.dart';

void main() {
  late FakeChatRepository repo;
  late FakeChatHistory hist;
  late List<(MealLogItem, MealType)> loggedCalls;
  var clock = DateTime.utc(2026, 12, 4, 19);

  setUp(() {
    repo = FakeChatRepository()
      ..budget = const MealBudget(
          meal: MealType.dinner,
          status: BudgetStatus.ok,
          targetKcal: 700,
          baseKcal: 700,
          remainingKcal: 2000,
          dailyKcal: 2000);
    hist = FakeChatHistory();
    loggedCalls = [];
    clock = DateTime.utc(2026, 12, 4, 19);
  });

  ChatController make({RequestKeys? keys, LoggedSink? onLogged}) => ChatController(
      repo: repo,
      history: hist,
      meal: MealType.dinner,
      now: () => clock,
      keys: keys,
      slowAfter: const Duration(milliseconds: 5),
      historyGrace: Duration.zero,
      onLogged: onLogged ??
          (i, b, m, r) {
            loggedCalls.add((i, m));
            return AddResult(item: i, budget: b, replayed: r);
          });

  test('C1 mở chat: không gọi send, gọi mealBudget 1 lần, chip mặc định', () async {
    final c = make();
    await c.init();
    expect(repo.sent, isEmpty);
    expect(repo.budgetCalls, 1);
    expect(c.turns.single, isA<GreetingTurn>());
    expect(c.quickChips, [QuickChip.suggest, QuickChip.soup, QuickChip.protein]);
  });

  test('C1b/C2 session_id lưu lại; thiếu thì giữ nguyên', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([reply(recommendOk), reply(recommendLowFallbackSql)]);
    await c.suggest();
    expect(repo.sent[0].toBody().containsKey('session_id'), isFalse);
    await c.swap();
    expect(repo.sent[1].sessionId, 'a1b2');
    expect(c.sessionId, 'a1b2');
  });

  test('C3 đổi món tích luỹ, không trùng, quá 50 bỏ cũ nhất', () async {
    final c = make();
    await c.init();
    for (var i = 0; i < 52; i++) {
      repo.replies.add(recommendWith('r$i'));
    }
    await c.suggest();
    for (var i = 0; i < 51; i++) {
      await c.swap();
    }
    expect(c.rejectedIds, hasLength(50));
    expect(c.rejectedIds.first, 'r1');
    expect(c.rejectedIds.toSet(), hasLength(50));
  });

  test('gõ câu đổi món khi có thẻ: như Đổi món nhưng gửi kèm câu đã gõ', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([recommendWith('a'), recommendWith('b')]);
    await c.suggest();
    await c.sendText('doi mon khac di');
    final body = repo.sent[1].toBody();
    expect(body['rejected_recipe_ids'], ['a']);
    expect(body['message'], 'doi mon khac di');
    expect(c.rejectedIds, ['a']);
    expect(c.turns.whereType<UserTurn>().last.text, 'doi mon khac di');
  });

  test('gõ câu đổi món khi chưa có thẻ: gửi như thường, rejected rỗng', () async {
    final c = make();
    await c.init();
    repo.replies.add(recommendWith('a'));
    await c.sendText('doi mon khac di');
    expect(repo.sent.single.rejectedIds, isEmpty);
    expect(repo.sent.single.message, 'doi mon khac di');
  });

  test('gõ câu thường khi có thẻ: không thêm vào rejected', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([recommendWith('a'), recommendWith('b')]);
    await c.suggest();
    await c.sendText('món nước ít dầu');
    expect(repo.sent[1].rejectedIds, isEmpty);
  });

  test('C4 đổi bữa và trò chuyện mới reset rejected', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([recommendWith('a'), recommendWith('b')]);
    await c.suggest();
    await c.swap();
    await c.changeMeal(MealType.snack);
    expect(c.rejectedIds, isEmpty);
    expect(c.sessionId, isNotNull);
    expect(c.currentRecipe, isNull);
    expect(c.meal, MealType.snack);
    expect(c.turns.whereType<AssistantTurn>().where((t) => t.actionable), isEmpty);
    c.newConversation();
    expect(c.sessionId, isNull);
    expect(c.turns.single, isA<GreetingTurn>());
  });

  test('C5 ăn món này, mất mạng, gửi lại: cùng khoá, 1 món, không nhân đôi tin user',
      () async {
    final c = make();
    await c.init();
    repo.replies.addAll([recommendWith('a'), const ChatOffline(), reply(logged)]);
    await c.suggest();
    expect(await c.accept(), isNull);
    expect(c.turns.whereType<UserTurn>().last.failed, isTrue);
    final r = await c.retry();
    expect(r, isNotNull);
    expect(repo.sent[1].clientRequestId, repo.sent[2].clientRequestId);
    expect(repo.sent[1].clientRequestId, isNotNull);
    expect(loggedCalls, hasLength(1));
    expect(c.turns.whereType<UserTurn>().where((u) => u.text == 'Ăn món này'),
        hasLength(1));
  });

  test('C6 bấm Ăn món này 2 lần nhanh chỉ 1 request', () async {
    final c = make();
    await c.init();
    repo.replies.add(recommendWith('a'));
    await c.suggest();
    repo.gate = Completer();
    repo.replies.add(reply(logged));
    final f1 = c.accept();
    final f2 = c.accept();
    repo.gate!.complete();
    await Future.wait([f1, f2]);
    expect(repo.sent.where((s) => s.acceptedRecipeId != null), hasLength(1));
  });

  test('C6b ghi xong: thẻ mất hành động, currentRecipe null, dải đã ghi', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([recommendWith('a'), reply(logged)]);
    await c.suggest();
    final r = await c.accept();
    expect(r!.item.macros.kcal, 442);
    expect(loggedCalls.single.$2, MealType.dinner);
    expect(c.currentRecipe, isNull);
    expect(c.turns.whereType<AssistantTurn>().where((t) => t.actionable), isEmpty);
    expect(c.loggedKcal, 442);
    expect(c.loggedRemaining, 1218);
    await c.refreshBudget(); // sau Hoàn tác
    expect(c.loggedKcal, isNull);
    expect(repo.budgetCalls, 2);
    expect(c.currentRecipe, isNull);
  });

  test('C7 nấu thế nào / dinh dưỡng gửi intent + recipe_id của thẻ', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([recommendWith('a'), reply(howToCook), reply(nutrition)]);
    await c.suggest();
    await c.howToCook();
    await c.nutrition();
    expect(repo.sent[1].intent, ChatIntent.howToCook);
    expect(repo.sent[1].recipeId, 'a');
    expect(repo.sent[2].intent, ChatIntent.nutrition);
    expect(repo.sent[2].recipeId, 'a');
  });

  test('C8/C9 goal_reached và out_of_scope: không thẻ, chip mặc định', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([reply(goalReached), reply(outOfScope)]);
    await c.suggest();
    expect(c.currentRecipe, isNull);
    expect(c.quickChips, isNot(contains(QuickChip.swap)));
    await c.sendText('thời tiết hôm nay');
    expect((c.turns.last as AssistantTurn).kind, AssistantKind.outOfScope);
    expect(c.quickChips, [QuickChip.suggest, QuickChip.soup, QuickChip.protein]);
  });

  test('chip khi có món hiện tại: đổi / nấu / dinh dưỡng; chip mẫu gửi nhãn', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([recommendWith('a'), recommendWith('b')]);
    await c.suggest();
    expect(c.quickChips, [QuickChip.swap, QuickChip.howToCook, QuickChip.nutrition]);
    await c.sendText(QuickChip.soup.label);
    expect(repo.sent[1].message, 'Món nước, ít dầu mỡ');
    expect(c.turns.whereType<UserTurn>().map((u) => u.text),
        ['Gợi ý món', 'Món nước, ít dầu mỡ']);
  });

  test('C10/C11 fallback và sql vẫn hiện thẻ đủ số', () async {
    final c = make();
    await c.init();
    repo.replies.add(reply(recommendLowFallbackSql));
    await c.suggest();
    final a = c.turns.last as AssistantTurn;
    expect(a.fallback, isTrue);
    expect((a.cards.first as CardRecipe).r.kcal, 240.0);
    expect(a.actionable, isTrue);
  });

  test('C12 429 khoá đúng thời gian rồi tự mở', () async {
    final c = make();
    await c.init();
    repo.replies.add(const ChatRateLimited(Duration(seconds: 720)));
    await c.suggest();
    expect(c.lockedUntil, clock.add(const Duration(seconds: 720)));
    expect(c.canSend, isFalse);
    expect(c.lockRemaining, const Duration(seconds: 720));
    expect(c.turns.whereType<UserTurn>().single.failed, isFalse);
    await c.suggest();
    expect(repo.sent, hasLength(1));
    clock = clock.add(const Duration(seconds: 721));
    expect(c.canSend, isTrue);
    expect(c.lockRemaining, isNull);
    c.dispose();
  });

  test('C13 PROFILE_NOT_FOUND từ mealBudget khoá gửi', () async {
    repo.budgetError = const ChatProfileMissing();
    final c = make();
    await c.init();
    expect(c.profileMissing, isTrue);
    expect(c.canSend, isFalse);
    expect(c.budgetState, LoadState.profileMissing);
  });

  test('C14 RECIPE_NOT_FOUND: bubble báo, bỏ thẻ hiện tại', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([recommendWith('a'), const ChatRecipeNotFound()]);
    await c.suggest();
    await c.howToCook();
    final t = c.turns.last as AssistantTurn;
    expect(t.kind, AssistantKind.notice);
    expect(t.message, 'Món này không còn trên Elytra. Bạn thử hỏi món khác nhé.');
    expect(c.currentRecipe, isNull);
  });

  test('C15 401 gọi onUnauthorized', () async {
    var out = 0;
    final c = ChatController(
        repo: repo,
        history: hist,
        meal: MealType.lunch,
        now: () => clock,
        historyGrace: Duration.zero,
        onLogged: (i, b, m, r) => AddResult(item: i, budget: b, replayed: r),
        onUnauthorized: () async => out++);
    await c.init();
    repo.replies.add(const ChatUnauthorized());
    await c.suggest();
    expect(out, 1);
  });

  test('C16 mất mạng: bubble lỗi, gửi lại không thêm tin user', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([const ChatOffline(), reply(recommendOk)]);
    await c.sendText('Món nước');
    expect(c.turns.whereType<UserTurn>().single.failed, isTrue);
    await c.retry();
    expect(c.turns.whereType<UserTurn>(), hasLength(1));
    expect(c.turns.whereType<UserTurn>().single.failed, isFalse);
    expect(repo.sent[0], repo.sent[1]);
  });

  test('canRetry: chỉ bong bóng lỗi mới nhất khi còn request lỗi', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([const ChatOffline(), reply(recommendOk), const ChatOffline(), reply(recommendOk)]);
    await c.sendText('Món nước');
    final bubble = c.turns.whereType<UserTurn>().single;
    expect(c.canRetry(bubble), isTrue);
    // Hành động mới xoá request lỗi cũ: bong bóng cũ không còn gửi lại được.
    await c.sendText('Món khô');
    expect(c.canRetry(bubble), isFalse);
    // Lỗi tiếp: chỉ bong bóng lỗi mới nhất gửi lại được.
    await c.sendText('Món chay');
    final failed = c.turns.whereType<UserTurn>().where((u) => u.failed).toList();
    final latest = failed.last;
    expect(c.canRetry(latest), isTrue);
    expect(c.canRetry(bubble), isFalse);
    await c.retry();
    expect(c.canRetry(latest), isFalse);
    expect(c.turns.whereType<UserTurn>().any((u) => c.canRetry(u)), isFalse);
  });

  test('retry khi không có gì lỗi: null, không gửi', () async {
    final c = make();
    await c.init();
    expect(await c.retry(), isNull);
    expect(repo.sent, isEmpty);
  });

  test('C17 chữ rỗng hoặc > 500 ký tự không gửi', () async {
    final c = make();
    await c.init();
    await c.sendText('   ');
    await c.sendText('a' * 501);
    expect(repo.sent, isEmpty);
  });

  test('C18 chờ lâu bật slow, xong thì tắt', () async {
    final c = make();
    await c.init();
    repo.gate = Completer();
    repo.replies.add(reply(recommendOk));
    final f = c.suggest();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(c.slow, isTrue);
    repo.gate!.complete();
    await f;
    expect(c.slow, isFalse);
  });

  test('C19 is_favorite được đẩy sang onFavorites', () async {
    Map<String, bool>? seeded;
    final c = ChatController(
        repo: repo,
        history: hist,
        meal: MealType.lunch,
        now: () => clock,
        historyGrace: Duration.zero,
        onLogged: (i, b, m, r) => AddResult(item: i, budget: b, replayed: r),
        onFavorites: (m) => seeded = m);
    await c.init();
    repo.replies.add(reply(recommendOk));
    await c.suggest();
    expect(seeded, containsPair('8f1c', false));
  });

  test('lịch sử về muộn sau khi đã gửi thì bị bỏ; dispose huỷ timer', () async {
    hist.gate = Completer();
    hist.result = restoredWith(sessionId: 'old');
    final c = make();
    final f = c.init();
    await Future<void>.delayed(Duration.zero);
    repo.replies.add(reply(recommendOk));
    await c.suggest();
    hist.gate!.complete();
    await f;
    expect(c.sessionId, 'a1b2');
    c.dispose();
  });

  test('lịch sử khôi phục được áp dụng; lỗi thì failed và retryHistory', () async {
    hist.result = restoredWith(sessionId: 'old', rejectedIds: ['x']);
    final c = make();
    await c.init();
    expect(c.sessionId, 'old');
    expect(c.rejectedIds, ['x']);
    expect(c.turns.single, isA<UserTurn>());
    expect(c.historyState, LoadState.ready);

    hist.error = Exception('boom');
    final c2 = make();
    await c2.init();
    expect(c2.historyState, LoadState.failed);
    expect(c2.canSend, isTrue);
    hist.error = null;
    await c2.retryHistory();
    expect(c2.historyState, LoadState.ready);
    expect(c2.sessionId, 'old');
  });

  test('đang tải lịch sử trong thời gian ân hạn thì chưa gửi được', () async {
    hist.gate = Completer();
    final c = ChatController(
        repo: repo,
        history: hist,
        meal: MealType.lunch,
        now: () => clock,
        historyGrace: const Duration(seconds: 3),
        onLogged: (i, b, m, r) => AddResult(item: i, budget: b, replayed: r));
    final f = c.init();
    await Future<void>.delayed(Duration.zero);
    expect(c.canSend, isFalse);
    clock = clock.add(const Duration(seconds: 4));
    expect(c.canSend, isTrue);
    hist.gate!.complete();
    await f;
    c.dispose();
  });

  test('clearHistory: thành công thì như trò chuyện mới; lỗi thì ném và giữ nguyên',
      () async {
    final c = make();
    await c.init();
    repo.replies.add(recommendWith('a'));
    await c.suggest();
    hist.deleteError = Exception('x');
    await expectLater(c.clearHistory(), throwsException);
    expect(c.turns.length, 3);
    hist.deleteError = null;
    await c.clearHistory();
    expect(hist.deleteCalls, 2);
    expect(c.sessionId, isNull);
    expect(c.turns.single, isA<GreetingTurn>());
  });

  test('IDEMPOTENCY_CONFLICT: reset khoá, gửi lại dùng khoá mới', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([
      recommendWith('a'),
      const ChatFailed('IDEMPOTENCY_CONFLICT'),
      reply(logged),
    ]);
    await c.suggest();
    await c.accept();
    expect(c.turns.whereType<UserTurn>().last.failed, isTrue);
    await c.retry();
    expect(repo.sent[1].clientRequestId, isNot(repo.sent[2].clientRequestId));
  });

  test('đổi bữa khi lịch sử đang tải: vẫn khôi phục nhưng thẻ hết hành động', () async {
    hist.gate = Completer();
    final card = SuggestedRecipe(
        id: 'z',
        title: 'Món z',
        servings: 1,
        prepMinutes: 1,
        cookMinutes: 1,
        kcal: 1,
        proteinG: 1,
        carbsG: 1,
        fatG: 1);
    hist.result = restoredWith(
      sessionId: 'old',
      rejectedIds: ['x'],
      currentRecipe: card,
      turns: [
        const UserTurn('cũ'),
        AssistantTurn(
            kind: AssistantKind.recommend,
            message: 'm',
            cards: [CardRecipe(card)],
            actionable: true),
      ],
    );
    final c = make();
    final f = c.init();
    await Future<void>.delayed(Duration.zero);
    await c.changeMeal(MealType.snack);
    hist.gate!.complete();
    await f;
    expect(c.sessionId, 'old');
    expect(c.turns, hasLength(2));
    expect(c.turns.whereType<AssistantTurn>().where((t) => t.actionable), isEmpty);
    expect(c.currentRecipe, isNull);
    expect(c.rejectedIds, isEmpty);
  });

  test('lỗi mạng của request cũ sau đổi bữa: không đánh dấu failed, không retry',
      () async {
    final c = make();
    await c.init();
    repo.gate = Completer();
    repo.replies.add(const ChatOffline());
    final f = c.suggest();
    await Future<void>.delayed(Duration.zero);
    await c.changeMeal(MealType.snack);
    repo.gate!.complete();
    await f;
    expect(c.turns.whereType<UserTurn>().where((u) => u.failed), isEmpty);
    repo.gate = null;
    expect(await c.retry(), isNull);
    expect(repo.sent, hasLength(1));
  });

  test('RECIPE_NOT_FOUND của request cũ sau trò chuyện mới: không thêm notice',
      () async {
    final c = make();
    await c.init();
    repo.replies.add(recommendWith('a'));
    await c.suggest();
    repo.gate = Completer();
    repo.replies.add(const ChatRecipeNotFound());
    final f = c.howToCook();
    await Future<void>.delayed(Duration.zero);
    c.newConversation();
    repo.gate!.complete();
    await f;
    expect(c.turns.single, isA<GreetingTurn>());
  });

  test('offline: chỉ bật khi lỗi mạng còn chờ gửi lại', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([const ChatOffline(), reply(recommendOk), const ChatFailed('X')]);
    await c.sendText('Món nước');
    expect(c.offline, isTrue);
    await c.retry();
    expect(c.offline, isFalse);
    await c.suggest();
    expect(c.offline, isFalse);
  });

  test('chip sau câu trả lời: Ăn món này, câu chưa hỏi, đổi món; gợi ý mới thì về mặc định',
      () async {
    final c = make();
    await c.init();
    repo.replies.addAll([reply(recommendOk), reply(howToCook), reply(nutrition), recommendWith('b')]);
    await c.suggest();
    await c.howToCook();
    expect(c.quickChips, [QuickChip.accept, QuickChip.nutrition, QuickChip.swap]);
    await c.nutrition();
    expect(c.quickChips, [QuickChip.accept, QuickChip.howToCook, QuickChip.swap]);
    await c.swap();
    expect(c.quickChips, [QuickChip.swap, QuickChip.howToCook, QuickChip.nutrition]);
  });

  test('Ăn món này ghi đúng số phần server gợi ý (món vượt calo bữa)', () async {
    final c = make();
    await c.init();
    final half = {
      ...recommendOk,
      'suggested_recipes': [
        {...(recommendOk['suggested_recipes'] as List).first as Map, 'suggested_servings': 0.5},
      ],
    };
    repo.replies.addAll([reply(half), reply(logged)]);
    await c.suggest();
    await c.accept();
    final acc = repo.sent.singleWhere((r) => r.acceptedRecipeId != null);
    expect(acc.servings, 0.5);
  });

  test('chip Ăn món này sau câu trả lời: ghi đúng món, bấm 2 lần chỉ 1 request', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([reply(recommendOk), reply(nutrition), reply(logged)]);
    await c.suggest();
    await c.nutrition();
    repo.gate = Completer<void>();
    final f1 = c.accept();
    final f2 = c.accept();
    repo.gate!.complete();
    await Future.wait([f1, f2]);
    final accepts = repo.sent.where((r) => r.acceptedRecipeId != null).toList();
    expect(accepts, hasLength(1));
    expect(accepts.single.acceptedRecipeId, '8f1c');
    expect(accepts.single.clientRequestId, isNotNull);
    expect(accepts.single.servings, 1, reason: 'không có suggested_servings → 1 phần');
    expect(loggedCalls, hasLength(1));
    expect(c.quickChips, [QuickChip.suggest, QuickChip.soup, QuickChip.protein]);
  });

  test('dải "đã ghi" mất khi trò chuyện mới hoặc xoá lịch sử', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([recommendWith('a'), reply(logged)]);
    await c.suggest();
    await c.accept();
    expect(c.loggedKcal, 442);
    c.newConversation();
    expect(c.loggedKcal, isNull);
    expect(c.loggedRemaining, isNull);

    repo.replies.addAll([recommendWith('b'), reply(logged)]);
    await c.suggest();
    await c.accept();
    expect(c.loggedKcal, isNotNull);
    await c.clearHistory();
    expect(c.loggedKcal, isNull);
    expect(c.loggedRemaining, isNull);
  });

  test('ghi xong sau khi đã đổi bữa: vẫn ghi nhật ký, dải bữa mới không lấy số bữa cũ',
      () async {
    final c = make();
    await c.init();
    repo.replies.add(recommendWith('a'));
    await c.suggest();
    repo.gate = Completer();
    repo.replies.add(reply(logged));
    final f = c.accept();
    await Future<void>.delayed(Duration.zero);
    await c.changeMeal(MealType.snack);
    repo.gate!.complete();
    await f;
    expect(loggedCalls.single.$2, MealType.dinner);
    expect(c.loggedKcal, isNull);
    expect(c.loggedRemaining, isNull);
  });

  test('ghi xong sau trò chuyện mới: không nối lại phiên cũ, không hiện dải', () async {
    final c = make();
    await c.init();
    repo.replies.add(recommendWith('a'));
    await c.suggest();
    expect(c.sessionId, 'a1b2');
    repo.gate = Completer();
    repo.replies.add(reply(logged));
    final f = c.accept();
    await Future<void>.delayed(Duration.zero);
    c.newConversation();
    repo.gate!.complete();
    await f;
    expect(loggedCalls, hasLength(1));
    expect(c.sessionId, isNull);
    expect(c.loggedKcal, isNull);
  });

  test('lỗi lạ (không phải ChatException) của request cũ: không đánh dấu failed', () async {
    final c = make();
    await c.init();
    repo.gate = Completer();
    repo.replies.add(StateError('hỏng')); // bản giả ép kiểu ChatReply → lỗi lạ
    final f = c.suggest();
    await Future<void>.delayed(Duration.zero);
    await c.changeMeal(MealType.snack);
    repo.gate!.complete();
    await f;
    expect(c.turns.whereType<UserTurn>().where((u) => u.failed), isEmpty);
    repo.gate = null;
    expect(await c.retry(), isNull);
    expect(repo.sent, hasLength(1));
  });

  test('server đã ghi nhưng cập nhật nhật ký lỗi: không đánh dấu failed, không gửi lại',
      () async {
    final c = make(onLogged: (i, b, m, r) => throw StateError('diary'));
    await c.init();
    repo.replies.addAll([recommendWith('a'), reply(logged)]);
    await c.suggest();
    await c.accept();
    expect(c.turns.whereType<UserTurn>().where((u) => u.failed), isEmpty);
    expect(c.turns.last, isA<AssistantTurn>());
    expect(c.loggedKcal, 442);
    expect(await c.retry(), isNull);
    expect(repo.sent, hasLength(2));
  });

  test('ChatInvalid: bong bóng lỗi nhưng không cho Gửi lại', () async {
    final c = make();
    await c.init();
    repo.replies.add(const ChatInvalid('message'));
    await c.sendText('Món nước');
    final u = c.turns.whereType<UserTurn>().last;
    expect(u.failed, isTrue);
    expect(c.canRetry(u), isFalse);
    expect(await c.retry(), isNull);
    expect(repo.sent, hasLength(1));
  });

  test('Thử lại lịch sử sau khi đã chat: chèn phiên cũ lên trên, chỉ để xem', () async {
    hist.error = Exception('mạng');
    final c = make();
    await c.init();
    expect(c.historyState, LoadState.failed);
    repo.replies.add(recommendWith('b'));
    await c.suggest();

    hist.error = null;
    hist.result = restoredWith(
      sessionId: 'old',
      turns: [
        const DateDivider('2026-12-03'),
        const UserTurn('cũ'),
        AssistantTurn(
          kind: AssistantKind.recommend,
          message: 'Món cũ',
          cards: [CardRecipe((recommendWith('a') as RecommendReply).recipes.first)],
          recipeId: 'a',
          actionable: true,
          restored: true,
        ),
      ],
      currentRecipe: (recommendWith('a') as RecommendReply).recipes.first,
    );
    await c.retryHistory();
    expect(c.historyState, LoadState.ready);
    expect(c.turns.first, isA<DateDivider>());
    expect((c.turns[1] as UserTurn).text, 'cũ');
    // Phiên đang chat giữ nguyên, mở đầu bằng mốc hôm nay, không lặp lời chào
    expect((c.turns[3] as DateDivider).date, '2026-12-04');
    expect(c.turns.whereType<GreetingTurn>(), isEmpty);
    expect((c.turns.last as AssistantTurn).actionable, isTrue);
    expect(c.turns.whereType<AssistantTurn>().where((t) => t.actionable), hasLength(1));
    expect(c.sessionId, 'a1b2');
    expect(c.currentRecipe!.id, 'b');
  });

  test('đóng màn khi Ăn món này đang chờ: server ghi xong vẫn cập nhật nhật ký đúng 1 lần',
      () async {
    final c = make();
    await c.init();
    repo.replies.add(recommendWith('a'));
    await c.suggest();
    repo.gate = Completer();
    repo.replies.add(reply(logged));
    final f = c.accept();
    await Future<void>.delayed(Duration.zero);
    c.dispose();
    repo.gate!.complete();
    expect(await f, isNull);
    expect(loggedCalls, hasLength(1));
  });

  test('đóng màn khi gợi ý đang chờ: kết quả không phải ghi món thì bỏ', () async {
    final c = make();
    await c.init();
    repo.gate = Completer();
    repo.replies.add(reply(recommendOk));
    final f = c.suggest();
    await Future<void>.delayed(Duration.zero);
    c.dispose();
    repo.gate!.complete();
    await f;
    expect(loggedCalls, isEmpty);
  });

  test('ghi xong rồi bấm Ăn món này lần nữa (cùng món): khoá mới', () async {
    final c = make();
    await c.init();
    repo.replies.addAll([recommendWith('a'), reply(logged), recommendWith('a'), reply(logged)]);
    await c.suggest();
    await c.accept();
    await c.suggest();
    await c.accept();
    final keys = [for (final r in repo.sent) if (r.acceptedRecipeId != null) r.clientRequestId];
    expect(keys, hasLength(2));
    expect(keys[0], isNot(keys[1]));
  });
}
