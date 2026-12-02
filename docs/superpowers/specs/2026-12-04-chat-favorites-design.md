# Sprint 6: Chat AI, Món yêu thích – Thiết kế triển khai

Ngày: 04/12/2026 · Nhánh `feat/chat-favorites-ui` (tách từ `main` @ `6d33687`, đã có commit thiết kế `docs/design/sprint6/`).
Thiết kế: `docs/design/sprint6/README.md` (node Figma, component, quy ước) và `docs/design/sprint6/screens/*.png`.
API: `docs/api-contract.md` mục 2 (`/recommend-ai`), 4.4 (`meal_calorie_budget`), 5.1 (`user_favorite_recipes`), 5.2 (`chat_sessions`, `chat_messages`).
Phân tích gốc: `sprint6-task6-phan-tich-chat-ai-yeu-thich.md` (project "Đồ án 1"), mục 2, 3, 5, 7.

## 1. Mục đích

Từ Sprint 1 đến 5, nút "Trợ lý AI" ở Dashboard và Tìm món chỉ báo "Sắp có", và người dùng chưa lưu được món mình thích. Sprint 6 làm hai việc:

- **Chat AI**: gợi ý món cho bữa sắp ăn theo lượng calo còn lại. Người dùng đổi món, ghi món vào nhật ký chỉ với một chạm, hỏi cách nấu và hỏi dinh dưỡng.
- **Món yêu thích**: thả tim ở mọi nơi có món, xem lại danh sách trong tab Món ăn.

Back-end đã chạy trên production. Mọi món và mọi con số đều lấy từ DB; AI chỉ viết lời nói. Đo ngày 23/11: p50 khoảng 3,3 s, p95 khoảng 8 s, nhánh "Nấu thế nào?" rơi về câu mẫu khoảng một nửa số lần. Vì vậy chờ lâu và fallback là trạng thái **bình thường**, phải trông ổn như lúc AI trả lời.

## 2. Mục tiêu / Không làm / Thất bại nếu

**Mục tiêu**
- Màn Chat `/chat?meal=` trên root navigator (che thanh tab), mở từ FAB ở Dashboard và Tìm món. Có đủ 21 khung trong `chat-*.png`: 00a–00f, 01–15.
- Khôi phục phiên gần nhất khi mở màn. Menu ⋮ có "Cuộc trò chuyện mới" và "Xoá lịch sử chat".
- "Ăn món này" ghi 1 phần qua `DiaryStore`, nên Dashboard và Nhật ký đổi số ngay; có Hoàn tác.
- Tim (`FavoriteButton`) trên thẻ món trong chat, `RecipeCard`, app bar Chi tiết món. Segmented "Tất cả | Yêu thích (n)" ở tab Món ăn, đủ 4 khung `fav-*.png`.
- Unit test cho flow chatbot và mọi nhánh fallback/lỗi (bảng §9), cùng checklist thủ công trên production.

**Không làm**
- Sửa `supabase/`.
- Chat bằng giọng nói hoặc ảnh, nhiều phiên song song, màn danh sách phiên, AI tự lên thực đơn.
- Chọn khẩu phần khi "Ăn món này": luôn 1 phần, muốn đổi thì sửa trong Nhật ký.
- Kiểm duyệt món upload.
- Gọi Figma MCP (hết lượt gói Starter). Số đo lấy từ `screens/` hoặc `fig-inspect` trên `Elytra.fig` local.

**Thất bại nếu** (kể cả khi chạy được)
- Mở màn Chat là tự gọi `/recommend-ai`, tức tốn lượt AI dù người dùng chưa hỏi gì.
- Số trên thẻ món hoặc thẻ dinh dưỡng lấy từ chữ AI viết, không lấy từ JSON hay catalog.
- "Ăn món này" xong mà Dashboard hoặc Nhật ký không đổi số, hoặc retry khi mạng chập chờn làm món bị ghi hai lần.
- Tim ở chat, Tìm món, Chi tiết món và danh sách Yêu thích lệch nhau.
- Món đã từ chối hôm qua vẫn bị loại khỏi gợi ý hôm nay sau khi khôi phục phiên.
- Bị 429 mà vẫn gửi được, hoặc bị khoá lâu hơn `retry_after_seconds`.
- Dùng ảnh minh hoạ trong Figma làm asset ảnh món.

## 3. Ràng buộc

- Giữ quy ước `CLAUDE.md` và Global Constraints của plan Sprint 5. Commit và PR không có dòng `Co-Authored-By`.
- Không thêm package. Markdown tự render (§5.6), không dùng `flutter_markdown` (đã ngừng phát triển).
- Màu chỉ dùng `AppColors`. Thêm 2 token: `favorite` `#EC4899`, `favoriteContainer` `#FCE7F3`. `favorite` chỉ dùng cho icon và số đếm, không dùng làm màu chữ thường; chữ trên `favoriteContainer` dùng `textPrimary`.
- **Ảnh món** luôn lấy từ `image_url` của API: `suggested_recipes[].image_url` khi chat, `Recipe.imageUrl` của catalog hoặc `fetchDetail` khi khôi phục phiên và ở danh sách Yêu thích. Null hoặc lỗi tải thì dùng `RecipeImage` (placeholder của `RecipeCard`). Ảnh trong Figma chỉ để giữ chỗ.
- "Bây giờ" chỉ lấy từ `vnNow()`, ngày dạng chuỗi chỉ qua `isoDate()`. Mốc giờ UTC từ DB (`created_at`) đổi sang giờ VN bằng `+7h`, không gọi `toLocal()`.
- Vùng chạm ≥ 48. Skeleton là khối tĩnh. Các màn mới không dùng `CircularProgressIndicator`. Typing indicator được phép chạy animation, nhưng test phải tắt được nó (§9) để `pumpAndSettle` không treo.
- Widget test không dùng `buildAppTheme()` và không chạm `supabase` toàn cục.

## 4. Phương án đã cân nhắc

**4.1 Nguồn dữ liệu món cho danh sách Yêu thích và thẻ khôi phục lịch sử**

Bảng `chat_messages` chỉ lưu `suggested_recipe_ids`, còn `user_favorite_recipes` chỉ có `recipe_id`, nên cả hai chỗ đều phải tra dữ liệu món theo id.

| Phương án | Ưu | Nhược |
|---|---|---|
| **A. Catalog trước, thiếu thì `fetchDetail`.** `await catalog.ensureLoaded()`, tra id trong `catalog.recipes`; id còn thiếu thì gọi `recipeRepo.fetchDetail(id)` song song, mỗi id một lần | Không thêm truy vấn mới. Catalog thường đã tải sẵn từ Dashboard hoặc Tìm món. Số trên thẻ trùng với Tìm món | Phụ thuộc giới hạn 100 món của catalog; khi catalog lỗi thì phải gọi N lần `fetchDetail` |
| B. Join `user_favorite_recipes.select('recipe_id, recipes(*)')` và `recipes.inFilter('id', ids)` (như phân tích ban đầu) | 1 truy vấn cho mỗi nơi | Thêm 2 kiểu parse dòng `recipes`, thiếu `allergenIds`; dữ liệu có thể lệch với catalog |
| C. Chỉ dùng `fetchDetail` | Đơn giản | Luôn N request, kể cả khi catalog đã có |

