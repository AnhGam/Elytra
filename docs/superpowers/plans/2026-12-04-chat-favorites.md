# Chat AI, Món yêu thích – Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Thay FAB "Sắp có" bằng màn Chat AI (`/chat`) gợi ý món theo calo còn lại, ghi món qua `DiaryStore`, khôi phục phiên gần nhất. Thêm tim yêu thích dùng chung ở mọi nơi có món, cùng segmented "Tất cả | Yêu thích (n)" ở tab Món ăn.

**Architecture:** Logic thuần Dart (models, map lỗi, Markdown rút gọn, dựng lại lịch sử) viết theo TDD. Mạng đi qua interface `ChatRepository`, `ChatHistoryRepository`, `FavoritesRepository`; bản Supabase không chạm `supabase` trong constructor. `ChatController` (ChangeNotifier theo màn) nhận các phụ thuộc qua constructor. Riêng ghi nhật ký và seed tim được tiêm dưới dạng callback, nên Task 4 không phụ thuộc Task 5–6. `FavoritesStore` ở gốc app (giống `DiaryStore`). `RecipeLookup` tra món theo id: catalog trước, thiếu thì `fetchDetail`.

**Tech Stack:** Flutter 3.47 / Dart 3.13, supabase_flutter 2.18 (functions_client 2.7.1), go_router 18.0.2, intl, flutter_test. Không thêm package.

**Spec:** `docs/superpowers/specs/2026-12-04-chat-favorites-design.md` (đọc kèm). Ký hiệu "§" trỏ vào mục của spec. Thiết kế: `docs/design/sprint6/README.md` và `docs/design/sprint6/screens/*.png`.

**Cách thực thi:**
- Task 1–5 (gồm 4b) là dữ liệu và logic: chạy subagent-driven, có reviewer cho từng task. Dừng sau Task 5 để báo tóm tắt và số test.
- Task 6–8 làm native. Task 7 và 8 dừng sau **mỗi** task để nhóm chạy app so với Figma.
- Task 9: kiểm thử thủ công trên production và kiểm tra cuối nhánh.
- **Không gọi Figma MCP** (hết lượt). Cần số đo chính xác thì chạy `node fig-inspect.mjs "<…>\Đồ án 1\Elytra.fig" <nodeId> [độ sâu]` trong `Đồ án 1\Claude outputs\fig-tools` (đã `npm install`). Node ID lấy ở bảng trong README Sprint 6.

## Global Constraints

- Mọi lệnh `flutter` chạy trong `app/`. Mỗi task kết thúc khi `flutter analyze` sạch và `flutter test` qua.
- KHÔNG sửa `supabase/`.
- **Màu**: chỉ dùng `AppColors` (`app/lib/core/theme.dart`). Font Be Vietnam Pro đã đặt trong theme; widget không gọi `GoogleFonts` trực tiếp.
- **Số** kiểu VN dùng `NumberFormat(..., 'vi')`: "38,5 g", "1.968 kcal".
- **Ngôn ngữ**: chuỗi giao diện và comment viết tiếng Việt.
- **Commit**: tiếng Anh, dạng `loại(phạm vi): mô tả`, **không** có dòng `Co-Authored-By`. Phạm vi: `chat`, `favorites`, `core`, `meal-logs`, `recipes`.
- UI không gọi `supabase` trực tiếp, chỉ qua repository, store, catalog hoặc controller.
- **Thời gian**:
  - "Bây giờ" chỉ lấy từ `vnNow()`, tiêm qua tham số `DateTime Function() now`.
  - Không gọi `toLocal()`. Mốc UTC từ DB đổi sang giờ VN bằng `.toUtc().add(const Duration(hours: 7))`.
  - Ngày dạng chuỗi chỉ tạo bằng `isoDate()`.
- **Widget test**:
  - Không dùng `buildAppTheme()`, không chạm `supabase` toàn cục; mọi thứ cần Supabase đều tiêm bản giả.
  - Skeleton là khối tĩnh. Màn mới không dùng `CircularProgressIndicator`.
  - `TypingIndicator` có `animate` (mặc định `true`); test truyền `false` để `pumpAndSettle` không treo.
- Vùng chạm ≥ 48 × 48.
- **Ảnh món** chỉ lấy từ `image_url` / `Recipe.imageUrl` qua `RecipeImage`. Không thêm asset ảnh món nào vào repo.

## Review Focus

1. **Số khớp giữa các màn**: Dashboard, Nhật ký và Thống kê luôn cùng số sau "Ăn món này" và sau Hoàn tác. Test ở Task 4 (C6b), 6.
2. **Idempotency**: retry "Ăn món này" sau lỗi mạng gửi đúng `client_request_id` cũ, còn lần bấm mới thì dùng khoá mới. `IDEMPOTENCY_CONFLICT` hiện lỗi chứ không crash. Test ở Task 2, 4 (C5).
3. **Bấm hai lần**: khi request đầu chưa xong chỉ gửi một request, cả ở chat lẫn ở tim. Test ở Task 4 (C6), 5.
4. **Dữ liệu lạ không làm crash**: body lỗi lạ, NUMERIC dạng chuỗi, thiếu `session_id`, phần tử hỏng trong `suggested_recipes`, `metadata` lạ. Test ở Task 1, 2, 4b (H6).
5. **Mở màn Chat không tự gọi `/recommend-ai`**: chỉ gọi `meal_calorie_budget` và đọc lịch sử. Test ở Task 4 (C1), 7.
6. **Số trên thẻ** món và thẻ dinh dưỡng lấy từ JSON hoặc `Recipe` (catalog / `fetchDetail`), không lấy từ `message`. Test ở Task 1, 7.
7. **Khôi phục phiên đúng**:
   - Chỉ thẻ gợi ý mới nhất của hôm nay, cùng bữa đang chọn, có hành động.
   - `rejected` chỉ giữ trong ngày và trong cùng bữa.
   - Mỗi id món chỉ tra một lần; `fetchDetail` chỉ gọi cho id thiếu; mỗi lượt chỉ tra 4 id đầu.
   - Test ở Task 4b (H2, H3, H7, H10–H15).
8. **429 khoá đúng `retry_after_seconds`**, tự mở khi hết giờ, huỷ `Timer` khi `dispose`. Test ở Task 2, 4 (C12).
9. **Tim đồng bộ** giữa chat, `RecipeCard`, Chi tiết món và danh sách Yêu thích; lỗi thì rollback; đổi user thì xoá sạch. Test ở Task 5, 8.
10. **Ảnh món** null hoặc lỗi tải thì dùng `RecipeImage`. Test ở Task 7, 8.

---

## Cấu trúc file

```
app/lib/core/theme.dart                         (sửa) favorite, favoriteContainer
app/lib/core/router.dart                        (sửa) /chat, parseChatMeal
app/lib/main.dart                               (sửa) FavoritesStore + FavoritesScope
app/lib/features/chat/
  chat_models.dart                              (mới) ChatRequest, ChatReply…, SuggestedRecipe, ChatRecipeInfo, MealBudget, ChatTurn…, CardSlot…, RestoredChat
  chat_repository.dart                          (mới) ChatRepository, SupabaseChatRepository, ChatException…, mapChatError
  markdown_lite.dart                            (mới) parseMarkdownLite, MdBlock, MdRun, toSpan
  chat_controller.dart                          (mới) ChatController, ChatHistorySource, QuickChip
  chat_history_repository.dart                  (mới) ChatHistoryRepository, SupabaseChatHistoryRepository
  chat_history_rebuild.dart                     (mới) recipeIdsIn, rebuildChat, ChatHistoryLoader
  chat_screen.dart                              (mới; khung ở Task 6, hoàn thiện ở Task 7)
  widgets/…                                     (mới, Task 7)
app/lib/features/recipes/recipe_lookup.dart     (mới) RecipeLookup, LookupResult…
app/lib/features/favorites/
  favorites_repository.dart                     (mới)
  favorites_store.dart, favorites_scope.dart    (mới)
  widgets/favorite_button.dart                  (mới, Task 8)
app/lib/features/meal_logs/diary_store.dart     (sửa) applyLogged
app/lib/features/home/dashboard_screen.dart, recipes/recipe_search_screen.dart   (sửa) FAB → /chat (Task 6), segmented (Task 8)
app/lib/features/recipes/widgets/recipe_card.dart, recipe_detail_screen.dart    (sửa, Task 8) tim
app/test/chat/…, app/test/favorites/…, app/test/recipes/recipe_lookup_test.dart
app/test/helpers/chat_fixtures.dart, fake_chat_repository.dart, fake_chat_history.dart, fake_favorites_repository.dart (mới); test_app.dart (sửa)
```

---

### Task 1: `chat_models` + parse

**Files:**
- Create: `app/lib/features/chat/chat_models.dart`, `app/test/helpers/chat_fixtures.dart`
- Test: `app/test/chat/chat_models_test.dart`

