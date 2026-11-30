import 'dart:async';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/chat/chat_repository.dart';
import 'package:elytra/features/chat/chat_screen.dart';
import 'package:elytra/features/chat/widgets/action_chips.dart';
import 'package:elytra/features/chat/widgets/chat_banners.dart';
import 'package:elytra/features/chat/widgets/chat_input.dart';
import 'package:elytra/features/chat/widgets/nutrition_card.dart';
import 'package:elytra/features/chat/widgets/suggestion_card.dart';
import 'package:elytra/features/chat/widgets/typing_indicator.dart';
import 'package:elytra/features/favorites/favorites_scope.dart';
import 'package:elytra/features/favorites/favorites_store.dart';
import 'package:elytra/features/meal_logs/diary_scope.dart';
import 'package:elytra/features/meal_logs/diary_store.dart';
import 'package:elytra/features/meal_logs/meal_log_models.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:elytra/features/recipes/widgets/skeletons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/chat_fixtures.dart';
import '../helpers/fake_chat_history.dart';
import '../helpers/fake_chat_repository.dart';
import '../helpers/fake_favorites_repository.dart';
import '../helpers/fake_meal_log_repository.dart';
import '../helpers/fake_recipe_repository.dart';
import '../helpers/meal_log_fixtures.dart';

const _dinnerBudget = MealBudget(
  meal: MealType.dinner,
  status: BudgetStatus.ok,
  targetKcal: 612,
  baseKcal: 612,
  remainingKcal: 816,
  dailyKcal: 1968,
);