**Chọn A** (quyết định 8, chốt 30/11). Helper dùng chung: `RecipeLookup` (§5.7). Kết quả `null` từ `fetchDetail` nghĩa là món không còn: khôi phục lịch sử thì hiện thẻ xám "Món này không còn trên Elytra", danh sách Yêu thích thì bỏ món đó. Không dùng join `recipes(*)`, không viết truy vấn `inFilter` mới.

**4.2 Giữ trạng thái chat ở đâu**

| Phương án | Ưu | Nhược |
|---|---|---|
| **A. `ChatController` tạo theo màn**, đóng màn thì bỏ; mở lại thì khôi phục từ DB | Đúng quyết định 4 ("khôi phục phiên gần nhất từ DB"). Không có state treo khi đăng xuất | Đóng rồi mở lại thì phải tải lại lịch sử (60 tin, 2 truy vấn) |
| B. Store toàn cục như `DiaryStore` | Mở lại tức thì | Thêm một nguồn sự thật cạnh DB, phải xoá khi đổi user; không ai cần chat chạy nền |

**Chọn A**. Khoá 429 sẽ mất khi đóng màn. Đây là lựa chọn của tôi: mở lại mà gửi tiếp thì server lại trả 429 và màn khoá lại, nên không có rủi ro.

## 5. Kiến trúc

```
app/lib/features/chat/
  chat_models.dart              ChatRequest, ChatReply (sealed), SuggestedRecipe, ChatRecipeInfo, MealBudget, ChatTurn (sealed)
  chat_repository.dart          ChatRepository + SupabaseChatRepository, ChatException (sealed), mapChatError
  markdown_lite.dart            logic thuần: chuỗi → List<MdBlock> → TextSpan
  chat_history_repository.dart  ChatHistoryRepository + bản Supabase: phiên gần nhất, 60 tin, xoá lịch sử
  chat_history_rebuild.dart     logic thuần: rows + kết quả RecipeLookup → RestoredChat
  chat_controller.dart          ChangeNotifier của màn Chat
  chat_screen.dart
  widgets/ message_bubble.dart, suggestion_card.dart, other_recipes.dart, action_chips.dart, quick_chips.dart,
           nutrition_card.dart, typing_indicator.dart, budget_strip.dart, chat_input.dart, chat_banners.dart, meal_sheet.dart
app/lib/features/favorites/
  favorites_repository.dart     FavoritesRepository + bản Supabase, FavoriteException, mapFavoriteError
  favorites_store.dart          FavoritesStore (ChangeNotifier ở gốc app)
  favorites_scope.dart          FavoritesScope (InheritedNotifier)
  widgets/favorite_button.dart
app/lib/features/recipes/recipe_lookup.dart   RecipeLookup (catalog trước, thiếu thì fetchDetail)
app/lib/features/meal_logs/diary_store.dart   (sửa) applyLogged
app/lib/core/theme.dart, router.dart, app/lib/main.dart   (sửa)
```

### 5.1 Models (`chat_models.dart`)

- `ChatRequest`: `sessionId?`, `meal`, `intent?` (`recommend` | `how_to_cook` | `nutrition`), `recipeId?`, `message?`, `rejectedIds`, `acceptedRecipeId?`, `servings?`, `clientRequestId?`. `toBody()` **bỏ hẳn** các khoá null và bỏ `rejected_recipe_ids` khi rỗng.
- `ChatReply` (sealed), dựng từ `fromJson`:
  - `RecommendReply`: `recipes: List<SuggestedRecipe>`, `budget: MealBudget?`, `status`, `decisionMode`.
  - `AnsweredReply`: `intent` (`howToCook` | `nutrition`) và `recipe: ChatRecipeInfo`.
  - `OutOfScopeReply`.
  - `LoggedReply`: `item: MealLogItem`, `dayBudget: Budget` (kiểu của Sprint 5), `replayed`.
  - `GoalReachedReply`: nhận ra khi `status == goal_reached`, dù `intent` là `recommend`.
  - Mọi reply có `sessionId?`, `message` (Markdown) và `fallback`.
  - `EmptyRecommendReply` không phải lớp riêng. Đó là `RecommendReply` có `recipes` rỗng mà `status != goal_reached`, tương ứng khung 05 "Hết món hợp lệ".
- `SuggestedRecipe`: id, title, imageUrl, servings, prep/cook phút, kcal/P/C/F theo phần, `matchReason?`, `isFavorite`, `decisionProbability?`. Có `SuggestedRecipe.fromRecipe(Recipe)` để dựng thẻ từ catalog khi khôi phục; khi đó `matchReason` là null.
- `ChatRecipeInfo`: id, title, servings, phút, `instructions`, `ingredients: List<String>`, kcal/P/C/F, xơ, natri, `allergens: List<String>`. Có `fromRecipe(Recipe, allergenNames)` cho thẻ dinh dưỡng khôi phục từ catalog.
- `MealBudget`: `meal`, `status` (`ok` | `low` | `capped` | `goalReached`), `targetKcal?`, `baseKcal`, `remainingKcal`, `dailyKcal`.
- Parse chịu được: NUMERIC dạng chuỗi, `decision_probability` null, thiếu `session_id`, `suggested_recipes` thiếu hoặc rỗng, phần tử hỏng trong mảng (bỏ qua phần tử đó), `intent` hoặc `status` lạ. Thân không phải object thì ném `ChatFailed('BAD_RESPONSE')`.
- `ChatTurn` (sealed), là thứ màn hình vẽ:
  - `UserTurn(text, {failed})`.
  - `AssistantTurn(kind, message, fallback, cards, info, {actionable, restored})`.
  - `DateDivider(date)`.
  - `GreetingTurn` (bubble chào tĩnh, không lấy từ API).
- Mỗi ô thẻ trong `AssistantTurn.cards` là một `CardSlot`:
  - `CardRecipe(SuggestedRecipe)`.
  - `CardGone(id)`: thẻ xám "Món này không còn trên Elytra".
  - `CardFailed(id)`: thẻ xám "Không tải được món này".

### 5.2 `ChatRepository`

- `Future<ChatReply> send(ChatRequest r)`: gọi `functions.invoke('recommend-ai')`, timeout phía app 20 s. `FunctionInvoker` được tiêm vào như `SupabaseMealLogRepository`.
- `Future<MealBudget> mealBudget(MealType m)`: `rpc('meal_calorie_budget', {p_meal_type})`. Hàm RPC cũng được tiêm vào để test.
- `ChatException` (sealed):