**Interfaces:**
- Consumes: `MealType` (`core/meal_time.dart`), `MealLogItem`, `Budget` (`meal_log_models.dart`), `Recipe`, `Allergen` (`recipes/recipe.dart`).
- Produces (tất cả `const`/bất biến):
  - **Enum**:
    - `enum ChatIntent { recommend, howToCook, nutrition }` có `apiValue` (`recommend`, `how_to_cook`, `nutrition`).
    - `enum BudgetStatus { ok, low, capped, goalReached }`: `parse(Object?)`, giá trị lạ thì ra `ok`.
  - **`ChatRequest`**:
    - Constructor: `ChatRequest({String? sessionId, required MealType meal, ChatIntent? intent, String? recipeId, String? message, List<String> rejectedIds = const [], String? acceptedRecipeId, double? servings, String? clientRequestId})`.
    - `Map<String, Object> toBody()`: không có khoá nào mang giá trị null; `rejected_recipe_ids` chỉ có khi danh sách khác rỗng; `meal_type` luôn có.
    - Có `==`/`hashCode` theo mọi trường, để `retry` so được.
  - **`MealBudget({required MealType meal, required BudgetStatus status, double? targetKcal, required double baseKcal, required double remainingKcal, required double dailyKcal})`**: có `fromJson(Object?)`; thiếu `meal_type` thì cần tham số `fallbackMeal`.
  - **`SuggestedRecipe`**:
    - Trường: `id`, `title`, `imageUrl?`, `servings`, `prepMinutes`, `cookMinutes`, `kcal`, `proteinG`, `carbsG`, `fatG`, `matchReason?`, `isFavorite`, `decisionProbability?`.
    - `totalMinutes`.
    - `static SuggestedRecipe? fromJson(Object?)`: không phải Map hoặc thiếu `id`/`title` thì trả `null`.
    - `factory SuggestedRecipe.fromRecipe(Recipe r)`: `matchReason` null, `isFavorite` false.
  - **`ChatRecipeInfo`**:
    - Trường: `id`, `title`, `servings`, `prepMinutes`, `cookMinutes`, `ingredients: List<String>`, `kcal`, `proteinG`, `carbsG`, `fatG`, `fiberG`, `sodiumMg`, `allergens: List<String>`.
    - `fromJson(Object?)` trả nullable.
    - `factory ChatRecipeInfo.fromRecipe(Recipe r, List<Allergen> all)`: tên dị ứng theo `r.allergenIds`, bỏ id không có trong `all`.
  - **`ChatReply`** (sealed; mọi lớp có `String? sessionId`, `String message`, `bool fallback`):
    - `RecommendReply(recipes, budget: MealBudget?, status: BudgetStatus, decisionMode: String?)`; `bool get isGoalReached => status == BudgetStatus.goalReached`.
    - `AnsweredReply(intent: ChatIntent, recipe: ChatRecipeInfo?)`.
    - `OutOfScopeReply`.
    - `LoggedReply(item: MealLogItem, dayBudget: Budget, replayed: bool)`.
    - `static ChatReply ChatReply.fromJson(Object? j, {required MealType meal})`:
      - Không phải Map thì ném `FormatException`.
      - Chọn lớp theo thứ tự: `status == 'logged'` hoặc có `logged` → `LoggedReply`; `intent == 'out_of_scope'` → `OutOfScopeReply`; `intent` là `how_to_cook`/`nutrition` → `AnsweredReply`; còn lại → `RecommendReply`.
      - Phần tử `suggested_recipes` hỏng thì bỏ qua.
      - `budget` không phải Map thì null.
      - `LoggedReply`: `logged` không phải Map thì ném `FormatException`.
  - **`CardSlot`** (sealed): `CardRecipe(SuggestedRecipe r)`, `CardGone(String id)`, `CardFailed(String id)`.
  - **`ChatTurn`** (sealed):
    - `GreetingTurn(MealType meal)`.
    - `UserTurn(String text, {bool failed = false})`.
    - `DateDivider(String date)`.
    - `AssistantTurn`.
  - **`AssistantTurn`**:
    - Trường: `kind: AssistantKind`, `message`, `fallback`, `cards: List<CardSlot>` (thẻ đầu là món chính), `info: ChatRecipeInfo?`, `recipeId: String?`, `actionable: bool`, `restored: bool`, `at: DateTime?`.
    - `AssistantTurn copyWith({bool? actionable})`.
    - `factory AssistantTurn.fromReply(ChatReply r, {required bool actionable})`.
  - **`enum AssistantKind { recommend, goalReached, empty, howToCook, nutrition, outOfScope, logged, notice }`**:
    - `notice` dùng cho bubble tĩnh của app ("Món này không còn trên Elytra…").
    - `RecommendReply` có món → `recommend`; rỗng và goal_reached → `goalReached`; rỗng và không goal_reached → `empty`.
  - **`RestoredChat({required List<ChatTurn> turns, String? sessionId, List<String> rejectedIds = const [], SuggestedRecipe? currentRecipe})`**; `static const empty` trả `turns` rỗng (controller tự thêm `GreetingTurn`).
- **`chat_fixtures.dart`**: các Map JSON `recommendOk`, `recommendLowFallbackSql` (số dạng chuỗi, `decision_probability` null, thiếu `session_id`, có 1 phần tử hỏng), `goalReached`, `emptyRecommend`, `howToCook`, `nutrition`, `outOfScope`, `logged`, `loggedNoDateMeal`. Số theo API mục 2.5: Bún riêu 510,6 kcal, P 51,2, C 63,3, F 5,7.

- [ ] **Step 1: Viết test fail**

```dart
test('recommend ok: món đầu là món chọn, số lấy từ JSON', () {
  final r = ChatReply.fromJson(recommendOk, meal: MealType.lunch) as RecommendReply;
  expect(r.sessionId, 'a1b2');
  expect(r.recipes.first.kcal, 510.6);
  expect(r.recipes.first.proteinG, 51.2);
  expect(r.recipes.first.matchReason, startsWith('Giàu protein'));
  expect(r.budget!.targetKcal, 700);
  expect(r.status, BudgetStatus.ok);
});
test('số dạng chuỗi, decision_probability null, thiếu session_id, phần tử hỏng', () {
  final r = ChatReply.fromJson(recommendLowFallbackSql, meal: MealType.dinner) as RecommendReply;
  expect(r.sessionId, isNull);
  expect(r.fallback, isTrue);
  expect(r.decisionMode, 'sql');
  expect(r.recipes, hasLength(2)); // 3 phần tử, 1 hỏng
  expect(r.recipes.first.kcal, 240.0);
  expect(r.recipes.first.decisionProbability, isNull);
  expect(r.status, BudgetStatus.low);
});
test('goal_reached và gợi ý rỗng ra kind khác nhau', () {
  final g = AssistantTurn.fromReply(ChatReply.fromJson(goalReached, meal: MealType.dinner), actionable: true);
  final e = AssistantTurn.fromReply(ChatReply.fromJson(emptyRecommend, meal: MealType.dinner), actionable: true);
  expect(g.kind, AssistantKind.goalReached); expect(g.cards, isEmpty);
  expect(e.kind, AssistantKind.empty);
});
test('nutrition: số và dị ứng từ recipe', () {
  final r = ChatReply.fromJson(nutrition, meal: MealType.lunch) as AnsweredReply;
  expect(r.intent, ChatIntent.nutrition);
  expect(r.recipe!.fiberG, 3.1);
  expect(r.recipe!.sodiumMg, 1020);
  expect(r.recipe!.allergens, ['Hải sản (Tôm, Cua, Mực, Cá)']);
});
test('out_of_scope và logged', () {
  expect(ChatReply.fromJson(outOfScope, meal: MealType.lunch), isA<OutOfScopeReply>());
  final l = ChatReply.fromJson(logged, meal: MealType.lunch) as LoggedReply;
  expect(l.item.macros.kcal, 442);
  expect(l.dayBudget.remaining.kcal, isNotNull);
  final l2 = ChatReply.fromJson(loggedNoDateMeal, meal: MealType.dinner) as LoggedReply;
  expect(l2.item.date, isNull); // applyLogged sẽ tự bù (Task 6)
});
test('thân không phải object thì ném FormatException', () {
  expect(() => ChatReply.fromJson('<html>', meal: MealType.lunch), throwsFormatException);
});
test('toBody bỏ khoá null và rejected rỗng', () {
  final b = ChatRequest(meal: MealType.lunch).toBody();
  expect(b, {'meal_type': 'lunch'});
  final b2 = ChatRequest(sessionId: 's', meal: MealType.dinner, intent: ChatIntent.howToCook, recipeId: 'r', rejectedIds: ['x']).toBody();
  expect(b2, {'session_id': 's', 'meal_type': 'dinner', 'intent': 'how_to_cook', 'recipe_id': 'r', 'rejected_recipe_ids': ['x']});
});
test('fromRecipe: thẻ khôi phục không có match_reason; dị ứng theo tên', () {
  final r = recipe(id: 'r1', allergenIds: {1, 99});
  expect(SuggestedRecipe.fromRecipe(r).matchReason, isNull);
  expect(ChatRecipeInfo.fromRecipe(r, [const Allergen(id: 1, name: 'Sữa')]).allergens, ['Sữa']);
});
```

(`recipe(...)` lấy từ `test/helpers/recipe_fixtures.dart`; nếu helper chưa có tham số `allergenIds` thì thêm.)