void main() {
  late FakeChatRepository chatRepo;
  late FakeChatHistory history;
  late FakeFavoritesRepository favRepo;
  late FakeMealLogRepository mealRepo;
  late FavoritesStore favs;
  late DiaryStore diary;

  setUp(() {
    chatRepo = FakeChatRepository()..budget = _dinnerBudget;
    history = FakeChatHistory();
    favRepo = FakeFavoritesRepository();
    mealRepo = FakeMealLogRepository();
  });

  Future<void> pumpChat(
    WidgetTester t, {
    MealType meal = MealType.dinner,
    Stream<String?>? users,
  }) async {
    // Màn cao để thẻ món, lưới hành động và "Món khác" cùng nằm trong khung
    t.view.physicalSize = const Size(390, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    favs = FavoritesStore(repo: favRepo);
    addTearDown(favs.dispose);
    diary = DiaryStore(
      repo: mealRepo,
      now: () => DateTime.utc(2026, 12, 4, 19),
      scheduleMidnight: false,
      userIdChanges: users,
    );
    addTearDown(diary.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: FavoritesScope(
          store: favs,
          child: DiaryScope(
            store: diary,
            child: RecipeScope(
              catalog: RecipeCatalog(repo: FakeRecipeRepository()),
              child: ChatScreen(
                meal: meal,
                repo: chatRepo,
                history: history,
                onUnauthorized: () async {},
                animateTyping: false,
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester t, String s) async {
    await t.tap(find.text(s).last);
    await t.pumpAndSettle();
  }

  testWidgets('mở màn: chào + chip mặc định + dải ngân sách, không gọi AI', (
    t,
  ) async {
    await pumpChat(t);
    expect(find.textContaining('Chào bạn!'), findsOneWidget);
    expect(find.text('Gợi ý món'), findsOneWidget);
    expect(find.text('Món nước, ít dầu mỡ'), findsOneWidget);
    expect(find.textContaining('Bữa tối · khoảng 612 kcal'), findsOneWidget);
    expect(find.textContaining('còn 816 kcal hôm nay'), findsOneWidget);
    expect(find.text('Gợi ý cho bữa tối'), findsOneWidget);
    expect(chatRepo.sent, isEmpty);
    expect(favRepo.calls.where((c) => c.$1 == 'fetch'), hasLength(1));
  });

  testWidgets(
    'gợi ý: thẻ món số kiểu VN, match_reason, nhãn Elytra chọn, 4 hành động',
    (t) async {
      await pumpChat(t);
      chatRepo.replies.add(reply(recommendOk));
      await tapText(t, 'Gợi ý món');
      expect(find.text('511 kcal / phần'), findsOneWidget);
      expect(find.text('P 51,2 g'), findsOneWidget);
      expect(find.text('C 63,3 g'), findsOneWidget);
      expect(find.text('45 phút'), findsOneWidget);
      expect(find.textContaining('Giàu protein'), findsOneWidget);
      expect(find.text('Elytra chọn'), findsOneWidget);
      expect(find.byType(ActionGrid), findsOneWidget);
      for (final l in [
        'Ăn món này',
        'Đổi món khác',
        'Nấu thế nào?',
        'Dinh dưỡng',
      ]) {
        expect(find.text(l), findsWidgets);
      }
    },
  );

  testWidgets('Markdown đậm render thành w700', (t) async {
    await pumpChat(t);
    chatRepo.replies.add(reply(recommendOk));
    await tapText(t, 'Gợi ý món');
    final bold = find.byWidgetPredicate((w) {
      if (w is! RichText) return false;
      var hit = false;
      w.text.visitChildren((s) {
        if (s is TextSpan &&
            s.text == 'Bún riêu cua đồng hải sản' &&
            s.style?.fontWeight == FontWeight.w700) {
          hit = true;
        }
        return true;
      });
      return hit;
    });
    expect(bold, findsOneWidget);
  });

  testWidgets(
    'fallback có ghi chú AI đang bận; ảnh null dùng placeholder; món khác',
    (t) async {
      await pumpChat(t);
      chatRepo.replies.add(
        reply(recommendLowFallbackSql, meal: MealType.dinner),
      );
      await tapText(t, 'Gợi ý món');
      expect(
        find.text('AI đang bận, đây là thông tin từ dữ liệu Elytra.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.restaurant_menu), findsWidgets);
      expect(find.text('Món khác phù hợp'), findsOneWidget);
      expect(find.text('120 kcal · P 10 g · C 12 g · F 3 g'), findsOneWidget);
      // Dải nhắc low
      expect(find.textContaining('nên chọn món nhẹ'), findsOneWidget);
    },
  );

  testWidgets('đang chờ: typing, chip và nút gửi khoá; > 8 s đổi chữ', (
    t,
  ) async {
    await pumpChat(t);
    chatRepo.gate = Completer<void>();
    chatRepo.replies.add(reply(recommendOk));
    await t.tap(find.text('Gợi ý món'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(TypingIndicator), findsOneWidget);
    expect(find.text('Elytra vẫn đang tìm món phù hợp…'), findsNothing);
    final chip = t.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('Món nhiều đạm'),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(chip.onPressed, isNull);
    await t.pump(const Duration(seconds: 9));
    expect(find.text('Elytra vẫn đang tìm món phù hợp…'), findsOneWidget);
    chatRepo.gate!.complete();
    await t.pumpAndSettle();
    expect(find.byType(TypingIndicator), findsNothing);
  });

  testWidgets('429: banner đếm ngược, ô nhập khoá, chip mờ', (t) async {
    await pumpChat(t);
    chatRepo.replies.add(const ChatRateLimited(Duration(seconds: 720)));
    await tapText(t, 'Gợi ý món');
    expect(find.text('Bạn đã hỏi 30 lần trong 1 giờ qua.'), findsOneWidget);
    expect(
      find.textContaining(
        RegExp(r'^Thử lại sau \d{2}:\d{2} \(còn 12 phút\)\. Bạn vẫn xem được'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining(RegExp(r'^Thử lại sau \d{2}:\d{2}$')), findsOneWidget);
    expect(find.textContaining('Thử lại sau'), findsWidgets);
    expect(find.byIcon(Icons.lock), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets(
    'Ăn món này: nhật ký có món, snackbar Hoàn tác xoá món và tải lại dải',
    (t) async {
      await pumpChat(t);
      await diary.ensureDay(diary.today);
      chatRepo.replies.addAll([reply(recommendOk), reply(loggedNoDateMeal)]);
      await tapText(t, 'Gợi ý món');
      // Giữ lượt tải lại ngày để thấy món vừa ghi (server giả không biết món này)
      mealRepo.gate = Completer<void>();
      await t.tap(find.widgetWithText(FilledButton, 'Ăn món này'));
      await t.pump();
      await t.pump();
      expect(find.text('Đã thêm vào bữa tối'), findsOneWidget);
      expect(find.text('Hoàn tác'), findsOneWidget);
      expect(
        diary.day(diary.today).log!.meals[MealType.dinner]!.items.single.id,
        'c2b4',
      );
      expect(find.textContaining('đã ghi 442 kcal'), findsOneWidget);
      // Thẻ mất hành động: lưới mờ
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Ăn món này'),
            )
            .onPressed,
        isNull,
      );
      final budgetCalls = chatRepo.budgetCalls;
      // Chờ snackbar trượt lên xong mới bấm được nút
      await t.pump(const Duration(milliseconds: 500));
      await t.tap(find.text('Hoàn tác'));
      await t.pump();
      expect(mealRepo.calls.where((c) => c.$1 == 'delete'), hasLength(1));
      mealRepo.gate!.complete();
      await t.pumpAndSettle();
      expect(chatRepo.budgetCalls, budgetCalls + 1);
      expect(find.textContaining('đã ghi'), findsNothing);
    },
  );

  testWidgets(
    'mất mạng: bubble lỗi + Gửi lại + banner; bubble lỗi cũ ẩn Gửi lại',
    (t) async {
      await pumpChat(t);
      chatRepo.replies.addAll([
        const ChatOffline(),
        const ChatOffline(),
        reply(recommendOk),
      ]);
      await t.enterText(find.byType(TextField), 'Muốn ăn món nước');
      await t.pump();
      await t.tap(find.byIcon(Icons.send));
      await t.pumpAndSettle();
      expect(find.text('Chưa gửi được.'), findsOneWidget);
      expect(find.text('Gửi lại'), findsOneWidget);
      expect(find.text('Không có kết nối mạng'), findsOneWidget);
      await tapText(t, 'Gợi ý món');
      expect(find.text('Chưa gửi được.'), findsNWidgets(2));
      expect(find.text('Gửi lại'), findsOneWidget);
      await tapText(t, 'Gửi lại');
      expect(chatRepo.sent, hasLength(3));
      expect(chatRepo.sent[2], chatRepo.sent[1]);
      expect(find.text('Gửi lại'), findsNothing);
      expect(find.text('Không có kết nối mạng'), findsNothing);
    },
  );

  testWidgets('chưa có hồ sơ: khối khai báo, ô nhập khoá, không có chip', (
    t,
  ) async {
    chatRepo.budgetError = const ChatProfileMissing();
    await pumpChat(t);
    expect(find.text('Cần khai báo thể trạng'), findsOneWidget);
    expect(find.text('Khai báo thể trạng'), findsOneWidget);
    expect(find.text('Khai báo thể trạng để bắt đầu'), findsOneWidget);
    expect(find.text('Gợi ý món'), findsNothing);
  });

  testWidgets('đạt mục tiêu: dải riêng và nút Xem nhật ký hôm nay', (t) async {
    await pumpChat(t);
    chatRepo.replies.add(reply(goalReached, meal: MealType.dinner));
    await tapText(t, 'Gợi ý món');
    expect(find.textContaining('Đã gần đủ calo hôm nay'), findsOneWidget);
    expect(find.text('Xem nhật ký hôm nay'), findsOneWidget);
    expect(find.byType(SuggestionCard), findsNothing);
  });

  testWidgets('hết món: Đổi sang bữa phụ và Trò chuyện mới', (t) async {
    await pumpChat(t);
    chatRepo.replies.add(reply(emptyRecommend, meal: MealType.dinner));
    await tapText(t, 'Gợi ý món');
    expect(find.text('Đổi sang bữa phụ'), findsOneWidget);
    await tapText(t, 'Trò chuyện mới');
    expect(find.text('Không còn món phù hợp.'), findsNothing);
    expect(find.textContaining('Chào bạn!'), findsOneWidget);
  });

  testWidgets('dinh dưỡng: thẻ theo % năng lượng, xơ, natri, dị ứng', (
    t,
  ) async {
    await pumpChat(t);
    chatRepo.replies.addAll([reply(recommendOk), reply(nutrition)]);
    await tapText(t, 'Gợi ý món');
    await t.tap(find.widgetWithText(OutlinedButton, 'Dinh dưỡng').first);
    await t.pumpAndSettle();
    expect(chatRepo.sent.last.intent, ChatIntent.nutrition);
    expect(find.byType(NutritionCard), findsOneWidget);
    expect(find.text('51,2 g · 40 % năng lượng'), findsOneWidget);
    expect(find.text('Chất xơ 3,1 g · Natri 1.020 mg'), findsOneWidget);
    expect(find.text('Có hải sản (tôm, cua, mực, cá)'), findsOneWidget);
  });

  testWidgets('cách nấu: nút Xem công thức đầy đủ', (t) async {
    await pumpChat(t);
    chatRepo.replies.addAll([reply(recommendOk), reply(howToCook)]);
    await tapText(t, 'Gợi ý món');
    await t.tap(find.widgetWithText(OutlinedButton, 'Nấu thế nào?').first);
    await t.pumpAndSettle();
    expect(find.text('Xem công thức đầy đủ'), findsOneWidget);
  });

  testWidgets('ngoài phạm vi: câu mẫu xếp dọc dưới bubble', (t) async {
    await pumpChat(t);
    chatRepo.replies.add(reply(outOfScope));
    await t.enterText(find.byType(TextField), 'Thời tiết hôm nay thế nào?');
    await t.pump();
    await t.tap(find.byIcon(Icons.send));
    await t.pumpAndSettle();
    expect(find.text('Món nhiều đạm'), findsNWidgets(2));
  });

  testWidgets(
    'khôi phục: vạch ngày, thẻ cũ không nhãn và không hành động, thẻ mất',
    (t) async {
      history.result = restoredWith(
        sessionId: 's1',
        turns: [
          const DateDivider('2026-12-03'),
          const UserTurn('Muốn ăn món nhiều đạm'),
          AssistantTurn(
            kind: AssistantKind.recommend,
            message: 'Món nhiều đạm cho bữa tối.',
            cards: [
              CardRecipe((recommendWith('a') as RecommendReply).recipes.first),
            ],
            recipeId: 'a',
            restored: true,
          ),
          const UserTurn('Đổi món khác'),
          const AssistantTurn(
            kind: AssistantKind.recommend,
            message: 'Thay bằng món này nhé:',
            cards: [CardGone('gone')],
            recipeId: 'gone',
            restored: true,
          ),
        ],
      );
      await pumpChat(t);
      expect(find.text('Hôm qua'), findsOneWidget);
      expect(find.byType(SuggestionCard), findsOneWidget);
      expect(find.text('Elytra chọn'), findsNothing);
      expect(find.byType(ActionGrid), findsNothing);
      expect(find.text('Món này không còn trên Elytra'), findsOneWidget);
    },
  );

  testWidgets('đang tải lịch sử: skeleton; lỗi: banner Thử lại', (t) async {
    history.gate = Completer<void>();
    history.error = Exception('mất mạng');
    await pumpChat(t);
    expect(find.byType(HistorySkeleton), findsOneWidget);
    history.gate!.complete();
    await t.pumpAndSettle();
    expect(find.byType(HistorySkeleton), findsNothing);
    expect(find.text('Không tải được cuộc trò chuyện trước'), findsOneWidget);
    history
      ..gate = null
      ..error = null;
    await tapText(t, 'Thử lại');
    expect(find.text('Không tải được cuộc trò chuyện trước'), findsNothing);
  });

  testWidgets('tải lịch sử treo quá 15 s: banner lỗi có Thử lại', (t) async {
    history.gate = Completer<void>(); // mạng treo, không bao giờ trả
    await pumpChat(t);
    await t.pump(const Duration(seconds: 14));
    expect(find.byType(HistorySkeleton), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(find.byType(HistorySkeleton), findsNothing);
    expect(find.text('Không tải được cuộc trò chuyện trước'), findsOneWidget);
    history.gate = null;
    await tapText(t, 'Thử lại');
    expect(find.text('Không tải được cuộc trò chuyện trước'), findsNothing);
  });

  testWidgets('menu: xoá lịch sử có hộp xác nhận; lỗi thì snackbar', (t) async {
    await pumpChat(t);
    history.deleteError = Exception('lỗi');
    await t.tap(find.byTooltip('Tuỳ chọn'));
    await t.pumpAndSettle();
    expect(find.text('Cuộc trò chuyện mới'), findsOneWidget);
    await tapText(t, 'Xoá lịch sử chat');
    expect(find.text('Xoá lịch sử chat?'), findsOneWidget);
    await tapText(t, 'Xoá');
    expect(history.deleteCalls, 1);
    expect(find.text('Chưa xoá được, thử lại'), findsOneWidget);
  });

  MealBudget budgetFor(MealType m, double target) => MealBudget(
        meal: m,
        status: BudgetStatus.ok,
        targetKcal: target,
        baseKcal: target,
        remainingKcal: 816,
        dailyKcal: 1968,
      );

  testWidgets('chọn bữa: sheet 4 bữa, đổi sang bữa trưa tải lại ngân sách', (t) async {
    chatRepo.budgetByMeal
      ..[MealType.breakfast] = budgetFor(MealType.breakfast, 408)
      ..[MealType.lunch] = budgetFor(MealType.lunch, 286)
      ..[MealType.snack] = budgetFor(MealType.snack, 204);
    await pumpChat(t);
    await tapText(t, 'Gợi ý cho bữa tối');
    expect(find.text('Gợi ý cho bữa nào?'), findsOneWidget);
    expect(find.text('Khoảng 612 kcal'), findsOneWidget);
    expect(find.text('Khoảng 286 kcal'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    final before = chatRepo.budgetCalls;
    await tapText(t, 'Bữa trưa');
    expect(find.text('Gợi ý cho bữa trưa'), findsOneWidget);
    expect(chatRepo.budgetCalls, before + 1);
  });

  testWidgets('sheet bữa: bữa đã ghi không hỏi lại; lỗi một bữa không ảnh hưởng bữa khác',
      (t) async {
    mealRepo.days['2026-12-04'] = dayLog(
      date: '2026-12-04',
      items: [(MealType.breakfast, item(id: 'b', kcal: 410))],
    );
    chatRepo.budgetByMeal[MealType.lunch] = const ChatOffline();
    chatRepo.budgetByMeal[MealType.snack] = budgetFor(MealType.snack, 204);
    await pumpChat(t);
    await diary.ensureDay(diary.today);
    chatRepo.budgetMeals.clear();
    await tapText(t, 'Gợi ý cho bữa tối');
    expect(chatRepo.budgetMeals.toSet(), {MealType.lunch, MealType.snack});
    expect(find.text('Đã ghi 410 kcal'), findsOneWidget);
    expect(find.text('Khoảng 612 kcal'), findsOneWidget);
    expect(find.text('Khoảng 204 kcal'), findsOneWidget);
    expect(find.textContaining('Khoảng'), findsNWidgets(2));
    expect(chatRepo.sent, isEmpty);
  });

  testWidgets('sheet bữa: đang tải ngân sách thì hiện khối tĩnh', (t) async {
    await pumpChat(t);
    chatRepo.budgetGate = Completer<void>();
    await t.tap(find.text('Gợi ý cho bữa tối'));
    await t.pumpAndSettle();
    expect(find.byType(SkeletonBox), findsNWidgets(3));
    chatRepo.budgetGate!.complete();
    await t.pumpAndSettle();
    expect(find.byType(SkeletonBox), findsNothing);
  });

  testWidgets('ô nhập: bộ đếm từ 450 ký tự', (t) async {
    await pumpChat(t);
    await t.enterText(find.byType(TextField), 'a' * 449);
    await t.pump();
    expect(find.text('449/500'), findsNothing);
    await t.enterText(find.byType(TextField), 'a' * 480);
    await t.pump();
    expect(find.text('480/500'), findsOneWidget);
  });

  testWidgets('nhật ký hoặc tim đổi không dựng lại màn chat', (t) async {
    await pumpChat(t);
    final before = t.widget<ChatInput>(find.byType(ChatInput));
    await diary.ensureDay(diary.today);
    favs.seed({'x': true});
    await t.pumpAndSettle();
    expect(
      identical(t.widget<ChatInput>(find.byType(ChatInput)), before),
      isTrue,
    );
  });

  testWidgets('chip Ăn món này sau Cách nấu: ghi món và hiện snackbar Hoàn tác', (t) async {
    await pumpChat(t);
    await diary.ensureDay(diary.today);
    chatRepo.replies.addAll([reply(recommendOk), reply(howToCook), reply(loggedNoDateMeal)]);
    await tapText(t, 'Gợi ý món');
    await t.tap(find.widgetWithText(OutlinedButton, 'Nấu thế nào?').first);
    await t.pumpAndSettle();
    final chip = find.widgetWithText(OutlinedButton, 'Ăn món này');
    expect(chip, findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Dinh dưỡng'), findsWidgets);
    mealRepo.gate = Completer<void>();
    await t.tap(chip);
    await t.pump();
    await t.pump();
    expect(chatRepo.sent.last.acceptedRecipeId, '8f1c');
    expect(find.text('Đã thêm vào bữa tối'), findsOneWidget);
    mealRepo.gate!.complete();
  });

  group('Ăn món này về sau khi đóng màn', () {
    List<String> dinnerIds() => [
          for (final it in diary.day(diary.today).log?.meals[MealType.dinner]?.items ??
              const <MealLogItem>[])
            it.id,
        ];

    Future<void> acceptThenClose(WidgetTester t,
        {Future<void> Function()? beforeReply}) async {
      await diary.ensureDay(diary.today);
      chatRepo.replies.addAll([reply(recommendOk), reply(loggedNoDateMeal)]);
      await tapText(t, 'Gợi ý món');
      chatRepo.gate = Completer<void>();
      await t.tap(find.widgetWithText(FilledButton, 'Ăn món này'));
      await t.pump();
      await beforeReply?.call();
      await t.pumpWidget(const SizedBox()); // đóng màn chat
      mealRepo.gate = Completer<void>(); // giữ lượt tải lại ngày
      chatRepo.gate!.complete();
      await t.pump();
    }

    testWidgets('cùng user: nhật ký vẫn có món', (t) async {
      await pumpChat(t);
      await acceptThenClose(t);
      expect(dinnerIds(), ['c2b4']);
      mealRepo.gate!.complete();
    });

    testWidgets('đã đổi user: không ghi món vào nhật ký của user mới', (t) async {
      final users = StreamController<String?>();
      addTearDown(users.close);
      await pumpChat(t, users: users.stream);
      users.add('u1');
      await t.pump();
      await acceptThenClose(t, beforeReply: () async {
        users.add('u2');
        await t.pump();
        // Ngày của user mới đã tải xong trước khi phản hồi cũ về
        await diary.ensureDay(diary.today);
      });
      expect(dinnerIds(), isEmpty);
      mealRepo.gate!.complete();
    });
  });
}