| Điều kiện | Lỗi |
|---|---|
| `FunctionsFetchException`, `SocketException`, `TimeoutException`, `ClientException` (nhận qua tên) | `ChatOffline` |
| 429 `RATE_LIMITED` | `ChatRateLimited(Duration retryAfter)` |
| 404 `PROFILE_NOT_FOUND` | `ChatProfileMissing` |
| 404 `RECIPE_NOT_FOUND` | `ChatRecipeNotFound` |
| 401 hoặc `UNAUTHORIZED` | `ChatUnauthorized` |
| 400 `VALIDATION_ERROR` | `ChatInvalid(field?)` |
| 422 `IDEMPOTENCY_CONFLICT` | `ChatFailed('IDEMPOTENCY_CONFLICT')` |
| Còn lại | `ChatFailed(code?, message?)` |

  - `retryAfter` đọc `retry_after_seconds` ở `error` hoặc ở gốc body. `FunctionException` không mang header, nên không đọc được `Retry-After`. Thiếu hoặc sai kiểu thì dùng 60 s (lựa chọn của tôi).
  - Body lỗi lạ (chuỗi không phải JSON, `error` không phải Map, `code` không phải chuỗi) không được crash.

### 5.3 `ChatController`

`ChatController({required ChatRepository repo, required ChatHistorySource history, required MealType meal, required LoggedSink onLogged, onFavorites, onUnauthorized, DateTime Function() now = vnNow, RequestKeys? keys})`.

Ghi nhật ký và seed tim được tiêm dưới dạng callback (`onLogged` = `DiaryStore.applyLogged`, `onFavorites` = `FavoritesStore.seed`), nên controller test được mà không cần store thật. `ChatHistorySource` là interface khôi phục và xoá lịch sử; bản thật là `ChatHistoryLoader` (repository + `RecipeLookup` + `rebuildChat`).

**State**
- `turns: List<ChatTurn>`.
- `sessionId?`, `rejectedIds: List<String>` (giữ thứ tự, không trùng, tối đa 50, quá thì bỏ id cũ nhất).
- `meal`, `budget: MealBudget?`, `budgetStatus` (`loading` | `ready` | `profileMissing` | `failed`).
- `historyStatus` (`loading` | `ready` | `failed`).
- `busy`, `slow` (đã chờ > 8 s), `lockedUntil: DateTime?`, `profileMissing`.
- `currentRecipe: SuggestedRecipe?`: thẻ của lượt gợi ý mới nhất còn hành động. Thẻ này quyết định hàng chip.

**Mở màn: `init()`**
- Chạy song song `history.load…` và `repo.mealBudget(meal)`. **Không** gọi `send`.
- Trong lúc tải lịch sử, `canSend = false` tối đa 3 s, sau đó mở (tránh tạo phiên mới chỉ vì tải chậm).
- Lịch sử lỗi thì chuyển `historyStatus = failed` (banner 00d), vẫn chat được; gửi lúc này sẽ không kèm `session_id`. Có `retryHistory()`.

**Hành động** (mỗi hành động thêm `UserTurn` với nhãn chip hoặc chữ đã gõ, rồi gọi `send`):

| Hành động | Request |
|---|---|
| `suggest()` ("Gợi ý món") | `{meal, rejectedIds}` |
| `sendText(t)` | `{meal, message: t.trim(), rejectedIds}`. Rỗng hoặc dài hơn 500 ký tự thì không gửi. Có `currentRecipe` mà câu là yêu cầu đổi món (`isSwapRequest`: bỏ dấu, chữ thường, khớp cụm trong `kSwapPhrases` như "doi mon", "mon khac", "khac di") thì xử lý như `swap()` (thêm `currentRecipe.id` vào `rejectedIds`, quá 50 bỏ id cũ nhất) nhưng vẫn gửi `message: t` và bong bóng user hiện đúng câu đã gõ |
| `swap()` ("Đổi món khác") | Thêm `currentRecipe.id` vào `rejectedIds` rồi gửi như `suggest` |
| `howToCook()` / `nutrition()` | `{intent, recipeId: currentRecipe.id}`, luôn gửi `recipe_id` để server không phải đoán |
| `accept()` ("Ăn món này") | `{meal, acceptedRecipeId, servings: 1, clientRequestId}`. Khoá lấy từ `RequestKeys.keyFor(LogRequest.recipe(refId, servings: 1, meal, date: today))`: sinh một lần khi bấm, giữ nguyên khi "Gửi lại" |
| `retry()` | Gửi lại **đúng** request đã lỗi (cùng payload, cùng `client_request_id`). Không thêm `UserTurn` mới; bỏ cờ `failed` trên bubble cũ |

**Quy tắc**
1. Mỗi lúc chỉ một request: khi `busy`, `canSend` là false và mọi hành động bị bỏ qua. Bấm "Ăn món này" hai lần nhanh chỉ ra một request.
2. Response có `session_id` thì lưu lại; thiếu thì giữ giá trị cũ. Nếu chưa có giá trị nào, lượt sau gửi không có `session_id`.
3. `RecommendReply` có món:
   - `currentRecipe = recipes[0]`.
   - Mọi thẻ cũ mất hành động.
   - `budget` lấy từ reply nếu khác null.
   - Gọi `favorites.seed({id: isFavorite})`.
4. `GoalReachedReply`, `OutOfScopeReply`, gợi ý rỗng: `currentRecipe = null`.
5. `LoggedReply`:
   - `final r = diary.applyLogged(item, dayBudget, meal: meal)`.
   - Thẻ hiện tại mất hành động (khung 10).
   - `currentRecipe = null`.
   - Dải ngân sách chuyển sang "đã ghi X kcal · còn Y kcal hôm nay" (số từ `dayBudget`).
   - Trả `r` cho màn để hiện snackbar "Đã thêm vào bữa … · Hoàn tác". Hoàn tác gọi `diary.undoAdd(r)`, rồi `controller.refreshBudget()`: bỏ dải "đã ghi" và tải lại `mealBudget(meal)`. Thẻ **không** lấy lại hành động; muốn ăn món khác thì bấm "Gợi ý món" (lựa chọn của tôi).
   - `keys.succeeded()`.
6. `ChatOffline` hoặc `ChatFailed`: `UserTurn` cuối có `failed = true` (⚠ + "Gửi lại"); lưu `lastFailed`. Với `accept` thì `keys.markNetworkError()`, khoá giữ nguyên. `IDEMPOTENCY_CONFLICT` thì `keys.reset()` và báo lỗi.
7. `ChatRateLimited(d)`: `lockedUntil = now() + d`. Hẹn `Timer` để mở khoá đúng lúc, có getter `lockRemaining` để banner đếm ngược. Bubble user vẫn hiện, không đánh dấu failed.
8. `ChatProfileMissing`: `profileMissing = true` (khung 13), khoá gửi.
9. `ChatRecipeNotFound`: thêm bubble trợ lý tĩnh "Món này không còn trên Elytra. Bạn thử hỏi món khác nhé." và `currentRecipe = null`.
10. `ChatUnauthorized`: gọi `onUnauthorized` được tiêm vào (mặc định `authRepo.signOut`), router tự về màn đăng nhập.
11. `slow`: một `Timer` 8 s bật khi bắt đầu request và tắt khi xong.
12. `changeMeal(m)`:
    - `meal = m`, `rejectedIds` về rỗng, thẻ hiện tại mất hành động, `currentRecipe = null`.
    - Tải lại `mealBudget(m)`. Giữ `sessionId`.
13. `newConversation()`:
    - `turns = [GreetingTurn]`, `sessionId = null`, `rejectedIds` về rỗng, `currentRecipe = null`.
    - Phiên cũ vẫn còn trong DB.