- [ ] **Step 2: Chạy `flutter test test/chat/chat_models_test.dart`**: FAIL (chưa có file).
- [ ] **Step 3: Cài đặt** theo Interfaces. Parse số bằng helper chịu được `num`/`String`/`null`, giống `_num` trong `meal_log_models.dart`.
- [ ] **Step 4: Chạy lại**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(chat): chat models and response parsing`

---

### Task 2: `ChatRepository` + map lỗi

**Files:**
- Create: `app/lib/features/chat/chat_repository.dart`, `app/test/helpers/fake_chat_repository.dart`
- Test: `app/test/chat/chat_repository_test.dart`

**Interfaces:**
- Consumes: Task 1. `FunctionInvoker` (`meal_log_repository.dart`).
- Produces:
  - **`ChatException`** (sealed): `ChatOffline`, `ChatRateLimited(Duration retryAfter)`, `ChatProfileMissing`, `ChatRecipeNotFound`, `ChatUnauthorized`, `ChatInvalid(String? field)`, `ChatFailed([String? code, String? message])`.
  - **`ChatException mapChatError(Object e)`**: bảng §5.2.
    - `ClientException` nhận qua `toString()` như `mapFoodSearchError`.
    - `FormatException` → `ChatFailed('BAD_RESPONSE')`.
    - `retry_after_seconds` đọc ở `error` rồi ở gốc; nhận `num` hoặc chuỗi số; không có hoặc ≤ 0 thì 60 s.
  - **`abstract class ChatRepository`**: `Future<ChatReply> send(ChatRequest r)`, `Future<MealBudget> mealBudget(MealType m)`.
  - **`typedef RpcInvoker = Future<Object?> Function(String fn, Map<String, Object> params)`**.
  - **`SupabaseChatRepository({FunctionInvoker? invoke, RpcInvoker? rpc, Duration timeout = const Duration(seconds: 20)})`**:
    - Mặc định gọi `supabase.functions.invoke('recommend-ai', …)` và `supabase.rpc(…)`.
    - `send` gọi `ChatReply.fromJson(res.data, meal: r.meal)`.
    - `mealBudget` gọi `rpc('meal_calorie_budget', {'p_meal_type': m.apiValue})` rồi `MealBudget.fromJson`. Lỗi RPC: `PostgrestException` có `message`/`details` chứa `PROFILE_NOT_FOUND` thì ra `ChatProfileMissing`, còn lại đi qua `mapChatError`.
    - Mọi lỗi đều ném `ChatException`.
  - `final chatRepo = SupabaseChatRepository();`
  - **`FakeChatRepository`** (helper test):
    - `List<ChatRequest> sent`, `int budgetCalls`.
    - `List<Object> replies` (hàng đợi: `ChatReply` thì trả, `ChatException` thì ném).
    - `MealBudget? budget`, `ChatException? budgetError`, `Completer<void>? gate`.

- [ ] **Step 1: Viết test fail**

```dart
FunctionException fx(Object details, [int s = 400]) => FunctionException(status: s, details: details);
test('429 đọc retry_after_seconds trong error, ở gốc, thiếu thì 60 s', () {
  expect((mapChatError(fx({'error': {'code': 'RATE_LIMITED', 'retry_after_seconds': 720}}, 429)) as ChatRateLimited).retryAfter, const Duration(seconds: 720));
  expect((mapChatError(fx({'error': {'code': 'RATE_LIMITED'}, 'retry_after_seconds': '30'}, 429)) as ChatRateLimited).retryAfter, const Duration(seconds: 30));
  expect((mapChatError(fx(jsonEncode({'error': {'code': 'RATE_LIMITED'}}), 429)) as ChatRateLimited).retryAfter, const Duration(seconds: 60));
});
test('map mã lỗi', () {
  expect(mapChatError(fx({'error': {'code': 'PROFILE_NOT_FOUND'}}, 404)), isA<ChatProfileMissing>());
  expect(mapChatError(fx({'error': {'code': 'RECIPE_NOT_FOUND', 'field': 'recipe_id'}}, 404)), isA<ChatRecipeNotFound>());
  expect(mapChatError(fx({'error': {'code': 'UNAUTHORIZED'}}, 401)), isA<ChatUnauthorized>());
  expect(mapChatError(fx('x', 401)), isA<ChatUnauthorized>());
  expect((mapChatError(fx({'error': {'code': 'VALIDATION_ERROR', 'field': 'message'}})) as ChatInvalid).field, 'message');
  expect((mapChatError(fx({'error': {'code': 'IDEMPOTENCY_CONFLICT'}}, 422)) as ChatFailed).code, 'IDEMPOTENCY_CONFLICT');
});
test('mất mạng và body lạ không crash', () {
  expect(mapChatError(const FunctionsFetchException(details: 'x')), isA<ChatOffline>());
  expect(mapChatError(TimeoutException('x')), isA<ChatOffline>());
  expect(mapChatError(fx('<html>', 502)), isA<ChatFailed>());
  expect(mapChatError(fx({'error': {'code': 42}}, 500)), isA<ChatFailed>());
  expect(mapChatError(const FormatException('x')), isA<ChatFailed>());
});
test('send gửi body đúng, timeout thành ChatOffline', () async {
  Map<String, Object>? body;
  final ok = SupabaseChatRepository(invoke: (p, {required method, body: b, query}) async { body = b; return FunctionResponse(data: recommendOk, status: 200); });
  await ok.send(ChatRequest(meal: MealType.lunch));
  expect(body, {'meal_type': 'lunch'});
  final slow = SupabaseChatRepository(invoke: (p, {required method, body, query}) => Completer<FunctionResponse>().future, timeout: const Duration(milliseconds: 10));
  await expectLater(slow.send(ChatRequest(meal: MealType.lunch)), throwsA(isA<ChatOffline>()));
});
test('mealBudget gọi RPC với p_meal_type', () async {
  String? fn; Map<String, Object>? params;
  final r = SupabaseChatRepository(rpc: (f, p) async { fn = f; params = p; return {'meal_type': 'dinner', 'status': 'ok', 'target_kcal': 612, 'base_kcal': 590, 'remaining_kcal': 816, 'daily_kcal': 1968}; });
  final b = await r.mealBudget(MealType.dinner);
  expect(fn, 'meal_calorie_budget'); expect(params, {'p_meal_type': 'dinner'});
  expect(b.targetKcal, 612); expect(b.remainingKcal, 816);
});
```

- [ ] **Step 2: Chạy `flutter test test/chat/chat_repository_test.dart`**: FAIL.
- [ ] **Step 3: Cài đặt** theo Interfaces. Đọc body lỗi theo cách của `_errorBody` trong `meal_log_repository.dart` (chép sang, không import hàm private).
- [ ] **Step 4: Chạy lại**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(chat): recommend-ai repository and error mapping`

---

### Task 3: `markdown_lite`

**Files:**
- Create: `app/lib/features/chat/markdown_lite.dart`
- Test: `app/test/chat/markdown_lite_test.dart`

**Interfaces:**
- Produces:
  - `enum MdKind { paragraph, bullet, numbered }`.
  - `class MdRun { final String text; final bool bold; }` (có `==`).
  - `class MdBlock { final MdKind kind; final String? marker; final List<MdRun> runs; }`. `marker` là `"•"` cho bullet và `"1."`, `"2."`… cho numbered.
  - `List<MdBlock> parseMarkdownLite(String s)`, theo §5.6. Ghép runs cạnh nhau cùng kiểu đậm.
  - `TextSpan mdToSpan(MdBlock b, TextStyle base)`: đậm dùng `FontWeight.w700`. Widget hiển thị khối (thụt lề bullet) viết ở Task 7.

- [ ] **Step 1: Viết test fail**

```dart
List<MdRun> runs(String s) => parseMarkdownLite(s).single.runs;
const t = MdRun.new;
test('đậm, nhiều cặp trên một dòng', () {
  expect(runs('Món **Bún riêu**: khoảng **511 kcal**.'),
      [t('Món ', false), t('Bún riêu', true), t(': khoảng ', false), t('511 kcal', true), t('.', false)]);
});
test('** lẻ hiện nguyên văn', () {
  expect(runs('Giá **rẻ'), [t('Giá **rẻ', false)]);
  expect(runs('**a** và **b'), [t('a', true), t(' và **b', false)]);
});
test('gạch đầu dòng và đánh số', () {
  final b = parseMarkdownLite('Gợi ý:\n- Nhiều đạm\n• Nấu 45 phút\n1. Sơ chế\n2. Nấu');
  expect(b.map((x) => x.kind), [MdKind.paragraph, MdKind.bullet, MdKind.bullet, MdKind.numbered, MdKind.numbered]);
  expect(b[1].marker, '•'); expect(b[4].marker, '2.');
  expect(b[1].runs.single.text, 'Nhiều đạm');
});
test('chuỗi rỗng, dòng trống, ký tự lạ', () {
  expect(parseMarkdownLite(''), isEmpty);
  expect(parseMarkdownLite('a\n\nb'), hasLength(2));
  expect(runs('# tiêu đề _x_ [link](u)'), [t('# tiêu đề _x_ [link](u)', false)]);
});
```

- [ ] **Step 2: Chạy `flutter test test/chat/markdown_lite_test.dart`**: FAIL.
- [ ] **Step 3: Cài đặt.** Tách dòng theo `\n`, bỏ khoảng trắng hai đầu. Trong mỗi dòng, quét `**` theo cặp từ trái sang phải; cặp cuối không đủ thì giữ nguyên văn cả `**`.
- [ ] **Step 4: Chạy lại**: PASS.
- [ ] **Step 5: Commit**: `feat(chat): minimal markdown renderer`

---

### Task 4: `ChatController`

**Files:**
- Create: `app/lib/features/chat/chat_controller.dart`, `app/test/helpers/fake_chat_history.dart`
- Test: `app/test/chat/chat_controller_test.dart`

**Interfaces:**
- Consumes: Task 1–2. `RequestKeys` (`meal_logs/request_keys.dart`), `LogRequest`, `AddResult`, `MealLogItem`, `Budget`.
- Produces:
  - **`abstract class ChatHistorySource`**: `Future<RestoredChat> restore({required String today, required MealType meal})` và `Future<void> deleteAll()`. Task 4b cài đặt bản thật.
  - **`typedef LoggedSink = AddResult Function(MealLogItem item, Budget budget, MealType meal, bool replayed)`**.
  - **`enum QuickChip { suggest, soup, protein, swap, howToCook, nutrition }`**: `label` là "Gợi ý món", "Món nước, ít dầu mỡ", "Món nhiều đạm", "Đổi món khác", "Nấu thế nào?", "Dinh dưỡng". `soup` và `protein` gửi `label` qua `sendText`.
  - **`enum LoadState { loading, ready, failed, profileMissing }`**.
  - **Constructor**:
    ```
    ChatController({required ChatRepository repo, required ChatHistorySource history, required MealType meal,
      required LoggedSink onLogged, void Function(Map<String, bool>) onFavorites = _ignore,
      Future<void> Function()? onUnauthorized, DateTime Function() now = vnNow, RequestKeys? keys,
      Duration slowAfter = const Duration(seconds: 8), Duration historyGrace = const Duration(seconds: 3)})
    ```
  - **Getter**:
    - `turns`, `sessionId`, `rejectedIds`, `meal`.
    - `budget` (`MealBudget?`), `loggedKcal` (`double?`), `loggedRemaining` (`double?`); hai trường sau dành cho dải "đã ghi", có giá trị sau `LoggedReply`.
    - `budgetState`, `historyState` (kiểu `LoadState`).
    - `busy`, `slow`, `profileMissing`, `lockedUntil`, `Duration? lockRemaining`.
    - `canSend`: `!busy && !profileMissing && not locked && !(historyState == loading && còn trong historyGrace)`.
    - `currentRecipe`.
    - `List<QuickChip> quickChips`: theo §5.3; khi `lastWasOutOfScope` thì trả `[suggest, soup, protein]`.
  - **Hàm** (thứ tự và quy tắc theo §5.3; bỏ qua khi `!canSend`, trừ `changeMeal`/`newConversation`/`clearHistory`/`retryHistory`):
    - `Future<void> init()`.
    - `Future<void> suggest()`, `sendText(String)`, `swap()`, `howToCook()`, `nutrition()`.
    - `Future<AddResult?> accept()`, `Future<AddResult?> retry()`.
    - `Future<void> changeMeal(MealType)`, `void newConversation()`, `Future<void> clearHistory()` (lỗi thì ném lại), `Future<void> retryHistory()`.
    - `Future<void> refreshBudget()`: đặt `loggedKcal`/`loggedRemaining` về null rồi tải lại `mealBudget(meal)`. Màn gọi hàm này sau Hoàn tác.
  - `ChatHistorySource.restore` nhận thêm `required MealType meal` (bữa đang chọn), để Task 4b quyết thẻ nào còn hành động.
  - **Quy tắc thêm**:
    - Trong `init`, khi `restore` xong thì `turns` = kết quả, hoặc `[GreetingTurn(meal)]` nếu rỗng. Nếu người dùng đã gửi tin trước khi `restore` xong (sau `historyGrace`) thì **bỏ** kết quả `restore`.
    - Sau `LoggedReply`: gọi `onLogged(item, dayBudget, meal, replayed)` và trả `AddResult` đó; `keys.succeeded()`.
    - Tin `UserTurn` failed: `retry()` gửi lại đúng `ChatRequest` đã lưu (so bằng `==`).
  - **`FakeChatHistory implements ChatHistorySource`**: `RestoredChat result`, `Object? error`, `Completer<void>? gate`, `int deleteCalls`, `Object? deleteError`.

- [ ] **Step 1: Viết test fail** (`FakeChatRepository`, `FakeChatHistory`, `clock` giả; `onLogged` giả ghi lại lời gọi và trả `AddResult(item, budget, replayed: false)`)

```dart
late FakeChatRepository repo; late FakeChatHistory hist; late List<(MealLogItem, MealType)> logged;
var clock = DateTime.utc(2026, 12, 4, 19);
ChatController make({RequestKeys? keys}) => ChatController(repo: repo, history: hist, meal: MealType.dinner, now: () => clock,
    keys: keys, slowAfter: const Duration(milliseconds: 5), historyGrace: Duration.zero,
    onLogged: (i, b, m, r) { logged.add((i, m)); return AddResult(item: i, budget: b, replayed: r); });

test('C1 mở chat: không gọi send, gọi mealBudget 1 lần, chip mặc định', () async {
  final c = make(); await c.init();
  expect(repo.sent, isEmpty); expect(repo.budgetCalls, 1);
  expect(c.turns.single, isA<GreetingTurn>());
  expect(c.quickChips, [QuickChip.suggest, QuickChip.soup, QuickChip.protein]);
});
test('C1b/C2 session_id lưu lại; thiếu thì giữ nguyên', () async {
  final c = make(); await c.init();
  repo.replies.addAll([reply(recommendOk), reply(recommendLowFallbackSql)]);
  await c.suggest();
  expect(repo.sent[0].toBody().containsKey('session_id'), isFalse);
  await c.swap();
  expect(repo.sent[1].sessionId, 'a1b2');
  expect(c.sessionId, 'a1b2');
});
test('C3 đổi món tích luỹ, không trùng, quá 50 bỏ cũ nhất', () async {
  final c = make(); await c.init();
  for (var i = 0; i < 52; i++) { repo.replies.add(recommendWith('r$i')); }
  await c.suggest();
  for (var i = 0; i < 51; i++) { await c.swap(); }
  expect(c.rejectedIds, hasLength(50));
  expect(c.rejectedIds.first, 'r1');
  expect(c.rejectedIds.toSet(), hasLength(50));
});
test('C4 đổi bữa và trò chuyện mới reset rejected', () async {
  final c = make(); await c.init();
  repo.replies.addAll([recommendWith('a'), recommendWith('b')]);
  await c.suggest(); await c.swap();
  await c.changeMeal(MealType.snack);
  expect(c.rejectedIds, isEmpty); expect(c.sessionId, isNotNull); expect(c.currentRecipe, isNull);
  c.newConversation();
  expect(c.sessionId, isNull); expect(c.turns.single, isA<GreetingTurn>());
});
test('C5 ăn món này, mất mạng, gửi lại: cùng khoá, 1 món, không nhân đôi tin user', () async {
  final c = make(); await c.init();
  repo.replies.addAll([recommendWith('a'), const ChatOffline(), reply(logged)]);
  await c.suggest();
  expect(await c.accept(), isNull);
  expect((c.turns.whereType<UserTurn>().last).failed, isTrue);
  final r = await c.retry();
  expect(r, isNotNull);
  expect(repo.sent[1].clientRequestId, repo.sent[2].clientRequestId);
  expect(repo.sent[1].clientRequestId, isNotNull);
  expect(logged, hasLength(1));
  expect(c.turns.whereType<UserTurn>().where((u) => u.text == 'Ăn món này'), hasLength(1));
});
test('C6 bấm Ăn món này 2 lần nhanh chỉ 1 request', () async {
  final c = make(); await c.init();
  repo.replies.add(recommendWith('a')); await c.suggest();
  repo.gate = Completer(); repo.replies.add(reply(logged));
  final f1 = c.accept(); final f2 = c.accept();
  repo.gate!.complete(); await Future.wait([f1, f2]);
  expect(repo.sent.where((s) => s.acceptedRecipeId != null), hasLength(1));
});
test('C6b ghi xong: thẻ mất hành động, currentRecipe null, dải đã ghi', () async {
  final c = make(); await c.init();
  repo.replies.addAll([recommendWith('a'), reply(logged)]); await c.suggest();
  final r = await c.accept();
  expect(r!.item.macros.kcal, 442);
  expect(logged.single.$2, MealType.dinner);
  expect(c.currentRecipe, isNull);
  expect(c.turns.whereType<AssistantTurn>().where((t) => t.actionable), isEmpty);
  expect(c.loggedKcal, 442);
  await c.refreshBudget(); // sau Hoàn tác
  expect(c.loggedKcal, isNull); expect(repo.budgetCalls, 2);
  expect(c.currentRecipe, isNull);
});
test('C7 nấu thế nào / dinh dưỡng gửi intent + recipe_id của thẻ', () async {
  final c = make(); await c.init();
  repo.replies.addAll([recommendWith('a'), reply(howToCook), reply(nutrition)]);
  await c.suggest(); await c.howToCook(); await c.nutrition();
  expect(repo.sent[1].intent, ChatIntent.howToCook); expect(repo.sent[1].recipeId, 'a');
  expect(repo.sent[2].intent, ChatIntent.nutrition); expect(repo.sent[2].recipeId, 'a');
});
test('C8/C9 goal_reached và out_of_scope: không thẻ, chip mặc định', () async {
  final c = make(); await c.init();
  repo.replies.addAll([reply(goalReached), reply(outOfScope)]);
  await c.suggest(); expect(c.currentRecipe, isNull); expect(c.quickChips, isNot(contains(QuickChip.swap)));
  await c.sendText('thời tiết hôm nay');
  expect((c.turns.last as AssistantTurn).kind, AssistantKind.outOfScope);
  expect(c.quickChips, [QuickChip.suggest, QuickChip.soup, QuickChip.protein]);
});
test('C10/C11 fallback và sql vẫn hiện thẻ đủ số', () async {
  final c = make(); await c.init();
  repo.replies.add(reply(recommendLowFallbackSql)); await c.suggest();
  final a = c.turns.last as AssistantTurn;
  expect(a.fallback, isTrue);
  expect((a.cards.first as CardRecipe).r.kcal, 240.0);
  expect(a.actionable, isTrue);
});
test('C12 429 khoá đúng thời gian rồi tự mở', () async {
  final c = make(); await c.init();
  repo.replies.add(const ChatRateLimited(Duration(seconds: 720)));
  await c.suggest();
  expect(c.lockedUntil, clock.add(const Duration(seconds: 720)));
  expect(c.canSend, isFalse);
  await c.suggest(); expect(repo.sent, hasLength(1));
  clock = clock.add(const Duration(seconds: 721));
  expect(c.canSend, isTrue);
});
test('C13 PROFILE_NOT_FOUND từ mealBudget khoá gửi', () async {
  repo.budgetError = const ChatProfileMissing();
  final c = make(); await c.init();
  expect(c.profileMissing, isTrue); expect(c.canSend, isFalse);
});
test('C14 RECIPE_NOT_FOUND: bubble báo, bỏ thẻ hiện tại', () async {
  final c = make(); await c.init();
  repo.replies.addAll([recommendWith('a'), const ChatRecipeNotFound()]);
  await c.suggest(); await c.howToCook();
  expect((c.turns.last as AssistantTurn).kind, AssistantKind.notice);
  expect(c.currentRecipe, isNull);
});
test('C15 401 gọi onUnauthorized', () async {
  var out = 0;
  final c = ChatController(repo: repo, history: hist, meal: MealType.lunch, now: () => clock, historyGrace: Duration.zero,
      onLogged: (i, b, m, r) => AddResult(item: i, budget: b, replayed: r), onUnauthorized: () async => out++);
  await c.init(); repo.replies.add(const ChatUnauthorized());
  await c.suggest();
  expect(out, 1);
});
test('C16 mất mạng: bubble lỗi, gửi lại không thêm tin user', () async {
  final c = make(); await c.init();
  repo.replies.addAll([const ChatOffline(), reply(recommendOk)]);
  await c.sendText('Món nước');
  await c.retry();
  expect(c.turns.whereType<UserTurn>(), hasLength(1));
  expect(c.turns.whereType<UserTurn>().single.failed, isFalse);
  expect(repo.sent[0], repo.sent[1]);
});
test('C17 chữ rỗng hoặc > 500 ký tự không gửi', () async {
  final c = make(); await c.init();
  await c.sendText('   '); await c.sendText('a' * 501);
  expect(repo.sent, isEmpty);
});
test('C18 chờ lâu bật slow, xong thì tắt', () async {
  final c = make(); await c.init();
  repo.gate = Completer(); repo.replies.add(reply(recommendOk));
  final f = c.suggest();
  await Future<void>.delayed(const Duration(milliseconds: 20));
  expect(c.slow, isTrue);
  repo.gate!.complete(); await f;
  expect(c.slow, isFalse);
});
test('C19 is_favorite được đẩy sang onFavorites', () async {
  Map<String, bool>? seeded;
  final c = ChatController(repo: repo, history: hist, meal: MealType.lunch, now: () => clock, historyGrace: Duration.zero,
      onLogged: (i, b, m, r) => AddResult(item: i, budget: b, replayed: r), onFavorites: (m) => seeded = m);
  await c.init(); repo.replies.add(reply(recommendOk)); await c.suggest();
  expect(seeded, containsPair('8f1c', false));
});
test('lịch sử về muộn sau khi đã gửi thì bị bỏ; dispose huỷ timer', () async {
  hist.gate = Completer(); hist.result = restoredWith(sessionId: 'old');
  final c = make();
  final f = c.init();
  await Future<void>.delayed(Duration.zero);
  repo.replies.add(reply(recommendOk)); await c.suggest();
  hist.gate!.complete(); await f;
  expect(c.sessionId, 'a1b2');
  c.dispose();
});
```