14. `clearHistory()`:
    - Gọi `history.deleteAll()`. Thành công thì về trạng thái như `newConversation`.
    - Lỗi thì giữ nguyên màn và ném lỗi để màn hiện snackbar.
15. Mọi `Timer` huỷ trong `dispose`. Kết quả về sau `dispose` bị bỏ, trừ phản hồi ghi món (`logged`) đã được server xác nhận: vẫn đánh dấu khoá idempotency thành công và cập nhật `DiaryStore` (Dashboard, Nhật ký khớp với server), trừ khi trong lúc chờ đã đổi user (`DiaryStore.generation` khác).

**Hàng chip** (getter `quickChips`):
- Có `currentRecipe` (và không khoá): "Đổi món khác", "Nấu thế nào?", "Dinh dưỡng".
- Ngay sau `AnsweredReply` mà `currentRecipe` còn (khung 06/07): "Ăn món này", câu chưa hỏi ("Dinh dưỡng" sau Cách nấu, "Nấu thế nào?" sau Dinh dưỡng), "Đổi món khác". Chip "Ăn món này" (`QuickChip.accept`) gọi đúng `accept()`: cùng `RequestKeys`, bấm 2 lần chỉ ra 1 request. Lượt trả lời khác (gợi ý, ngoài phạm vi, ghi món), đổi bữa hay trò chuyện mới thì về các dòng còn lại.
- Sau `out_of_scope`: 3 câu đúng chủ đề ("Gợi ý món", "Món nước, ít dầu mỡ", "Món nhiều đạm").
- Còn lại: "Gợi ý món", "Món nước, ít dầu mỡ", "Món nhiều đạm".
- Chip câu mẫu gửi qua `sendText`.

### 5.4 Khôi phục phiên (`chat_history_repository.dart` + `chat_history_rebuild.dart`)

**Repository**
- `Future<ChatSessionRow?> latestSession()`: `chat_sessions.select('id, updated_at').order('updated_at', ascending: false).limit(1).maybeSingle()`.
- `Future<List<Map<String, dynamic>>> recentMessages(String sessionId, {int limit = 60})`: sắp `created_at` giảm dần, `limit`, rồi đảo lại.
- `Future<void> deleteAll()`: `chat_sessions.delete().eq('user_id', uid)`, tin nhắn tự xoá theo.

**Logic thuần**
- `Set<String> recipeIdsIn(List rows)`: gộp **4 id đầu** của `suggested_recipe_ids` ở mỗi tin assistant `recommend` (thẻ chính + 3 "Món khác", giống lúc chat trực tiếp; server lưu tới 10 id) và `metadata.recipe_id` của tin `nutrition`/`how_to_cook`, không lặp.
- `RestoredChat rebuildChat(rows, Map<String, LookupResult> recipes, {required String sessionId, required String today, required MealType meal, required List<Allergen> allergens})` trả `{turns, sessionId, rejectedIds, currentRecipe}`. Thẻ khôi phục cũng chỉ dựng 4 id đầu.
- Controller gọi `lookup.resolve(recipeIdsIn(rows))` **một lần**, rồi gọi `rebuild`.

**Dựng từng tin**

| Tin | Dựng thành |
|---|---|
| user | `UserTurn(content)`. Server luôn ghi chữ (câu mặc định hoặc "Ăn món này"). Dù vậy, `content` rỗng thì vẫn lấy nhãn theo `metadata.intent` để phòng: recommend → "Gợi ý món", how_to_cook → "Nấu thế nào?", nutrition → "Dinh dưỡng", accept → "Ăn món này" |
| assistant `recommend`, có `suggested_recipe_ids` | Bubble, thẻ chính và "Món khác phù hợp" theo thứ tự id. Ẩn `match_reason` và nhãn "Elytra chọn". Id có kết quả `gone` thì là `UnavailableRecipe` |
| `budget_status: goal_reached` | Bubble nhắc đạt mục tiêu |
| `nutrition` / `how_to_cook` có `recipe_id` | Bubble. `nutrition` có thêm thẻ dinh dưỡng `ChatRecipeInfo.fromRecipe(recipe, tên dị ứng từ catalog.allergens)` |
| `metadata.logged_item_id` | Bubble xác nhận, không có Hoàn tác |
| `out_of_scope` | Bubble |
| `metadata.fallback == true` | Thêm ghi chú "AI đang bận, đây là thông tin từ dữ liệu Elytra." |
| `role` lạ, `metadata` null, thiếu khoá, `content` không phải chuỗi | Bỏ qua tin, không crash |

**Quy tắc khôi phục**
- Chèn `DateDivider` mỗi khi ngày VN (`created_at` + 7 h) đổi. Nhãn "Thứ Sáu, 27/11"; hôm nay thì không có vạch, trừ khi phía trên có ngày khác.
- `actionable` chỉ đúng với thẻ của lượt gợi ý **mới nhất** khi thoả cả ba điều kiện:
  - lượt đó là **hôm nay**;
  - `metadata.meal_type` của nó trùng bữa đang chọn (thiếu `meal_type` thì coi như trùng);
  - sau nó không có tin `logged_item_id`.

  Thẻ thoả cả ba thành `currentRecipe`. Bữa khác thì thẻ chỉ để xem, giống quy tắc đổi bữa ở §5.3.
- `rejectedIds` lấy từ **tin user gần nhất có `metadata.intent == recommend`**, kể cả khi cột `rejected_recipe_ids` là mảng rỗng. Server ghi cột này ở mọi lượt gợi ý, nên mảng rỗng nghĩa là danh sách đã được làm lại. Chỉ lấy khi tin đó là hôm nay **và** lượt gợi ý đi kèm có `meal_type` trùng bữa đang chọn; nếu không thì để rỗng.
- `sessionId` luôn lấy lại, kể cả phiên cũ.
- Bữa mặc định theo tham số route hoặc giờ hiện tại, không lấy `chat_sessions.meal_type`.
- Không có phiên thì `turns = [GreetingTurn]` (khung 00a).
- Lịch sử chỉ đọc, không gọi `favorites.seed` (tim trên thẻ khôi phục đọc thẳng từ `FavoritesStore`).

### 5.5 `DiaryStore.applyLogged`

`AddResult applyLogged(MealLogItem item, Budget budget, {required MealType meal, bool replayed = false})`:
- Ngày lấy `item.date ?? today`, bữa lấy `item.mealType ?? meal`.
- Chạy cùng nhánh `_upsert` và `_afterMutation` như `add`: cập nhật ngay, làm mới ngày đó và mọi khoảng history có chứa ngày đó ở chạy nền.
- Trả `AddResult(item, budget, replayed)`, để Hoàn tác dùng lại `undoAdd` có sẵn, không viết đường xoá riêng.
- Gọi sau `clear()` (đổi user) mà request đã bắt đầu trước đó thì controller không gọi nữa, vì nó đã bị huỷ. Bản thân `applyLogged` là đồng bộ, không cần kiểm `_generation`.

### 5.6 `markdown_lite.dart`