(`reply(json)` = `ChatReply.fromJson(json, meal: …)`. `recommendWith(id)` dựng `RecommendReply` một món có `id`. `restoredWith(...)` dựng `RestoredChat`. Các helper này để trong `chat_fixtures.dart`.)

- [ ] **Step 2: Chạy `flutter test test/chat/chat_controller_test.dart`**: FAIL.
- [ ] **Step 3: Cài đặt** theo Interfaces và §5.3.
  - `accept` dựng khoá bằng `keys.keyFor(LogRequest.recipe(refId: id, servings: 1, meal: meal, date: isoDate(now())))`.
  - Lỗi `ChatOffline` thì `markNetworkError()`; `IDEMPOTENCY_CONFLICT` thì `reset()`.
- [ ] **Step 4: Chạy lại**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(chat): chat controller`

---

### Task 4b: `ChatHistoryRepository` + `chat_history_rebuild` + `RecipeLookup`

**Files:**
- Create: `app/lib/features/recipes/recipe_lookup.dart`, `app/lib/features/chat/chat_history_repository.dart`, `app/lib/features/chat/chat_history_rebuild.dart`
- Test: `app/test/recipes/recipe_lookup_test.dart`, `app/test/chat/chat_history_rebuild_test.dart`

**Interfaces:**
- Consumes: Task 1, Task 4 (`ChatHistorySource`). `RecipeCatalog`, `RecipeRepository.fetchDetail`, `Allergen`.
- Produces:
  - **`LookupResult`** (sealed): `LookupFound(Recipe recipe)`, `LookupGone()`, `LookupFailed()`.
  - **`RecipeLookup({required RecipeCatalog catalog, required RecipeRepository repo})`**:
    - `Future<Map<String, LookupResult>> resolve(Iterable<String> ids)` theo §5.7. Mỗi id gọi `fetchDetail` tối đa một lần trong một lần `resolve`. `fetchDetail` trả `RecipeDetail?`, nên kết quả là `LookupFound(detail.recipe)`.
    - `List<Allergen> get allergens => catalog.allergens`.
  - **`ChatSessionRow({required String id, DateTime? updatedAt})`**.
  - **`abstract class ChatHistoryRepository`**: `Future<ChatSessionRow?> latestSession()`, `Future<List<Map<String, dynamic>>> recentMessages(String sessionId, {int limit = 60})` (đã đảo lại theo thời gian tăng dần), `Future<void> deleteAll()`.
  - **`SupabaseChatHistoryRepository`**: truy vấn đúng như §5.4. `deleteAll` dùng `.eq('user_id', supabase.auth.currentUser!.id)`. Không test (mỏng).
  - **`Set<String> recipeIdsIn(List<Map<String, dynamic>> rows)`**: chỉ lấy 4 id đầu của mỗi lượt gợi ý (`const kRestoredCards = 4`).
  - **`RestoredChat rebuildChat(List<Map<String, dynamic>> rows, Map<String, LookupResult> recipes, {required String sessionId, required String today, required MealType meal, required List<Allergen> allergens})`**: theo bảng và quy tắc §5.4.
    - Thẻ có hành động khi: hôm nay, `meal_type` trùng `meal` (thiếu thì coi như trùng), và chưa có tin `logged_item_id` sau nó.
    - `rejectedIds` lấy từ tin user `intent == recommend` gần nhất, kể cả mảng rỗng. Chỉ dùng khi tin đó là hôm nay và cùng bữa.
    - Ngày VN của tin: `isoDate(DateTime.parse(created_at).toUtc().add(7h))`.
    - `DateDivider` mang `isoDate`; nhãn "Thứ Sáu, 27/11" do widget dựng.
    - Thẻ không có `matchReason`. `LookupFound` → `CardRecipe(SuggestedRecipe.fromRecipe)`, `LookupGone` → `CardGone`, `LookupFailed` → `CardFailed`.
  - **`ChatHistoryLoader({required ChatHistoryRepository repo, required RecipeLookup lookup}) implements ChatHistorySource`**:
    - `restore`: `latestSession()`; null thì trả `RestoredChat.empty`. Có phiên thì `recentMessages` → `lookup.resolve(recipeIdsIn(rows))` (đúng **một** lần) → `rebuildChat`.
    - `deleteAll` chuyển xuống repo.

- [ ] **Step 1: Viết test fail**

```dart
// recipe_lookup_test.dart (FakeRecipeRepository: thêm bộ đếm detailCalls: List<String>, và failDetail: Set<String> ném lỗi)
test('id có trong catalog thì không gọi fetchDetail; id trùng tra 1 lần', () async {
  repo.recipes = [recipe(id: 'a')]; repo.details['b'] = detail(id: 'b');
  final r = await RecipeLookup(catalog: catalog, repo: repo).resolve(['a', 'b', 'b', 'a']);
  expect(r['a'], isA<LookupFound>()); expect(r['b'], isA<LookupFound>());
  expect(repo.detailCalls, ['b']);
});
test('H10 catalog lỗi: mọi id qua fetchDetail, mỗi id 1 lần', () async {
  repo.failCatalogWith = Exception('offline'); repo.details['a'] = detail(id: 'a');
  final r = await RecipeLookup(catalog: catalog, repo: repo).resolve(['a', 'c', 'a']);
  expect(repo.detailCalls..sort(), ['a', 'c']);
  expect(r['c'], isA<LookupGone>());
});
test('fetchDetail ném lỗi → LookupFailed, không ảnh hưởng id khác', () async {
  repo.failDetail = {'x'}; repo.details['y'] = detail(id: 'y');
  final r = await RecipeLookup(catalog: catalog, repo: repo).resolve(['x', 'y']);
  expect(r['x'], isA<LookupFailed>()); expect(r['y'], isA<LookupFound>());
});

// chat_history_rebuild_test.dart: rows dựng bằng helper userRow / botRow trong chat_fixtures.dart
const today = '2026-12-04';
test('H2 hai lượt gợi ý hôm nay: chỉ lượt mới nhất có hành động; rejected từ tin user gần nhất', () {
  final rows = [
    userRow('Gợi ý món', at: '2026-12-04T05:00:00Z', intent: 'recommend'),
    botRow(intent: 'recommend', ids: ['a', 'b'], at: '2026-12-04T05:00:05Z'),
    userRow('', at: '2026-12-04T05:01:00Z', intent: 'recommend', rejected: ['a']),
    botRow(intent: 'recommend', ids: ['c'], at: '2026-12-04T05:01:05Z'),
  ];
  final r = rebuildChat(rows, found(['a', 'b', 'c']), sessionId: 's', today: today, meal: MealType.lunch, allergens: const []);
  final bots = r.turns.whereType<AssistantTurn>().toList();
  expect(bots.map((b) => b.actionable), [false, true]);
  expect(r.currentRecipe!.id, 'c');
  expect(r.rejectedIds, ['a']);
  expect(r.turns.whereType<UserTurn>().last.text, 'Gợi ý món'); // content rỗng → nhãn theo intent
  expect(r.turns.whereType<DateDivider>(), isEmpty);
});
test('H3 phiên hôm qua: vạch ngày, rejected rỗng, giữ session, không hành động', () {
  final rows = [userRow('x', at: '2026-12-03T12:00:00Z', rejected: ['a']), botRow(intent: 'recommend', ids: ['b'], at: '2026-12-03T12:00:05Z')];
  final r = rebuildChat(rows, found(['b']), sessionId: 's', today: today, meal: MealType.lunch, allergens: const []);
  expect(r.turns.first, isA<DateDivider>()); expect((r.turns.first as DateDivider).date, '2026-12-03');
  expect(r.rejectedIds, isEmpty); expect(r.sessionId, 's'); expect(r.currentRecipe, isNull);
});
test('vạch ngày theo giờ VN: 17:30Z ngày 3 là ngày 4 ở VN', () {
  final rows = [botRow(intent: 'out_of_scope', at: '2026-12-03T17:30:00Z')];
  expect(rebuildChat(rows, {}, sessionId: 's', today: today, meal: MealType.lunch, allergens: const []).turns.whereType<DateDivider>(), isEmpty);
});
test('H4/H11 món gỡ và món lỗi', () {
  final rows = [botRow(intent: 'recommend', ids: ['a', 'g', 'f'], at: '2026-12-04T05:00:00Z')];
  final r = rebuildChat(rows, {'a': LookupFound(recipe(id: 'a')), 'g': const LookupGone(), 'f': const LookupFailed()},
      sessionId: 's', today: today, meal: MealType.lunch, allergens: const []);
  final cards = (r.turns.single as AssistantTurn).cards;
  expect(cards[1], isA<CardGone>()); expect(cards[2], isA<CardFailed>());
});
test('H5 đủ loại tin', () {
  final rows = [
    botRow(intent: 'recommend', budgetStatus: 'goal_reached', at: '2026-12-04T01:00:00Z'),
    botRow(intent: 'nutrition', recipeId: 'a', fallback: true, at: '2026-12-04T01:01:00Z'),
    botRow(loggedItemId: 'li1', at: '2026-12-04T01:02:00Z'),
    botRow(intent: 'out_of_scope', at: '2026-12-04T01:03:00Z'),
  ];
  final r = rebuildChat(rows, {'a': LookupFound(recipe(id: 'a', allergenIds: {1}))}, sessionId: 's', today: today,
      meal: MealType.lunch, allergens: [const Allergen(id: 1, name: 'Sữa')]);
  final k = r.turns.whereType<AssistantTurn>().toList();
  expect(k.map((t) => t.kind), [AssistantKind.goalReached, AssistantKind.nutrition, AssistantKind.logged, AssistantKind.outOfScope]);
  expect(k[1].fallback, isTrue); expect(k[1].info!.allergens, ['Sữa']);
  expect(k.every((t) => t.restored), isTrue);
});
test('H6 tin lạ bị bỏ qua', () {
  final rows = [
    {'role': 'system', 'content': 'x', 'created_at': '2026-12-04T01:00:00Z'},
    {'role': 'assistant', 'content': 42, 'metadata': null, 'created_at': '2026-12-04T01:00:01Z'},
    {'role': 'assistant', 'content': 'ok', 'metadata': 'rác', 'created_at': 'không phải ngày'},
    botRow(intent: 'out_of_scope', at: '2026-12-04T01:00:02Z'),
  ];
  expect(rebuildChat(rows, {}, sessionId: 's', today: today, meal: MealType.lunch, allergens: const []).turns, hasLength(1));
});
test('H7 recipeIdsIn gộp, không lặp', () {
  final rows = [botRow(intent: 'recommend', ids: ['a', 'b'], at: '2026-12-04T01:00:00Z'),
                botRow(intent: 'recommend', ids: ['b', 'c'], at: '2026-12-04T01:01:00Z'),
                botRow(intent: 'nutrition', recipeId: 'a', at: '2026-12-04T01:02:00Z')];
  expect(recipeIdsIn(rows), {'a', 'b', 'c'});
});
test('H12 gợi ý hôm nay rồi đã ghi: không hành động', () {
  final rows = [botRow(intent: 'recommend', ids: ['a'], at: '2026-12-04T01:00:00Z'), botRow(loggedItemId: 'x', at: '2026-12-04T01:01:00Z')];
  final r = rebuildChat(rows, found(['a']), sessionId: 's', today: today, meal: MealType.lunch, allergens: const []);
  expect(r.currentRecipe, isNull);
});
test('H13 thẻ bữa trưa, đang chọn bữa tối: chỉ xem, rejected rỗng', () {
  final rows = [userRow('x', at: '2026-12-04T05:00:00Z', intent: 'recommend', rejected: ['z']),
                botRow(intent: 'recommend', ids: ['a'], mealType: 'lunch', at: '2026-12-04T05:00:05Z')];
  final r = rebuildChat(rows, found(['a']), sessionId: 's', today: today, meal: MealType.dinner, allergens: const []);
  expect(r.currentRecipe, isNull); expect(r.rejectedIds, isEmpty);
});
test('H14 tin user recommend gần nhất có rejected rỗng thì rejected rỗng', () {
  final rows = [userRow('x', at: '2026-12-04T05:00:00Z', intent: 'recommend', rejected: ['a']),
                botRow(intent: 'recommend', ids: ['b'], at: '2026-12-04T05:00:05Z'),
                userRow('y', at: '2026-12-04T05:01:00Z', intent: 'recommend', rejected: []),
                botRow(intent: 'recommend', ids: ['c'], at: '2026-12-04T05:01:05Z')];
  expect(rebuildChat(rows, found(['b', 'c']), sessionId: 's', today: today, meal: MealType.lunch, allergens: const []).rejectedIds, isEmpty);
});
test('H15 lượt lưu 10 id: chỉ tra và dựng 4 id đầu', () {
  final ids = [for (var i = 0; i < 10; i++) 'r$i'];
  final rows = [botRow(intent: 'recommend', ids: ids, at: '2026-12-04T01:00:00Z')];
  expect(recipeIdsIn(rows), {'r0', 'r1', 'r2', 'r3'});
  final r = rebuildChat(rows, found(ids.take(4).toList()), sessionId: 's', today: today, meal: MealType.lunch, allergens: const []);
  expect((r.turns.single as AssistantTurn).cards, hasLength(4));
});
test('H1/H7 loader: không phiên → empty; có phiên → resolve đúng 1 lần', () async {
  final hr = FakeHistoryRepo(); // khai báo trong test: latest, rows, calls
  final lk = CountingLookup();  // bọc RecipeLookup, đếm số lần resolve
  expect((await ChatHistoryLoader(repo: hr, lookup: lk).restore(today: today, meal: MealType.lunch)).sessionId, isNull);
  hr.latest = const ChatSessionRow(id: 's'); hr.rows = [botRow(intent: 'recommend', ids: ['a', 'a'], at: '2026-12-04T01:00:00Z')];
  await ChatHistoryLoader(repo: hr, lookup: lk).restore(today: today, meal: MealType.lunch);
  expect(lk.calls, 1);
});
```

(`CountingLookup extends RecipeLookup` ghi đè `resolve`. Nếu không tiện thì đổi `ChatHistoryLoader` nhận `Future<Map<String, LookupResult>> Function(Iterable<String>) resolve`; khi đó ghi rõ thay đổi trong Interfaces.)

- [ ] **Step 2: Chạy `flutter test test/recipes/recipe_lookup_test.dart test/chat/chat_history_rebuild_test.dart`**: FAIL.
- [ ] **Step 3: Cài đặt** theo Interfaces và §5.4, §5.7. Mở rộng `FakeRecipeRepository` (thêm `detailCalls`, `failDetail`) mà không làm hỏng test cũ.
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(chat): restore latest chat session with recipe lookup`

---

### Task 5: `FavoritesRepository` + `FavoritesStore` + scope

**Files:**
- Create: `app/lib/features/favorites/favorites_repository.dart`, `favorites_store.dart`, `favorites_scope.dart`, `app/test/helpers/fake_favorites_repository.dart`
- Modify: `app/lib/main.dart`, `app/test/helpers/test_app.dart` (tham số `FavoritesStore? favorites`, bọc `FavoritesScope`)
- Test: `app/test/favorites/favorites_store_test.dart`, `app/test/favorites/favorites_repository_test.dart`

**Interfaces:**
- Produces:
  - **Lỗi**: `FavoriteException` (sealed) gồm `FavoriteOffline` và `FavoriteFailed`.
  - **`Object? mapFavoriteError(Object e)`**:
    - Trả `null` khi là lỗi trùng: `PostgrestException` có `code == '23505'`, hoặc `code`/`details` chứa `409`. `null` nghĩa là coi như thành công.
    - Lỗi mạng (như `mapFoodSearchError`) → `FavoriteOffline`; còn lại → `FavoriteFailed`.
  - **`FavoriteRow({required String recipeId, DateTime? createdAt})`**.
  - **`abstract class FavoritesRepository`**: `Future<List<FavoriteRow>> fetch()`, `Future<void> add(String id)`, `Future<void> remove(String id)`. Bản Supabase làm như §5.8, lỗi đi qua `mapFavoriteError`. `final favoritesRepo = SupabaseFavoritesRepository();`
  - **`enum FavoritesStatus { idle, loading, ready, offline, failed }`**.
  - **`FavoritesStore({required FavoritesRepository repo, Stream<String?>? userIdChanges})`**:
    - Getter: `status`, `List<String> ids` (mới thích trước), `int count`, `bool isFavorite(String id)`, `bool isBusy(String id)`.
    - `Future<void> ensureLoaded()`, `Future<void> refresh()`, `Future<void> toggle(String id)` (lỗi thì rollback rồi ném `FavoriteException`), `void seed(Map<String, bool> flags)`, `void clear()`.
    - Các quy tắc theo §5.8; xử lý `userIdChanges` như `RecipeCatalog`.
  - **`FavoritesScope extends InheritedNotifier<FavoritesStore>`**: `of` và `maybeOf`, giống `DiaryScope`.
  - **`main.dart`**: tạo `FavoritesStore(repo: favoritesRepo, userIdChanges: …)`; `builder:` bọc `FavoritesScope` ngoài cùng (bên ngoài `DiaryScope`); `dispose`.
  - **`FakeFavoritesRepository`**: `List<FavoriteRow> rows`, `List<(String op, String id)> calls`, `Map<String, Object> failOnce` (khoá là `fetch`/`add`/`remove`), `Completer<void>? gate`.

- [ ] **Step 1: Viết test fail**