- Nhận các cú pháp: `**đậm**`; dòng bắt đầu bằng `- `, `* ` hoặc `• ` (vẽ thành "• "); `1. ` (giữ số); dòng bắt đầu bằng `# `, `## ` hoặc `### ` (bỏ dấu `#`, cả dòng in đậm, là một đoạn văn); `*chữ*` (cặp một dấu sao, không có khoảng trắng ngay trong hai dấu sao, không thuộc `**`) hiện thành chữ thường, bỏ dấu sao. Dòng trống tách đoạn.
- Lý do: prompt Gemini trong `chat.ts` chỉ ghi "Markdown" nên Gemini hay trả bullet `* ` và `*nghiêng*`.
- Mọi thứ khác (`_`, `####`, link, bảng, `5 * 3 = 15`) hiện nguyên văn.
- `**` lẻ (không có cặp) hiện nguyên văn; `**` lồng nhau xử lý theo cặp từ trái sang phải. Khối không còn chữ nào (vd. dòng `****`) bị bỏ. Chuỗi rỗng thì không có khối nào.
- API: `List<MdBlock> parseMarkdownLite(String s)`, mỗi `MdBlock` có `kind` (`paragraph` | `bullet` | `numbered`), `marker?` và `List<MdRun>` (`text`, `bold`). `TextSpan toSpan(MdBlock, TextStyle base)`. Logic thuần, test được không cần widget.

### 5.7 `RecipeLookup` (`features/recipes/recipe_lookup.dart`)

`RecipeLookup({required RecipeCatalog catalog, required RecipeRepository repo})`.

- `Future<Map<String, LookupResult>> resolve(Iterable<String> ids)`:
  1. Bỏ id trùng.
  2. `await catalog.ensureLoaded()`; hàm này không ném lỗi, catalog lỗi thì danh sách rỗng.
  3. Id có trong `catalog.recipes` → `LookupFound(recipe)`.
  4. Id còn thiếu → `repo.fetchDetail(id)` chạy song song (`Future.wait`), **mỗi id một lần**. Kết quả `RecipeDetail` → `LookupFound(detail.recipe)`; `null` → `LookupGone`; ném lỗi → `LookupFailed`. Lỗi của một id không làm hỏng các id khác.
- `LookupResult` là sealed: `LookupFound(Recipe)`, `LookupGone`, `LookupFailed`.
- `LookupFailed` ở lịch sử: thẻ xám chữ "Không tải được món này" (khác "không còn"). Lựa chọn của tôi.
- `LookupFailed` ở Yêu thích: nếu **mọi** món đều failed thì hiện khung `fav-04` (Mất mạng, có Thử lại); nếu chỉ một vài món thì bỏ các món đó và hiện snackbar "Một số món chưa tải được". Lựa chọn của tôi.

### 5.8 Yêu thích

**`FavoritesRepository`**
- `Future<List<FavoriteRow>> fetch()`: `select('recipe_id, created_at').order('created_at', ascending: false)`. Chỉ đọc `recipe_id` và `created_at`; `created_at` để xếp "mới thích ở trên" như `fav-01`.
- `Future<void> add(String id)`: insert `{recipe_id}`. Trùng (`PostgrestException` code `23505` hoặc status 409) coi như thành công.
- `Future<void> remove(String id)`: delete `.eq('recipe_id', id)`.
- `mapFavoriteError`: lỗi mạng → `FavoriteOffline`; còn lại → `FavoriteFailed`. Hàm thuần, có test.

**`FavoritesStore`** (ChangeNotifier ở gốc app, như `DiaryStore`)
- `FavoritesStore({required FavoritesRepository repo, Stream<String?>? userIdChanges})`.
- State: `status` (`idle` | `loading` | `ready` | `offline` | `failed`), `ids` (thứ tự mới thích trước), `count`, `bool isFavorite(id)`, `bool isBusy(id)`.
- `ensureLoaded()`: chỉ tải khi `idle`, `offline` hoặc `failed`; gọi trùng thì dùng chung Future. `refresh()`.
- `Future<void> toggle(String id)`:
  - Đổi ngay (lạc quan, thêm vào đầu danh sách), `notifyListeners`, rồi gọi repo.
  - Lỗi thì trả lại trạng thái cũ và ném `FavoriteException` để nơi gọi hiện snackbar "Chưa lưu được, thử lại".
  - Đang có request cho id đó (`isBusy`) thì lần bấm sau bị bỏ qua.
- `void seed(Map<String, bool> flags)`:
  - Cập nhật theo `is_favorite` của server, **bỏ qua** id đang busy.
  - Chưa `ready` thì vẫn ghi nhận, và lần tải đầu sẽ ghi đè bằng dữ liệu đầy đủ.
- `clear()`: bỏ hết, tăng `_generation` để bỏ kết quả về muộn. Tự gọi khi `userIdChanges` ra `null` hoặc ra user khác.
- `main.dart`: tạo cạnh `DiaryStore`, bọc `FavoritesScope` cùng chỗ với `DiaryScope`. `ensureLoaded()` được gọi khi Dashboard, Tìm món hoặc Chat mở (không chặn màn).

**`FavoriteButton({required String recipeId, FavoriteStyle style = light})`**
- `style` là `light` (trên nền trắng) hoặc `onImage` (icon trắng, nền tròn đen 40 %).
- Vùng chạm 48. Đã thích: `Icons.favorite` màu `AppColors.favorite`. Chưa thích: `Icons.favorite_border`.
- `Semantics(button: true, label: 'Thêm vào yêu thích' | 'Bỏ yêu thích')`.
- Tự đọc `FavoritesScope`; lỗi `toggle` thì hiện snackbar.

## 6. Điều hướng

- `GoRoute(path: '/chat', parentNavigatorKey: rootKey)` → `ChatScreen(meal: …)`. `parseChatMeal(q, now)`: tên `MealType` hợp lệ thì dùng; sai hoặc thiếu thì dùng `mealTypeAt(now)`.
- FAB "Trợ lý AI" ở Dashboard và Tìm món: `context.push('/chat')` thay cho snackbar "Sắp có". `ResultScreen` vẫn giữ "Sắp có" (màn đó dành cho người chưa đăng nhập).
- Từ chat:
  - Chạm thẻ món hoặc dòng "Món khác" → `context.push('/recipes/<id>', extra: Recipe?)`.
  - "Xem công thức đầy đủ" (khung 07): cùng đích.
  - "Xem nhật ký hôm nay" (khung 04): `diary.requestDiaryView(byDay, today)`, rồi `context.go('/diary')`.
  - "Khai báo thể trạng" (khung 13): `context.go('/onboarding')`.

## 7. Màn hình

### 7.1 Chat (`chat-*.png`)

**Bố cục**
- **App bar**: ←, "Trợ lý Elytra", dòng phụ "Gợi ý cho bữa trưa ▾". Bấm dòng phụ mở sheet 4 bữa (khung 15). Menu ⋮ có "Cuộc trò chuyện mới" và "Xoá lịch sử chat" (khung 00e); chọn xoá thì hiện hộp xác nhận (khung 00f).
- **`BudgetStrip`**, nền `primarySurface`:
  - Bình thường: "Bữa trưa · khoảng 700 kcal · còn 1.218 kcal hôm nay".
  - Nhắc (`low`/`capped`): cả dải nền `carbsContainer`, icon ⚠, chữ `onCarbsContainer`. Chữ phụ: `low` "nên chọn món nhẹ", `capped` "không dồn hết phần calo bữa trước ăn thiếu".
  - Đạt mục tiêu: dùng biến thể riêng.
  - Sau "Ăn món này": "Bữa … · đã ghi X kcal · còn Y kcal hôm nay".
  - Đang tải: khối tĩnh. Lỗi: ẩn dải.