```dart
test('lỗi trùng (23505 / 409) coi như thành công', () {
  expect(mapFavoriteError(const PostgrestException(message: 'dup', code: '23505')), isNull);
  expect(mapFavoriteError(const PostgrestException(message: 'x', code: '409')), isNull);
  expect(mapFavoriteError(const SocketException('x')), isA<FavoriteOffline>());
  expect(mapFavoriteError(StateError('x')), isA<FavoriteFailed>());
});
test('tải: thứ tự mới thích trước, gọi trùng 1 request', () async {
  repo.rows = [FavoriteRow(recipeId: 'b'), FavoriteRow(recipeId: 'a')];
  await Future.wait([s.ensureLoaded(), s.ensureLoaded()]);
  expect(repo.calls.where((c) => c.$1 == 'fetch'), hasLength(1));
  expect(s.ids, ['b', 'a']); expect(s.count, 2);
});
test('toggle lạc quan; lỗi thì rollback và ném', () async {
  await s.ensureLoaded();
  repo.failOnce['add'] = const FavoriteOffline();
  final f = s.toggle('x');
  expect(s.isFavorite('x'), isTrue);
  await expectLater(f, throwsA(isA<FavoriteOffline>()));
  expect(s.isFavorite('x'), isFalse);
});
test('bấm nhanh 2 lần chỉ 1 request', () async {
  await s.ensureLoaded(); repo.gate = Completer();
  final f1 = s.toggle('x'); final f2 = s.toggle('x');
  repo.gate!.complete(); await Future.wait([f1, f2]);
  expect(repo.calls.where((c) => c.$1 == 'add'), hasLength(1));
  expect(s.isFavorite('x'), isTrue);
});
test('seed bỏ qua id đang busy', () async {
  await s.ensureLoaded(); repo.gate = Completer();
  final f = s.toggle('x');
  s.seed({'x': false, 'y': true});
  expect(s.isFavorite('x'), isTrue); expect(s.isFavorite('y'), isTrue);
  repo.gate!.complete(); await f;
});
test('đổi user: clear và bỏ kết quả về muộn', () async {
  final users = StreamController<String?>();
  final st = FavoritesStore(repo: repo, userIdChanges: users.stream);
  users.add('u1'); await pumpEventQueue();
  repo.rows = [FavoriteRow(recipeId: 'a')]; repo.gate = Completer();
  final f = st.ensureLoaded();
  users.add('u2'); await pumpEventQueue();
  repo.gate!.complete(); await f;
  expect(st.ids, isEmpty); expect(st.status, FavoritesStatus.idle);
});
```

- [ ] **Step 2: Chạy `flutter test test/favorites/`**: FAIL.
- [ ] **Step 3: Cài đặt** theo Interfaces, nối vào `main.dart` và `test_app.dart`.
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(favorites): favorites repository and shared store`

**→ DỪNG** sau Task 5: báo tóm tắt và số test.

---

### Task 6: Token màu, `DiaryStore.applyLogged`, route `/chat`, nối FAB (native)

**Files:**
- Modify: `app/lib/core/theme.dart`, `app/lib/features/meal_logs/diary_store.dart`, `app/lib/core/router.dart`, `app/lib/features/home/dashboard_screen.dart`, `app/lib/features/recipes/recipe_search_screen.dart`
- Create: `app/lib/features/chat/chat_screen.dart` (khung tối thiểu: `ChatScreen({super.key, required MealType meal})`, một `Scaffold` có app bar "Trợ lý Elytra"; hoàn thiện ở Task 7)
- Test: `app/test/meal_logs/diary_store_test.dart` (thêm ca), `app/test/core/router_test.dart` (thêm ca), `app/test/home/dashboard_screen_test.dart` (sửa ca FAB nếu có)

**Interfaces:**
- Consumes: `AddResult`, `MealLogItem`, `Budget`.
- Produces:
  - `AppColors.favorite = Color(0xFFEC4899)`, `AppColors.favoriteContainer = Color(0xFFFCE7F3)`, kèm comment như §8.
  - `AddResult applyLogged(MealLogItem item, Budget budget, {required MealType meal, bool replayed = false})`, theo §5.5. Chữ ký này khớp `LoggedSink` của Task 4 (màn sẽ bọc: `(i, b, m, r) => diary.applyLogged(i, b, meal: m, replayed: r)`).
  - `MealType parseChatMeal(Map<String, String> q, DateTime now)` trong `router.dart`.
  - `GoRoute(path: '/chat', parentNavigatorKey: rootKey)` → `ChatScreen(meal: parseChatMeal(state.uri.queryParameters, vnNow()))`.
  - FAB ở Dashboard và Tìm món: `context.push('/chat')`.

- [ ] **Step 1: Viết test fail**

```dart
// diary_store_test.dart
test('applyLogged: Dashboard và history đổi ngay; undoAdd trả lại', () async {
  await s.ensureDay(s.today);
  final r = rangeEnding(s.today, 7); await s.ensureHistory(r.from, r.to);
  final res = s.applyLogged(item(id: 'L', kcal: 442), budgetAfter(442), meal: MealType.dinner);
  expect(s.day(s.today).log!.find('L'), isNotNull);
  expect(s.historyView(r.from, r.to)!.days.last.kcal, 442);
  await s.undoAdd(res);
  expect(s.day(s.today).log!.find('L'), isNull);
  expect(repo.calls.where((c) => c.$1 == 'delete').map((c) => c.$2), ['L']);
});
test('applyLogged: item thiếu date/meal thì lấy hôm nay và bữa truyền vào', () async {
  await s.ensureDay(s.today);
  s.applyLogged(item(id: 'L', date: null, mealType: null), budgetAfter(100), meal: MealType.snack);
  expect(s.day(s.today).log!.mealOf('L'), MealType.snack);
});
// router_test.dart
test('parseChatMeal', () {
  final now = DateTime.utc(2026, 12, 4, 19);
  expect(parseChatMeal({'meal': 'lunch'}, now), MealType.lunch);
  expect(parseChatMeal({'meal': 'brunch'}, now), MealType.dinner);
  expect(parseChatMeal({}, now), MealType.dinner);
});
testWidgets('/chat che thanh tab', (t) async {
  final r = await pumpTestApp(t, auth: FakeAuth(isLoggedIn: true), catalog: catalog, initialLocation: '/recipes');
  r.push('/chat?meal=dinner'); await t.pumpAndSettle();
  expect(find.byType(NavigationBar), findsNothing);
  expect(find.text('Trợ lý Elytra'), findsOneWidget);
});
testWidgets('FAB Tìm món mở /chat thay vì Sắp có', (t) async {
  await pumpTestApp(t, auth: FakeAuth(isLoggedIn: true), catalog: catalog, initialLocation: '/recipes');
  await t.tap(find.byType(FloatingActionButton)); await t.pumpAndSettle();
  expect(find.text('Sắp có'), findsNothing);
  expect(find.text('Trợ lý Elytra'), findsOneWidget);
});
```

(`budgetAfter(k)` và tham số `date`/`mealType` của `item(...)`: thêm vào `meal_log_fixtures.dart` nếu chưa có.)

- [ ] **Step 2: Chạy `flutter test test/meal_logs/diary_store_test.dart test/core/router_test.dart`**: FAIL.
- [ ] **Step 3: Cài đặt** theo Interfaces. `applyLogged` dùng lại `_upsert` và `_afterMutation`, không viết đường cập nhật riêng.
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(core): favorite colors, chat route and diary applyLogged`

---

### Task 7: Màn Chat + widget (native)

**Files:**
- Modify: `app/lib/features/chat/chat_screen.dart`
- Create:
  - `app/lib/features/chat/widgets/message_bubble.dart`: `UserBubble`, `AssistantBubble` (avatar, Markdown, ghi chú fallback), `MarkdownLiteText`.
  - `suggestion_card.dart`: `SuggestionCard({required SuggestedRecipe r, required bool showPick, Widget? favorite, VoidCallback? onTap})`.
  - `other_recipes.dart`: `OtherRecipeRow`.
  - `action_chips.dart`: lưới 2 × 2, có `enabled`.
  - `quick_chips.dart`.
  - `nutrition_card.dart`: dùng `MacroBar` của Sprint 5.
  - `typing_indicator.dart`: `TypingIndicator({bool animate = true, bool slow = false})`.
  - `budget_strip.dart`: biến thể Bình thường / Nhắc / Đạt mục tiêu / Đã ghi.
  - `chat_input.dart`: Thường / Có chữ / Khoá, `maxLength` 500, bộ đếm từ 450.
  - `chat_banners.dart`: banner lịch sử lỗi, banner 429 đếm ngược, khối chưa có hồ sơ.
  - `meal_sheet.dart`.
- Test: `app/test/chat/chat_screen_test.dart`, `app/test/chat/chat_widgets_test.dart`

**Interfaces:**
- Consumes: Task 1–4b, 6. `RecipeImage` (`recipe_card.dart`), `MacroBar` (`home/widgets/macro_bar.dart`), `DiaryScope`, `RecipeScope`, `FavoritesScope` (chỉ để seed; tim ở Task 8), `vn_date.dart`.
- Produces:
  - **Constructor**: `ChatScreen({super.key, required MealType meal, ChatRepository? repo, ChatHistorySource? history, Future<void> Function()? onUnauthorized, bool animateTyping = true})`.
  - **Mặc định khi không tiêm**:
    - `repo`: `chatRepo`.
    - `history`: `ChatHistoryLoader(repo: SupabaseChatHistoryRepository(), lookup: RecipeLookup(catalog: RecipeScope.of(context), repo: recipeRepo))`.
    - `onUnauthorized`: `authRepo.signOut`.
    - `onLogged`: `DiaryScope.of(context).applyLogged`.
    - `onFavorites`: `FavoritesScope.maybeOf(context)?.seed`.
  - **Vòng đời**: controller tạo trong `didChangeDependencies` lần đầu, `init()` ngay; `dispose` controller.
  - **Hành vi**: bố cục, trạng thái và thao tác theo §7.1 và bảng khung 00a–15.
    - Snackbar sau "Ăn món này": "Đã thêm vào bữa ${meal.labelVi}", hiện 4 s. Nút "Hoàn tác" gọi `await DiaryScope.of(context).undoAdd(r)` rồi `controller.refreshBudget()`.
    - "Xoá lịch sử chat": hộp xác nhận (00f), xác nhận thì `clearHistory()`, lỗi thì snackbar "Chưa xoá được, thử lại".
  - Thẻ món có ô `favorite` để trống (null) cho tới Task 8.

- [ ] **Step 1: Viết test fail** (`MaterialApp` thuần; tiêm `FakeChatRepository`, `FakeChatHistory`, `DiaryScope`, `RecipeScope`, `FavoritesScope` với bản giả; `animateTyping: false`)

```dart
testWidgets('mở màn: chào + chip mặc định, không gọi AI', (t) async {
  await pumpChat(t);
  expect(find.textContaining('Chào bạn!'), findsOneWidget);
  expect(find.text('Gợi ý món'), findsOneWidget);
  expect(chatRepo.sent, isEmpty);
});
testWidgets('gợi ý: thẻ món số kiểu VN, match_reason, 4 hành động', (t) async {
  await pumpChat(t); chatRepo.replies.add(reply(recommendOk));
  await t.tap(find.text('Gợi ý món')); await t.pumpAndSettle();
  expect(find.text('511 kcal / phần'), findsOneWidget);
  expect(find.text('P 51,2 g'), findsOneWidget);
  expect(find.textContaining('Giàu protein'), findsOneWidget);
  for (final l in ['Ăn món này', 'Đổi món khác', 'Nấu thế nào?', 'Dinh dưỡng']) { expect(find.text(l), findsWidgets); }
});
testWidgets('Markdown đậm render thành w700', (t) async { /* tìm RichText có span 'Bún riêu cua đồng hải sản' fontWeight w700 */ });
testWidgets('fallback có ghi chú AI đang bận', (t) async {
  await pumpChat(t); chatRepo.replies.add(reply(recommendLowFallbackSql));
  await t.tap(find.text('Gợi ý món')); await t.pumpAndSettle();
  expect(find.text('AI đang bận, đây là thông tin từ dữ liệu Elytra.'), findsOneWidget);
});
testWidgets('đang chờ: ô nhập và chip khoá; > 8 s đổi chữ', (t) async { /* gate; pump(9 s); 'Elytra vẫn đang tìm món phù hợp…' */ });
testWidgets('429: banner đếm ngược, ô nhập khoá', (t) async {
  await pumpChat(t); chatRepo.replies.add(const ChatRateLimited(Duration(seconds: 720)));
  await t.tap(find.text('Gợi ý món')); await t.pumpAndSettle();
  expect(find.textContaining('Thử lại sau 12 phút'), findsOneWidget);
});
testWidgets('Ăn món này: Dashboard store có món, snackbar Hoàn tác', (t) async {
  await pumpChat(t); chatRepo.replies.addAll([reply(recommendOk), reply(logged)]);
  await t.tap(find.text('Gợi ý món')); await t.pumpAndSettle();
  await t.tap(find.widgetWithText(FilledButton, 'Ăn món này')); await t.pump();
  expect(find.text('Hoàn tác'), findsOneWidget);
  expect(diary.day(diary.today).log!.items, isNotEmpty);
});
testWidgets('ảnh null dùng RecipeImage placeholder', (t) async { /* thẻ có image_url null → Icons.restaurant_menu */ });
testWidgets('khôi phục: vạch ngày và thẻ cũ không có hành động', (t) async { /* FakeChatHistory.result = restoredWith(...) */ });
```

- [ ] **Step 2: Chạy `flutter test test/chat/`**: FAIL.
- [ ] **Step 3: Cài đặt** theo §7.1, so từng khung với `chat-*.png`. Số đo chính xác lấy bằng `fig-inspect` (ví dụ `893:5107` khung 02, `893:4538` SuggestionCard). Bỏ qua ảnh món khi so.
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(chat): chat screen and widgets`

**→ DỪNG** để nhóm chạy app và so với `chat-*.png`.

---

### Task 8: Tim yêu thích + segmented Yêu thích (native)

**Files:**
- Create: `app/lib/features/favorites/widgets/favorite_button.dart`
- Modify: `app/lib/features/recipes/widgets/recipe_card.dart`, `app/lib/features/recipes/recipe_detail_screen.dart`, `app/lib/features/recipes/recipe_search_screen.dart` (+ controller nếu cần), `app/lib/features/chat/chat_screen.dart` (truyền `FavoriteButton` vào `SuggestionCard` và `OtherRecipeRow`), `app/lib/features/home/dashboard_screen.dart` (`FavoritesScope.maybeOf(context)?.ensureLoaded()`)
- Test: `app/test/favorites/favorite_button_test.dart`, `app/test/favorites/favorites_list_test.dart`, `app/test/recipes/recipe_search_screen_test.dart` (thêm ca)

**Interfaces:**
- Consumes: Task 4b (`RecipeLookup`), Task 5 (`FavoritesStore`, `FavoritesScope`), Task 6 (token).
- Produces:
  - **`FavoriteButton`**: `enum FavoriteStyle { light, onImage }`, `FavoriteButton({super.key, required String recipeId, FavoriteStyle style = FavoriteStyle.light})`, theo §5.8. Không có `FavoritesScope` phía trên thì widget trả `SizedBox.shrink()`, để test cũ không cần scope.
  - **`RecipeCard`**: tim `onImage` ở góc phải trên ảnh.
  - **Chi tiết món**: tim `light` trong `actions` của app bar.
  - **`RecipeSearchScreen`**:
    - `enum RecipeListMode { all, favorites }` và segmented "Tất cả | Yêu thích (n)" như §7.2.
    - Danh sách Yêu thích tra bằng `RecipeLookup.resolve(store.ids)`. Kết quả đã tra được giữ trong state theo id; `store.ids` đổi thì chỉ tra id mới.
    - Lọc theo tên bằng `removeDiacritics(...).toLowerCase().contains(...)`.
    - Đủ 4 trạng thái `fav-01…04`.
  - **`ensureLoaded()`** của `FavoritesStore` được gọi ở `initState` của Dashboard, Tìm món và Chat (không await).

- [ ] **Step 1: Viết test fail**

```dart
testWidgets('tim: Semantics và đổi trạng thái', (t) async {
  await t.pumpWidget(wrapFav(const FavoriteButton(recipeId: 'a')));
  expect(find.bySemanticsLabel('Thêm vào yêu thích'), findsOneWidget);
  await t.tap(find.byType(FavoriteButton)); await t.pump();
  expect(find.bySemanticsLabel('Bỏ yêu thích'), findsOneWidget);
  expect(t.widget<Icon>(find.byIcon(Icons.favorite)).color, AppColors.favorite);
});
testWidgets('lỗi thì rollback và snackbar', (t) async {
  favRepo.failOnce['add'] = const FavoriteOffline();
  await t.pumpWidget(wrapFav(const FavoriteButton(recipeId: 'a')));
  await t.tap(find.byType(FavoriteButton)); await t.pumpAndSettle();
  expect(find.byIcon(Icons.favorite_border), findsOneWidget);
  expect(find.text('Chưa lưu được, thử lại'), findsOneWidget);
});
testWidgets('thích ở chat → tim ở Tìm món đổi theo', (t) async { /* cùng FavoritesStore: tap trong SuggestionCard rồi mở /recipes, RecipeCard có Icons.favorite */ });
testWidgets('segmented Yêu thích (n): có món, thứ tự mới thích trước', (t) async {
  favRepo.rows = [FavoriteRow(recipeId: 'b'), FavoriteRow(recipeId: 'a')];
  await pumpSearch(t); await t.tap(find.textContaining('Yêu thích')); await t.pumpAndSettle();
  expect(find.text('Yêu thích (2)'), findsOneWidget);
  expect(find.textContaining('2 món · mới thích gần đây ở trên'), findsOneWidget);
});
testWidgets('Yêu thích trống, mất mạng có Thử lại', (t) async { /* rows rỗng → 'Chạm ♡ trên món để lưu lại'; failOnce fetch → 'Thử lại' */ });
testWidgets('món yêu thích không có trong catalog: fetchDetail; null thì bỏ', (t) async { /* id 'gone' không có details → không hiện */ });
testWidgets('bỏ tim trong danh sách Yêu thích thì thẻ biến mất', (t) async { /* … */ });
```

- [ ] **Step 2: Chạy `flutter test test/favorites/ test/recipes/recipe_search_screen_test.dart`**: FAIL.
- [ ] **Step 3: Cài đặt** theo §5.8, §7.2. So với `fav-*.png` và `detail-nut-yeu-thich.png` (node `893:4427` FavoriteButton, `893:6198` fav-01).
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(favorites): heart button everywhere and favorites list`

**→ DỪNG** để nhóm chạy app và so với `fav-*.png`, `detail-nut-yeu-thich.png`.

---

### Task 9: Kiểm thử thủ công trên production và kiểm tra cuối nhánh

**Files:**
- Modify: `CLAUDE.md`: thêm vào mục "Kiến trúc app" một dòng về `FavoritesStore`/`FavoritesScope` (gốc app, cạnh `DiaryStore`) và `RecipeLookup` (tra món theo id: catalog trước, thiếu thì `fetchDetail`).
- Create (nếu có response thật): `app/test/chat/fixtures/how_to_cook_fallback.json` + một widget test dùng nó.

- [ ] **Step 1:** `flutter analyze` sạch; `flutter test` toàn bộ PASS. Ghi lại số test.
- [ ] **Step 2:** Kiểm bằng grep, ba lệnh dưới đều không được ra kết quả nào:
  - `grep -rn "supabase\." app/lib/features/chat/*_screen.dart app/lib/features/chat/widgets app/lib/features/favorites/widgets`
  - `grep -rn "Color(0x" app/lib/features`
  - `grep -rn "toLocal()" app/lib`

  Thêm một lần kiểm: `git diff --stat main -- supabase/` phải rỗng.
- [ ] **Step 3:** Chạy app trên máy ảo với tài khoản thật (`flutter run --dart-define-from-file=env.json`), đi hết checklist §9.4 (mục 1–11). Lỗi tìm được thì sửa, kèm test, mỗi lỗi một commit `fix(chat|favorites): …`.
- [ ] **Step 4:** Lưu một response thật có `fallback: true` (nhánh "Nấu thế nào?") làm fixture, viết widget test hiện ghi chú. Đối chiếu `chat_messages.metadata.chat_error` với các lượt app đã hiện ghi chú.
- [ ] **Step 5: Commit**: `test(chat): production fallback fixture` và `docs: note favorites store and recipe lookup in CLAUDE.md`
- [ ] **Step 6:** Review toàn nhánh (`/code-review` hoặc reviewer subagent), sửa, rồi mở PR → `main` (nội dung PR không có `Co-Authored-By`).