- **Bubble**: người dùng nền `primaryDark`, chữ trắng, bo 18/18/4/18, rộng tối đa 250. Trợ lý nền `surface`, viền `outline`, bo 18/18/18/4, rộng tối đa 300, avatar 28 (`primaryContainer`, icon `auto_awesome`). Chữ trợ lý render bằng `markdown_lite`.
- **`SuggestionCard`** (khung 02):
  - Ảnh 16:9 (`RecipeImage`), nhãn "Elytra chọn" (chỉ ở lượt trực tiếp), `FavoriteButton(onImage)`.
  - Tên tối đa 2 dòng, "511 kcal / phần", thời gian nấu, 3 chip P/C/F màu macro, `match_reason` (`textMuted`).
  - Chạm thẻ → Chi tiết món.
- **Hành động 2 × 2** (chỉ ở thẻ có `actionable`):
  - "Ăn món này": `FilledButton.icon`, `primaryDark`, cao 40, vùng chạm 48.
  - "Đổi món khác", "Nấu thế nào?", "Dinh dưỡng": `OutlinedButton.icon`.
  - Khi `busy`, sau khi ghi, hoặc khi đã có lượt mới hơn: hiện mờ (khung 10) hoặc ẩn. Thẻ cũ hơn thì ẩn hẳn.
- **"Món khác phù hợp"**: `suggested_recipes[1..3]`. Mỗi dòng có ảnh 48, tên, "332 kcal · P 31 g · C 41 g · F 5 g", `FavoriteButton(light)`. Chạm dòng → Chi tiết món.
- **`NutritionCard`** (khung 06): kcal lớn, 3 dòng P/C/F dạng "51,2 g · 40 % năng lượng" kèm thanh dài theo % năng lượng (P×4, C×4, F×9, dùng `energySplitOf`; không dùng `MacroBar` vì `MacroBar` hiện "x / đích g · Còn …"), xơ, natri, chip dị ứng nền `errorContainer`. Số lấy từ `ChatRecipeInfo`.
- **Cách nấu** (khung 07): bubble Markdown và nút "Xem công thức đầy đủ".
- **Fallback** (khung 08): dưới bubble có ⓘ "AI đang bận, đây là thông tin từ dữ liệu Elytra." (`textMuted`, 12). Áp dụng cho cả 3 intent; thẻ món và thẻ dinh dưỡng vẫn đủ số.
- **`QuickChip`**: hàng cuộn ngang trên ô nhập. Chip thứ 3 bị cắt ở mép phải là cố ý.
- **`ChatInput`**: dính đáy, đi theo bàn phím.
  - 3 biến thể: Thường, Có chữ (nút gửi bật), Khoá (429 hoặc chưa có hồ sơ: chip mờ 40 %, ô nhập khoá).
  - `maxLength` 500. Từ 450 ký tự thì hiện bộ đếm "480/500".
  - Khi `busy` thì nút gửi tắt.

**Trạng thái**

| Khung | Khi nào | Hiện gì |
|---|---|---|
| 00a | Không có phiên | `GreetingTurn` + chip mặc định |
| 00b | Đang tải lịch sử | 3 bubble skeleton tĩnh |
| 00c | Đã khôi phục | Vạch ngày, thẻ cũ chỉ để xem |
| 00d | Lịch sử lỗi | Banner "Không tải được cuộc trò chuyện trước · Thử lại", vẫn chat được |
| 01 | `busy` | `TypingIndicator` 3 chấm, chip khoá |
| 14 | `busy` > 8 s | Chữ "Elytra vẫn đang tìm món phù hợp…" |
| 02 / 03 | Gợi ý `ok`, `low`, `capped` | Thẻ, hành động, "Món khác"; 03 có dải nhắc |
| 04 | `goal_reached` | Bubble + nút "Xem nhật ký hôm nay", không có thẻ |
| 05 | Gợi ý rỗng | Bubble "Thử đổi bữa hoặc bỏ bớt món đã từ chối", nút "Đổi sang bữa phụ" và "Trò chuyện mới" xếp dọc |
| 06 / 07 | Dinh dưỡng / Cách nấu | Như trên |
| 08 | `fallback` | Ghi chú ⓘ |
| 09 | `out_of_scope` | Bubble + chip đúng chủ đề |
| 10 | Sau "Ăn món này" | Bubble xác nhận, snackbar "Đã thêm vào bữa … · Hoàn tác" (4 s) |
| 11 | 429 | Banner "Bạn đã hỏi 30 lần trong 1 giờ qua." + "Thử lại sau HH:mm (còn N phút). Bạn vẫn xem được các món ở trên."; HH:mm = `vnNow()` lúc nhận 429 + `retry_after_seconds` (`lockedUntil`); "còn N phút" đếm ngược mỗi giây, làm tròn lên, dưới 1 phút thì "còn N giây". Ô nhập Khoá với chữ "Thử lại sau HH:mm" |
| 12 | Mất mạng / lỗi | Bubble user có ⚠ + "Gửi lại" |
| 13 | `PROFILE_NOT_FOUND` | Khối "Khai báo thể trạng" thay cho chip; ô nhập Khoá |
| 15 | Chọn bữa | Sheet 4 bữa, bữa đang chọn có dấu ✓. Dòng phụ: bữa đã ghi "Đã ghi X kcal" (từ `DiaryStore`); bữa chưa ghi gọi `mealBudget` song song khi mở sheet (không tốn lượt AI; bữa đang chọn dùng lại số đã có) rồi hiện "Khoảng X kcal", đang tải thì khối tĩnh, lỗi thì bỏ dòng phụ của riêng bữa đó |

**Khác**
- Danh sách tự cuộn xuống đáy khi có lượt mới.
- Giờ dưới bubble: sprint này không làm, Figma không có.

### 7.2 Yêu thích (`fav-*.png`, `detail-nut-yeu-thich.png`)

- **Tab Món ăn**: segmented "Tất cả | Yêu thích (n)" dưới ô tìm. Ô "Yêu thích" đang chọn có nền `favoriteContainer` và tim `favorite`; `n` lấy từ `FavoritesStore.count`.
- **Ở chế độ Yêu thích**:
  - Placeholder ô tìm là "Tìm trong món yêu thích". Tìm theo tên trên danh sách đã tra, dùng lại hàm so khớp không dấu của `recipe_text.dart`.
  - Ẩn hàng bộ lọc và sắp xếp (lựa chọn của tôi, theo `fav-01`).
  - Dòng đầu: "3 món · mới thích gần đây ở trên".
  - Danh sách dùng `RecipeCard` có tim, sắp theo `created_at` giảm dần. Bỏ tim thì thẻ biến mất ngay.
- **Trạng thái**:
  - Có món (`fav-01`).
  - Trống (`fav-02`): "Chạm ♡ trên món để lưu lại", icon trên nền `favoriteContainer`.
  - Đang tải (`fav-03`): skeleton `RecipeCard` có sẵn.
  - Mất mạng (`fav-04`): có Thử lại.
- **Tim ở nơi khác**:
  - `RecipeCard`: tim `onImage` ở góc phải trên ảnh, cho cả hai chế độ.
  - Chi tiết món: tim trong app bar (`detail-nut-yeu-thich.png`).
- Danh sách Yêu thích được dựng bằng `RecipeLookup.resolve(store.ids)`. Khi `store.ids` đổi thì danh sách dựng lại; id đã có kết quả thì không tra lại.

## 8. Token màu

`AppColors.favorite = Color(0xFFEC4899)`, `AppColors.favoriteContainer = Color(0xFFFCE7F3)`, kèm comment "tim đã thích, số đếm Yêu thích" và "nền segmented/ô trống Yêu thích". Palette lên 33 token.

## 9. Kiểm thử

### 9.1 `ChatController` (repo giả, `now` giả)

| # | Kịch bản | Kỳ vọng |
|---|---|---|
| C1 | Mở chat, chưa có phiên | **Không** gọi `send`; gọi `mealBudget` đúng 1 lần; chip Đổi/Nấu/Dinh dưỡng ẩn |
| C1b | "Gợi ý món" lần đầu | Body không có khoá `session_id`; lưu `session_id` trả về; lượt sau gửi kèm |
| C2 | Response thiếu `session_id` | Lượt sau gửi không có `session_id`, không crash |
| C3 | Đổi món 3 lần | `rejected_recipe_ids` tích luỹ đúng thứ tự, không trùng; quá 50 thì bỏ id cũ nhất |
| C4 | Đổi bữa / Cuộc trò chuyện mới | `rejectedIds` về rỗng; trò chuyện mới thì `sessionId` null |
| C5 | Ăn món này → mất mạng → Gửi lại | Hai request cùng `client_request_id`; `DiaryStore` nhận đúng 1 món; không thêm `UserTurn` thứ hai |
| C6 | Bấm "Ăn món này" 2 lần nhanh | Chỉ 1 request |
| C6b | Ăn món này thành công | `applyLogged` được gọi; trả `AddResult`; `undoAdd(r)` xoá đúng món; thẻ mất hành động |
| C7 | Nấu thế nào? / Dinh dưỡng | Gửi `intent` và `recipe_id` của `currentRecipe` |
| C8 | `goal_reached` | Không có thẻ; chip Đổi món ẩn |
| C9 | `out_of_scope` | Bubble + chip đúng chủ đề, không có thẻ |
| C10 | `fallback: true` ở cả 3 intent | Cờ hiển thị ghi chú bật; thẻ món/dinh dưỡng vẫn đủ số từ JSON |
| C11 | `decision_mode: "sql"` | Hiện như bình thường |
| C12 | 429 `retry_after_seconds: 720` | `lockedUntil = now + 720 s`; gửi bị chặn; hết giờ (Timer) tự mở |
| C13 | `PROFILE_NOT_FOUND` (từ `send` hoặc `mealBudget`) | `profileMissing`, khoá gửi |
| C14 | `RECIPE_NOT_FOUND` | Bubble "Món này không còn trên Elytra…", `currentRecipe` null |
| C15 | 401 | Gọi `onUnauthorized` |
| C16 | Timeout 20 s | Bubble ⚠ + Gửi lại; gửi lại không nhân đôi tin user |
| C17 | Chuỗi > 500 ký tự hoặc chỉ có khoảng trắng | Không gửi |
| C18 | Chờ > 8 s | `slow` bật; xong thì tắt |
| C19 | Gợi ý có `is_favorite: true` | `FavoritesStore.isFavorite` đúng |

### 9.2 Khôi phục phiên (fixture rows `chat_messages`, `RecipeLookup` với catalog và repo giả)

| # | Kịch bản | Kỳ vọng |
|---|---|---|
| H1 | Không có phiên | `[GreetingTurn]`, `sessionId` null |
| H2 | Phiên hôm nay có 2 lượt gợi ý | Chỉ thẻ của lượt mới nhất có hành động; `rejectedIds` lấy từ tin user gần nhất |
| H3 | Phiên từ hôm qua | Có vạch ngày; `rejectedIds` rỗng; vẫn giữ `sessionId`; không thẻ nào có hành động |
| H4 | Id đã bị gỡ (`fetchDetail` trả null) | Thẻ "Món này không còn trên Elytra", không crash |
| H5 | Đủ loại tin: accept, out_of_scope, goal_reached, nutrition, fallback | Mỗi loại dựng đúng `ChatTurn`; fallback có cờ ghi chú; nutrition có thẻ với tên dị ứng |
| H6 | `metadata` null, thiếu khoá, `role: system`, `content` không phải chuỗi | Bỏ qua tin lạ, không crash |
| H7 | Món trùng giữa nhiều lượt | Mỗi id chỉ tra 1 lần; `fetchDetail` chỉ gọi cho id thiếu trong catalog, không gọi lặp |
| H8 | Tải lịch sử lỗi | Banner 00d; vẫn gửi được; request không kèm `session_id` |
| H9 | "Xoá lịch sử chat" | Gọi `deleteAll`, về 00a; lỗi thì giữ nguyên màn và ném lỗi |
| H10 | Catalog lỗi | Mọi id đi qua `fetchDetail`, mỗi id 1 lần |
| H11 | `fetchDetail` trả null cho 1 id và ném lỗi cho 1 id khác | Thẻ "không còn" và thẻ "Không tải được món này"; các thẻ khác bình thường |
| H12 | Lượt gợi ý hôm nay rồi có tin `logged_item_id` | Thẻ không có hành động, `currentRecipe` null |
| H13 | Thẻ bữa trưa hôm nay, mở chat lúc 19h (bữa tối) | Thẻ không có hành động; `rejectedIds` rỗng |
| H14 | Tin user recommend gần nhất có `rejected_recipe_ids: []`, tin trước đó có `['a']` | `rejectedIds` rỗng |
| H15 | Lượt gợi ý lưu 10 id | Chỉ tra và dựng 4 id đầu |

### 9.3 Các phần khác

- **Models**: 5 loại response, số dạng chuỗi, `decision_probability` null, thiếu `session_id`, `suggested_recipes` rỗng hoặc có phần tử hỏng, `goal_reached`, `logged` thiếu `date`/`meal_type`.
- **Repository**: 429 đọc `retry_after_seconds` (trong `error` và ở gốc), thiếu thì 60 s; body lỗi lạ; timeout → `ChatOffline`; `toBody` không có khoá null.
- **`markdown_lite`**: `**` lẻ, nhiều cặp trên một dòng, gạch đầu dòng `- `/`• `, `1. `, chuỗi rỗng, ký tự lạ hiện nguyên văn.
- **`RecipeLookup`**: id có trong catalog thì không gọi `fetchDetail`; id trùng; catalog lỗi; null → gone; ném lỗi → failed.
- **`FavoritesStore`**: lỗi 409/23505 coi như thành công; lỗi khác thì rollback và ném; bấm nhanh 2 lần chỉ ra 1 request; `seed` bỏ qua id đang busy; đổi user thì `clear` và bỏ kết quả về muộn; `ensureLoaded` gọi trùng chỉ ra 1 request.
- **`DiaryStore.applyLogged`**: Dashboard (`day(today)`) và `historyView` đổi số ngay; `undoAdd` trả lại số cũ.
- **Widget** (không dùng `buildAppTheme()`, tiêm bản giả, typing indicator có cờ `animate: false`):
  - Bubble fallback có ghi chú.
  - Thẻ món hiện "510 kcal", "51,2 g".
  - Markdown đậm render đúng.
  - Banner 429 đếm ngược.
  - Ô nhập khoá khi `busy`.
  - Mở màn không gọi `send`.
  - Tim đổi trạng thái và có Semantics.
  - Thích ở chat thì tim ở Tìm món đổi theo.
  - Segmented Yêu thích hiện (n) và đủ 4 trạng thái.
  - `/chat` che thanh tab; FAB mở `/chat`.

### 9.4 Thủ công trên production (Task 9)

1. Mở chat từ Dashboard và từ Tìm món: bữa mặc định đúng giờ, không có lượt AI nào tự chạy (kiểm `chat_messages`).
2. Chat vài lượt, thoát app hẳn rồi mở lại: hội thoại, thẻ món và `rejected` khôi phục đúng.
3. "Cuộc trò chuyện mới" rồi mở lại: thấy phiên mới. "Xoá lịch sử chat": xoá hết.
4. Gợi ý, Đổi món 3 lần: món đã đổi không quay lại.
5. Ăn món này: Dashboard và Nhật ký cập nhật; Hoàn tác xoá đúng món.
6. Nấu thế nào?, Dinh dưỡng: số khớp với Chi tiết món.
7. Gõ tự do: "Muốn ăn món nước ít dầu", "cách nấu món này", "thời tiết hôm nay" (ngoài phạm vi).
8. Ghi đủ calo trong ngày → `goal_reached`.
9. Tắt mạng giữa lượt → Gửi lại (với "Ăn món này" thì không ghi trùng).
10. Thích ở chat: kiểm tra tab Yêu thích và Chi tiết món; lần gợi ý sau món đó có `is_favorite`.
11. Ghi thời gian từng lượt, đối chiếu với p95 khoảng 8 s.

**Phần không ép được trên production**
- Fallback: không tắt `GEMINI_API_KEY` trên production. Ghi lại một response thật có `fallback: true` (nhánh "Nấu thế nào?") làm fixture JSON cho widget test. Sau buổi test, đối chiếu `chat_messages.metadata.chat_error`.
- 429: chỉ test bằng repo giả.

## 10. Review Focus (đưa vào plan)

Cách trình bày như Sprint 5. Giữ các mục còn đúng:

1. Dashboard, Nhật ký và Thống kê luôn cùng số sau "Ăn món này" và sau Hoàn tác, vì đều đi qua `DiaryStore.applyLogged` và `undoAdd`.
2. Retry "Ăn món này" sau lỗi mạng gửi đúng `client_request_id` cũ; lần bấm mới dùng khoá mới. `IDEMPOTENCY_CONFLICT` hiện lỗi chứ không crash.
3. Bấm hai lần khi request đầu chưa xong chỉ gửi một request: cả chat (mọi hành động) lẫn tim.
4. Body lỗi lạ, số NUMERIC dạng chuỗi, thiếu `session_id`, phần tử hỏng trong `suggested_recipes`, `metadata` lạ không làm app crash.

Thêm cho Sprint 6:

5. Mở màn Chat không tự gọi `/recommend-ai`; chỉ gọi `meal_calorie_budget` và đọc lịch sử.
6. Số trên thẻ món và thẻ dinh dưỡng lấy từ JSON hoặc catalog/`fetchDetail`, không bao giờ lấy từ chữ AI.
7. Khôi phục phiên đúng: chỉ thẻ gợi ý mới nhất hôm nay có hành động; `rejected` chỉ giữ trong ngày; mỗi id món chỉ tra một lần, `fetchDetail` chỉ cho id thiếu.
8. 429 khoá đúng `retry_after_seconds`, tự mở khi hết giờ, huỷ `Timer` khi đóng màn.
9. Tim đồng bộ giữa chat, `RecipeCard`, Chi tiết món và danh sách Yêu thích; lỗi thì rollback; đổi user thì xoá sạch.
10. Ảnh món chỉ từ `image_url`, null hoặc lỗi thì dùng `RecipeImage`; không có asset ảnh món mới trong repo.

## 11. Để người dựng tự quyết

- Cách cắt widget con, tên biến, bố cục file test.
- Hiệu ứng typing (miễn là tắt được trong test), hiệu ứng cuộn.
- Cách hiện bộ đếm ký tự.

**Lựa chọn của tôi, nhóm xem lại khi duyệt:**
- 429 thiếu `retry_after_seconds` thì khoá 60 s.
- Khoá 429 mất khi đóng màn (§4.2).
- `LookupFailed` ở lịch sử hiện thẻ "Không tải được món này". Ở Yêu thích: tất cả lỗi thì `fav-04`, một vài lỗi thì bỏ món đó kèm snackbar.
- Tin user rỗng khi khôi phục thì lấy nhãn theo `intent`.
- Đổi bữa thì giữ `sessionId`, xoá `rejectedIds`, và thẻ đang có mất hành động.
- Chế độ Yêu thích ẩn bộ lọc và sắp xếp, chỉ tìm theo tên.
- `FavoritesRepository` đọc thêm `created_at` để xếp "mới thích ở trên".
- 401 thì gọi `signOut` để router về màn đăng nhập.
- Khôi phục: thẻ khác bữa đang chọn chỉ để xem; `rejectedIds` lấy từ tin user recommend gần nhất (kể cả mảng rỗng); chỉ tra 4 id đầu mỗi lượt.
- Hoàn tác "Ăn món này" thì tải lại dải ngân sách, nhưng thẻ không lấy lại hành động.
- Tin user khi khôi phục hiện đúng chữ server lưu (vd. "Gợi ý bữa tối"), còn lúc chat trực tiếp thì hiện nhãn chip ("Gợi ý món"). Chấp nhận lệch này.
- Gợi ý hoặc câu hỏi bị timeout 20 s phía app thì server vẫn có thể đã ghi lượt đó vào lịch sử và đã trừ 1 lượt AI. Bấm "Gửi lại" sẽ tạo thêm 1 lượt, nên mở lại có thể thấy lượt trùng. Chấp nhận; riêng "Ăn món này" vẫn an toàn nhờ `client_request_id`.

**Chỗ lệch với `docs/api-contract.md`, có chủ đích:**
- Mục 2.2 ghi "Mở màn Chat → gửi `{meal_type}`"; sprint này không gửi (quyết định 1).
- Mục 5.1 dùng join `recipes(*)`; sprint này chỉ đọc `recipe_id`, `created_at` (quyết định 8).
- Mục 5.2 xoá theo `id` phiên; sprint này xoá mọi phiên theo `user_id`. RLS cho phép cả hai cách.

Nhánh này không sửa contract. Nhóm back-end cập nhật mục 2.2 khi rảnh.
