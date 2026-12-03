# Cộng đồng, Admin, Cá nhân – Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Người dùng đăng, sửa, gửi lại và theo dõi công thức cộng đồng, xem món cộng đồng trong tab Món ăn. Admin duyệt hoặc từ chối món (có AI chấm sẵn) và quản lý nguyên liệu. Tab Cá nhân có đủ hồ sơ: sửa thể trạng, tên, ăn chay, dị ứng, đổi mật khẩu.

**Architecture:** Logic thuần Dart (models, map lỗi, luật nháp, tạm tính, luật ảnh, luật nguyên liệu, dựng nháp) viết theo TDD. Mạng đi qua interface `CommunityRepository`, `AdminRepository`, `ProfileRepository`; bản Supabase không chạm `supabase` trong constructor. `MyRecipesStore` và `AdminGate` sống ở gốc app cạnh `RecipeCatalog`, `DiaryStore`, `FavoritesStore`, nhận `userIdChanges` và tự xoá khi đổi user. `RecipeCatalog.profile` là nguồn hồ sơ duy nhất (mở rộng thêm thể trạng và `dietary_preference`). `AdminGate` là `Listenable` của router, dùng cho guard `/admin…`.

**Tech Stack:** Flutter 3.47 / Dart 3.13, supabase_flutter 2.18, go_router 18.0.2, intl, flutter_test. Thêm **`image_picker`** (Task 10).

**Spec:** `docs/superpowers/specs/2026-12-04-community-admin-profile-design.md` (đọc kèm). Ký hiệu "§" trỏ vào mục của spec. Thiết kế: `docs/design/sprint7/README.md` và `docs/design/sprint7/screens/*.png`. API: `docs/api-contract.md` mục 5–7.

**Cách thực thi:**
- Task 1–5 là dữ liệu và logic: chạy subagent-driven, có reviewer cho từng task. Dừng sau Task 5 để báo tóm tắt và số test.
- Task 6–15 làm native. Task 7, 9, 10, 11, 12, 14 dừng sau **mỗi** task để nhóm chạy app so với ảnh (bảng ảnh ở từng task).
- Sau Task 15: kiểm thử thủ công trên production và kiểm tra cuối nhánh (mục cuối plan).
- **Không gọi Figma MCP** (hết lượt). Cần số đo chính xác thì chạy `node fig-inspect.mjs "<…>\Đồ án 1\Elytra.fig" <nodeId> [độ sâu]` trong `Đồ án 1\Claude outputs\fig-tools` (đã `npm install`). Node ID lấy ở bảng trong README Sprint 7.

## Global Constraints

- Mọi lệnh `flutter` chạy trong `app/`. Mỗi task kết thúc khi `flutter analyze` sạch và `flutter test` qua.
- KHÔNG sửa `supabase/`.
- **Màu**: chỉ dùng `AppColors` (`app/lib/core/theme.dart`), không thêm token. Font Be Vietnam Pro đã đặt trong theme; widget không gọi `GoogleFonts` trực tiếp.
- **Số** kiểu VN dùng `NumberFormat(..., 'vi')`: "38,5 g", "1.968 kcal".
- **Ngôn ngữ**: chuỗi giao diện và comment viết tiếng Việt.
- **Commit**: tiếng Anh, dạng `loại(phạm vi): mô tả`, **không** có dòng `Co-Authored-By`. Phạm vi: `community`, `admin`, `profile`, `recipes`, `meal-logs`, `core`, `ci`.
- **Package**: chỉ thêm `image_picker` (Task 10). Không thêm package nào khác.
- UI không gọi `supabase` trực tiếp, chỉ qua repository, store, catalog hoặc controller.
- **Thời gian**:
  - "Bây giờ" chỉ lấy từ `vnNow()`, tiêm qua tham số `DateTime Function() now`.
  - Không gọi `toLocal()`. Mốc UTC từ DB đổi sang giờ VN bằng `.toUtc().add(const Duration(hours: 7))`.
  - Ngày dạng chuỗi chỉ tạo bằng `isoDate()`.
  - `submitted_at` gửi lại cho `admin_review_recipe` là **chuỗi gốc** đọc từ DB, không đi qua `DateTime`.
- **Widget test**:
  - Không dùng `buildAppTheme()`, không chạm `supabase` toàn cục; mọi thứ cần Supabase đều tiêm bản giả.
  - Skeleton là khối tĩnh. Màn mới không dùng `CircularProgressIndicator`, trừ 3 chỗ thiết kế vẽ vòng quay ("Đang tải thêm…" ở `cong-dong-01`, `form-08`, `admin-04`); test ở các trạng thái đó dùng `pump()`, không dùng `pumpAndSettle`.
  - Nút chỉ có icon phải có `tooltip` hoặc `Semantics(label:)`; test gọi `t.ensureSemantics()` rồi tìm bằng `find.bySemanticsLabel`.
- Vùng chạm ≥ 48 × 48.
- **Ảnh món** chỉ lấy từ `image_url` qua `RecipeImage`. Không thêm asset ảnh món nào vào repo.
- Store mới nhận `Stream<String?>? userIdChanges` và tự xoá khi đăng xuất hoặc đổi user (giống `FavoritesStore`).

## Review Focus

1. **Không tạo món trùng**: bấm "Gửi duyệt" 2 lần chỉ 1 request; lỗi mạng khi tạo mới thì đối chiếu id món mới trước khi mở khoá (§6.2.6). Test ở Task 10 (S6–S8).
2. **`submitted_at` đúng bản đang xem**: chuỗi gốc từ hàng chờ / chi tiết được gửi nguyên văn; `RECIPE_CHANGED` thì đọc lại và dùng chuỗi mới. Test ở Task 1 (M6), 12 (R4).
3. **Nháp sửa giữ đúng lượng và đơn vị**, nguyên liệu ngừng dùng được đánh dấu và khoá gửi; `INGREDIENT_NOT_FOUND` lúc gửi thì đánh dấu lại và về bước 2. Test ở Task 3 (D1–D4), 10 (S9).
4. **Dữ liệu lạ không làm crash**: NUMERIC dạng chuỗi, `ai_review` thiếu khoá hoặc sai kiểu, `instructions` không phải mảng, `message`/`hint` lạ, `total_count` thiếu. Test ở Task 1, 3 (P5), 4.
5. **Guard admin**: deep link `/admin…` khi không phải admin về `/profile`; `FORBIDDEN` giữa chừng cũng về; đổi sang tài khoản thường thì dòng Quản trị biến mất. Test ở Task 4 (G1–G4), 6, 7.
6. **Mục tiêu sau sửa thể trạng**: hôm nay đổi, ngày cũ giữ `target_kcal` lúc ghi; mọi khoảng lịch sử đang cache được tải lại. Test ở Task 5, 7.
7. **Đổi user xoá sạch** `MyRecipesStore`, `AdminGate`, badge ở tab Cá nhân. Test ở Task 3, 4.
8. **Ảnh**: > 5 MB, sai định dạng, upload lỗi thì không có URL nào vào nháp; ảnh null hoặc lỗi tải thì dùng `RecipeImage`. Test ở Task 2, 10.
9. **Không lộ email tác giả**: tên tác giả chỉ lấy từ `author_name` của API; email chỉ hiện ở header Cá nhân của chính mình. Test ở Task 9, 12.
10. **Catalog phân trang không lặp vô hạn, không trùng món**: `total_count` thiếu hoặc sai, trang rỗng, chạm trần 10 trang, trang sau lặp dòng của trang trước. Test ở Task 3 (P1–P7).

---

## Cấu trúc file

```
app/pubspec.yaml                                   (sửa, Task 10) image_picker
app/lib/main.dart                                  (sửa, Task 6) MyRecipesStore + MyRecipesScope, AdminGate + AdminScope
app/lib/core/router.dart                           (sửa, Task 6) route mới, guard admin, ?view=
app/lib/features/community/
  community_models.dart                            (mới, T1) CommunityRecipe, CommunityPage, MyRecipe, RecipeStatus, IngredientUnit, DraftIngredient, DraftStep, RecipeDraft, SubmitResult
  community_errors.dart                            (mới, T1) CommunityFailure…, mapCommunityError, stepForField
  draft_rules.dart, draft_nutrition.dart, image_rules.dart   (mới, T2)
  draft_builder.dart                               (mới, T3) buildDraft, markUnavailable
  community_repository.dart                        (mới, T3) CommunityRepository, SupabaseCommunityRepository, communityRepo
  my_recipes_store.dart                            (mới, T3) MyRecipesStore, MyRecipesScope
  community_feed.dart                              (mới, T3) CommunityFeed
  community_tab.dart                               (mới, T9)
  submit_recipe_controller.dart, submit_recipe_screen.dart, submitted_screen.dart   (mới, T10)
  my_recipes_screen.dart                           (mới; khung T6, hoàn thiện T11)
  widgets/…                                        (mới, T9–T11)
app/lib/features/admin/
  admin_models.dart                                (mới, T1) PendingRecipe, PendingPage, AiReview, ReviewDetail, AdminIngredient, IngredientCategory, IngredientForm, DeleteOutcome
  ingredient_rules.dart                            (mới, T2)
  admin_repository.dart, admin_gate.dart           (mới, T4)
  admin_screen.dart, review_detail_screen.dart, ingredient_form_screen.dart   (mới; khung T6, hoàn thiện T12–T14)
  widgets/…                                        (mới, T12–T14)
app/lib/features/profile/
  name_rules.dart, profile_repository.dart         (mới, T5)
  profile_screen.dart                              (viết lại, T7–T8)
  edit_body_screen.dart                            (mới; khung T6, hoàn thiện T7)
  change_password_screen.dart                      (mới; khung T6, hoàn thiện T8)
  widgets/…                                        (mới, T7–T8)
app/lib/features/recipes/recipe.dart               (sửa, T5 + T9) UserNutritionProfile mở rộng; Recipe.createdBy
app/lib/features/recipes/recipe_repository.dart    (sửa, T3 + T5 + T9) fetchAllPages; select hồ sơ; created_by
app/lib/features/recipes/recipe_catalog.dart       (sửa, T5) refreshProfile
app/lib/features/meal_logs/diary_store.dart        (sửa, T5) refreshCachedHistory
app/lib/features/meal_logs/meal_log_models.dart    (sửa, T3) FoodHit.densityGPerMl
app/lib/features/onboarding/body_info.dart         (sửa, T5) Gender/ActivityLevel/Goal.fromApi
app/lib/features/recipes/recipe_search_screen.dart (sửa, T6 + T9 + T15), recipe_search_controller.dart (T15), widgets/filter_sheet.dart (T15)
app/lib/features/recipes/recipe_detail_screen.dart (sửa, T9) chip Cộng đồng, "Đóng góp bởi …"
app/test/community/…, app/test/admin/…, app/test/profile/…
app/test/helpers/community_fixtures.dart, fake_community_repository.dart, fake_admin_repository.dart, fake_profile_repository.dart (mới); test_app.dart, fake_recipe_repository.dart (sửa)
```

---

### Task 1: Models + map lỗi cộng đồng / admin

**Files:**
- Create: `app/lib/features/community/community_models.dart`, `app/lib/features/community/community_errors.dart`, `app/lib/features/admin/admin_models.dart`, `app/test/helpers/community_fixtures.dart`
- Test: `app/test/community/community_models_test.dart`, `app/test/community/community_errors_test.dart`, `app/test/admin/admin_models_test.dart`

**Interfaces:**
- Consumes: `Recipe`, `Difficulty` (`recipes/recipe.dart`), `kCategoryLabels` (`recipe_search_controller.dart`), `Macros` (`meal_log_models.dart`).
- Produces:
  - **Hằng**: `final kSubmitCategories = kCategoryLabels.keys.toList(growable: false);` (7 danh mục, `kCategoryLabels` không có `gia_vi_an_kem`).
  - **`enum RecipeStatus { pending, approved, rejected }`**: `static RecipeStatus parse(Object?)`, giá trị lạ thì ra `pending`.
  - **`enum IngredientUnit { g, ml }`**: `apiValue`; `static IngredientUnit parse(Object?)`, lạ hoặc null thì ra `g`.
  - **`CommunityRecipe`**: `id, title, imageUrl?, category, servings, prepMinutes, cookMinutes, difficulty (Difficulty), kcal, proteinG, fatG, carbsG, authorName, submittedAt (DateTime UTC?)`. `static CommunityRecipe? fromRow(Object?)`: không phải Map hoặc thiếu `id`/`title` thì `null`; `author_name` thiếu thì `'Người dùng Elytra'`. `Recipe toRecipe()` (slug lấy từ row, `cuisine` rỗng, `fiberG`/`sodiumMg` = 0).
  - **`CommunityPage({required List<CommunityRecipe> items, required int totalCount})`**: `static CommunityPage fromRows(List rows)`; `totalCount` lấy từ dòng đầu, thiếu thì `items.length`.
  - **`MyRecipe`**: `id, title, imageUrl?, status, rejectReason?, submittedAt?, reviewedAt?, kcal?`. `static MyRecipe? fromRow(Object?)`.
  - **`DraftIngredient`**: `ingredientId (String?), name, amount (double), unit (IngredientUnit), per100 (Macros), densityGPerMl (double?), unavailable (bool = false)`; `copyWith(...)`.
  - **`DraftStep({required int key, String title = '', String description = ''})`**: `key` duy nhất trong nháp, dùng làm `ValueKey` cho `ReorderableListView`.
  - **`RecipeDraft`** (bất biến, `copyWith`): `id? (sửa món), title = '', category?, description = '', servings = 2, prepMinutes = 15, cookMinutes = 30, difficulty = Difficulty.easy, imageUrl?, ingredients = const [], steps = const [], rejectReason?`. `Map<String, Object?> toParams()` theo api-contract 6.1:
    - `p_title`, `p_description` đã `trim`; `p_description` rỗng thì bỏ khoá.
    - `p_ingredients`: `[{ingredient_id, amount, unit}]`.
    - `p_instructions`: `[{title?, description}]`; `title` rỗng sau `trim` thì bỏ khoá.
    - `p_image_url` chỉ có khi khác null; `p_recipe_id` chỉ có khi `id != null`.
  - **`SubmitResult`**: `id, status, servings, kcal, proteinG, fatG, carbsG, allergenIds (List<int>)`; `static SubmitResult fromJson(Object?)`: không phải Map thì ném `FormatException`.
  - **`community_errors.dart`**:
    - `sealed class CommunityFailure implements Exception` với các lớp: `FieldFailure({required String? field, required int? step})`, `RateLimited`, `IngredientUnavailable`, `RecipeLocked`, `RecipeNotFound`, `RecipeChanged`, `RecipeNotPending`, `Forbidden`, `NetworkFailure`, `UnknownFailure(String? code)`.
    - `CommunityFailure mapCommunityError(Object e)`: `PostgrestException.message` là mã, `hint` là trường. `VALIDATION_ERROR` → `FieldFailure(field: hint, step: stepForField(hint))`. `INGREDIENT_NOT_FOUND` → `IngredientUnavailable`. `SocketException`, `TimeoutException`, `http.ClientException` → `NetworkFailure`. `PostgrestException` có `code == '401'` hoặc mã `UNAUTHORIZED` → `UnknownFailure('UNAUTHORIZED')`. Còn lại → `UnknownFailure(message)`.
    - `int? stepForField(String? hint)`: `title, category, description, servings, prep_time_minutes, difficulty, image_url` → 0; `ingredients` → 1; `instructions` → 2; khác → `null`.
    - `String failureMessage(CommunityFailure f)`: câu tiếng Việt chung (dùng cho snackbar). `RateLimited` → `'Bạn đã gửi 5 món hôm nay, quay lại vào ngày mai'`.
  - **`admin_models.dart`**:
    - `PendingRecipe`: `id, title, category, servings, imageUrl?, kcal, proteinG, fatG, carbsG, authorName, submittedAtRaw (String), submittedAt (DateTime UTC), rejectReason?, aiReview (AiReview?)`; `static PendingRecipe? fromRow(Object?)` (thiếu `id` hoặc `submitted_at` thì `null`); `PendingRecipe copyWith({AiReview? aiReview, String? submittedAtRaw})`.
    - `PendingPage({items, totalCount})`, `static PendingPage fromRows(List)`.
    - `AiReview`: `isDish (double?), suggestedCategory (String?), categoryMatches (bool?), kcalLevel (int? 0–4), warnings (List<String>)`. `static AiReview? fromJson(Object?)`: không phải Map thì `null`; từng phần sai kiểu thì để null / rỗng; `kcalLevel` ngoài 0–4 thì null; phần tử `warnings` không phải chuỗi thì bỏ.
    - `ReviewIngredient({name, amount, unit})`, `ReviewStep({title?, description})`.
    - `ReviewDetail`: `id, title, description?, category, servings, prepMinutes, cookMinutes, difficulty, imageUrl?, kcal, proteinG, fatG, carbsG, ingredients, steps, allergenIds (Set<int>), submittedAtRaw, rejectReason?, aiReview?, status (RecipeStatus)`; `static ReviewDetail fromRow(Map)`: `instructions` không phải mảng thì `steps` rỗng.
    - `AdminIngredient`: `id, code, nameVi, nameEn?, categoryId, kcal, proteinG, fatG, carbsG, fiberG, sodiumMg, ediblePct, densityGPerMl, isFeatured, isActive, allergenIds (Set<int>)`; `fromRow`.
    - `IngredientCategory({required int id, required String name})`.
    - `IngredientForm` (bất biến, `copyWith`): `id?, nameVi = '', nameEn = '', categoryId?, kcal?, proteinG?, fatG?, carbsG?, fiberG = 0, sodiumMg?, ediblePct = 100, densityGPerMl = 1, isFeatured = false, allergenIds = const {}`; `factory IngredientForm.from(AdminIngredient a)`; `Map<String, Object?> toParams()` theo api-contract 7.3 (`p_id` chỉ có khi sửa; `p_name_en` rỗng thì bỏ).
    - `enum DeleteOutcome { deleted, deactivated }`: `static DeleteOutcome parse(Object?)` (đọc `action`).
  - **`community_fixtures.dart`**: `communityRows` (3 dòng, 1 dòng NUMERIC dạng chuỗi, 1 dòng thiếu `author_name`, `total_count: 45`), `submitResultJson` (285 kcal, P 18, F 7, C 34, allergens `[1, 2]`), `pendingRows` (1 dòng có `reject_reason` + `ai_review` đủ, 1 dòng `ai_review: {is_dish: '0.9', warnings: [1, 'Danh mục…']}`), `reviewDetailRow`, `ingredientRows`.

- [ ] **Step 1: Viết test fail**

```dart
test('M1 community: số dạng chuỗi, tác giả mặc định, total_count', () {
  final p = CommunityPage.fromRows(communityRows);
  expect(p.totalCount, 45);
  expect(p.items[1].kcal, 145.0);
  expect(p.items[2].authorName, 'Người dùng Elytra');
});
test('M2 toParams: bỏ khoá rỗng, giữ đơn vị', () {
  final d = RecipeDraft(title: ' Gỏi ', category: 'mon_man', servings: 2,
      ingredients: [di('a', 150, IngredientUnit.g), di('b', 200, IngredientUnit.ml)],
      steps: [DraftStep(key: 1, title: '  ', description: 'Trộn')]);
  final p = d.toParams();
  expect(p['p_title'], 'Gỏi');
  expect(p.containsKey('p_description'), isFalse);
  expect(p.containsKey('p_recipe_id'), isFalse);
  expect(p['p_ingredients'], [
    {'ingredient_id': 'a', 'amount': 150.0, 'unit': 'g'},
    {'ingredient_id': 'b', 'amount': 200.0, 'unit': 'ml'},
  ]);
  expect(p['p_instructions'], [{'description': 'Trộn'}]);
  expect(d.copyWith(id: 'r1').toParams()['p_recipe_id'], 'r1');
});
test('M3 SubmitResult lấy số server', () {
  final r = SubmitResult.fromJson(submitResultJson);
  expect(r.kcal, 285); expect(r.allergenIds, [1, 2]);
  expect(() => SubmitResult.fromJson('x'), throwsFormatException);
});
test('M4 RecipeStatus/IngredientUnit lạ', () {
  expect(RecipeStatus.parse('weird'), RecipeStatus.pending);
  expect(IngredientUnit.parse(null), IngredientUnit.g);
});
test('M5 AiReview thiếu khoá hoặc sai kiểu không crash', () {
  expect(AiReview.fromJson(null), isNull);
  final a = AiReview.fromJson({'is_dish': '0.9', 'kcal_plausibility': {'level': 9}, 'warnings': [1, 'Có thể chứa Hải sản']})!;
  expect(a.isDish, 0.9); expect(a.kcalLevel, isNull); expect(a.warnings, ['Có thể chứa Hải sản']);
  expect(a.categoryMatches, isNull);
});
test('M6 PendingRecipe giữ submitted_at nguyên văn', () {
  final p = PendingPage.fromRows(pendingRows).items.first;
  expect(p.submittedAtRaw, '2026-12-01T03:04:05.123456+00:00');
  expect(p.rejectReason, isNotNull);
  expect(p.aiReview!.warnings, hasLength(2));
});
test('M7 ReviewDetail: instructions hỏng thì steps rỗng', () {
  expect(ReviewDetail.fromRow({...reviewDetailRow, 'instructions': 'x'}).steps, isEmpty);
});
test('E1 hint → bước', () {
  final f = mapCommunityError(const PostgrestException(message: 'VALIDATION_ERROR', hint: 'servings')) as FieldFailure;
  expect(f.step, 0);
  expect(stepForField('ingredients'), 1);
  expect(stepForField('instructions'), 2);
  expect(stepForField('lạ'), isNull);
});
test('E2 mã riêng', () {
  expect(mapCommunityError(const PostgrestException(message: 'INGREDIENT_NOT_FOUND', hint: 'ingredients')), isA<IngredientUnavailable>());
  expect(mapCommunityError(const PostgrestException(message: 'RATE_LIMITED', hint: 'Tối đa 5 công thức mỗi ngày')), isA<RateLimited>());
  expect(mapCommunityError(const PostgrestException(message: 'RECIPE_CHANGED', hint: 'submitted_at')), isA<RecipeChanged>());
  expect(mapCommunityError(const PostgrestException(message: 'FORBIDDEN')), isA<Forbidden>());
});
test('E3 lỗi mạng và message lạ', () {
  expect(mapCommunityError(const SocketException('x')), isA<NetworkFailure>());
  expect(mapCommunityError(TimeoutException('t')), isA<NetworkFailure>());
  expect(mapCommunityError(const PostgrestException(message: 'boom')), isA<UnknownFailure>());
  expect(mapCommunityError(StateError('?')), isA<UnknownFailure>());
});
test('E4 IngredientForm.toParams', () {
  final p = const IngredientForm(nameVi: 'Đậu', categoryId: 3, kcal: 100, proteinG: 10, fatG: 1, carbsG: 20, sodiumMg: 5).toParams();
  expect(p.containsKey('p_id'), isFalse);
  expect(p.containsKey('p_name_en'), isFalse);
  expect(p['p_edible_portion_pct'], 100);
});
```

(`di(id, amount, unit)` là helper trong `community_fixtures.dart`, `per100` = 100 kcal, P 10, C 10, F 5.)

- [ ] **Step 2: Chạy `flutter test test/community/ test/admin/`**: FAIL (chưa có file).
- [ ] **Step 3: Cài đặt** theo Interfaces. Đọc số bằng helper chịu được `num`/`String`/`null`, giống `_num` trong `recipe.dart`.
- [ ] **Step 4: Chạy lại**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(community): community and admin models with error mapping`

---

### Task 2: `draft_rules`, `draft_nutrition`, `image_rules`, `ingredient_rules` (TDD)

**Files:**
- Create: `app/lib/features/community/draft_rules.dart`, `app/lib/features/community/draft_nutrition.dart`, `app/lib/features/community/image_rules.dart`, `app/lib/features/admin/ingredient_rules.dart`
- Test: `app/test/community/draft_rules_test.dart`, `app/test/community/draft_nutrition_test.dart`, `app/test/community/image_rules_test.dart`, `app/test/admin/ingredient_rules_test.dart`

**Interfaces:**
- Consumes: Task 1 (`RecipeDraft`, `DraftIngredient`, `IngredientUnit`, `IngredientForm`), `Macros`.
- Produces:
  - **`draft_rules.dart`**:
    - `abstract final class DraftLimits`: `titleMin = 3, titleMax = 120, descMax = 2000, servingsMin = 1, servingsMax = 20, timeMax = 600, ingMin = 2, ingMax = 40, amountMax = 5000, stepsMin = 1, stepsMax = 30, stepTitleMax = 120, stepDescMax = 1000`.
    - `Map<String, String> validateStep(int step, RecipeDraft d)`: khoá lỗi là tên trường API. Bước 0: `title`, `category`, `description`, `servings`, `prep_time_minutes` (gộp cả hai thời gian), `difficulty`. Bước 1: `ingredients` (thiếu / thừa) và `ingredients.<i>` (lượng sai). Bước 2: `instructions` (thiếu / thừa), `instructions.<i>.title`, `instructions.<i>.description`. Độ dài tính sau `trim`.
    - `String? validateAmount(double? v)`: null hoặc ≤ 0 thì `'Nhập khối lượng lớn hơn 0'`; > 5000 thì `'Tối đa 5.000'`.
    - `bool hasUnavailable(RecipeDraft d)`.
    - `bool canSubmit(RecipeDraft d)`: cả 3 bước không lỗi và `!hasUnavailable(d)`.
  - **`draft_nutrition.dart`**:
    - `double gramsOf(DraftIngredient i)`: `ml` → `amount × (densityGPerMl ?? 1)`, `g` → `amount`.
    - `Macros draftPerServing(List<DraftIngredient> list, int servings)`: tổng `gram × per100 / 100` (phần ăn được = 100 %), làm tròn 1 chữ số, chia `servings` rồi làm tròn 1 chữ số, giống `submit_recipe`. Danh sách rỗng thì ra `Macros` 0.
  - **`image_rules.dart`**:
    - `const kMaxImageBytes = 5 * 1024 * 1024;`
    - `String? imageExt(String name, {String? mimeType})`: đuôi `jpg`/`jpeg` → `'jpg'`, `png`, `webp` (không phân biệt hoa thường); không có đuôi thì đoán theo `mimeType` (`image/jpeg|png|webp`); còn lại `null`.
    - `String? checkImage({required String name, required int bytes, String? mimeType})`: sai định dạng → `'Chỉ nhận ảnh JPG, PNG hoặc WebP'`; `bytes > kMaxImageBytes` → `'Ảnh lớn hơn 5 MB'`; hợp lệ → `null`.
    - `String imagePath(String uid, int millis, String ext)` → `'$uid/$millis.$ext'`.
    - `String contentTypeFor(String ext)` → `image/jpeg|png|webp`.
  - **`ingredient_rules.dart`**:
    - `double macroSum(IngredientForm f)`: đạm + béo + bột + xơ (null tính 0).
    - `Map<String, String> validateIngredientForm(IngredientForm f)`: khoá theo `hint` của API: `name_vi` (2–150), `category_id` (bắt buộc, khác 15), `calories` (0–900), `protein`/`fat`/`carbs`/`fiber` (0–100), `macros` (tổng > 100), `sodium_mg` (0–40000), `edible_portion_pct` (1–100), `density` (0,1–3).

- [ ] **Step 1: Viết test fail** (đủ biên)

```dart
test('R1 bước 1: tên 2/3/120/121 ký tự, danh mục, khẩu phần 0/1/20/21', () {
  expect(validateStep(0, base.copyWith(title: 'ab')), contains('title'));
  expect(validateStep(0, base.copyWith(title: 'abc')), isNot(contains('title')));
  expect(validateStep(0, base.copyWith(title: 'a' * 121)), contains('title'));
  expect(validateStep(0, base.copyWith(category: null)), contains('category'));
  expect(validateStep(0, base.copyWith(servings: 21)), contains('servings'));
  expect(validateStep(0, base.copyWith(cookMinutes: 601)), contains('prep_time_minutes'));
});
test('R2 bước 2: 1/2/40/41 nguyên liệu, lượng 0/5000/5000,1', () {
  expect(validateStep(1, base.copyWith(ingredients: ings(1))), contains('ingredients'));
  expect(validateStep(1, base.copyWith(ingredients: ings(2))), isEmpty);
  expect(validateStep(1, base.copyWith(ingredients: ings(40))), isEmpty);
  expect(validateStep(1, base.copyWith(ingredients: ings(41))), contains('ingredients'));
  expect(validateAmount(0), isNotNull);
  expect(validateAmount(5000), isNull);
  expect(validateAmount(5000.1), 'Tối đa 5.000');
});
test('R3 bước 3: 0/1/30/31 bước, mô tả rỗng', () {
  expect(validateStep(2, base.copyWith(steps: [])), contains('instructions'));
  expect(validateStep(2, base.copyWith(steps: steps(30))), isEmpty);
  expect(validateStep(2, base.copyWith(steps: steps(31))), contains('instructions'));
  expect(validateStep(2, base.copyWith(steps: [DraftStep(key: 1, description: '  ')])), contains('instructions.0.description'));
});
test('R4 canSubmit khoá khi có nguyên liệu ngừng dùng', () {
  final d = valid.copyWith(ingredients: [valid.ingredients.first.copyWith(unavailable: true), ...valid.ingredients.skip(1)]);
  expect(canSubmit(valid), isTrue);
  expect(canSubmit(d), isFalse);
});
test('N1 ml × tỷ trọng; không có tỷ trọng thì 1', () {
  expect(gramsOf(di('a', 200, IngredientUnit.ml, density: 0.92)), closeTo(184, 1e-9));
  expect(gramsOf(di('a', 200, IngredientUnit.ml)), 200);
});
test('N2 mỗi phần làm tròn như DB', () {
  // 150 g (100 kcal/100 g) + 200 ml × 1,03 (50 kcal/100 g) = 150 + 103 = 253 kcal; 2 phần → 126,5
  final m = draftPerServing([di('a', 150, IngredientUnit.g), di('b', 200, IngredientUnit.ml, density: 1.03, kcal: 50)], 2);
  expect(m.kcal, 126.5);
  expect(draftPerServing(const [], 2).kcal, 0);
});
test('I1 ảnh: đuôi, mime, 5 MB', () {
  expect(checkImage(name: 'a.JPEG', bytes: 10), isNull);
  expect(checkImage(name: 'a.heic', bytes: 10), 'Chỉ nhận ảnh JPG, PNG hoặc WebP');
  expect(checkImage(name: 'blob', bytes: 10, mimeType: 'image/webp'), isNull);
  expect(checkImage(name: 'a.png', bytes: kMaxImageBytes), isNull);
  expect(checkImage(name: 'a.png', bytes: kMaxImageBytes + 1), 'Ảnh lớn hơn 5 MB');
  expect(imagePath('u1', 1731400000, 'jpg'), 'u1/1731400000.jpg');
});
test('G1 nguyên liệu: tổng macro 100 / 100,1, nhóm 15', () {
  expect(validateIngredientForm(okForm.copyWith(proteinG: 40, fatG: 20, carbsG: 30, fiberG: 10)), isNot(contains('macros')));
  expect(validateIngredientForm(okForm.copyWith(proteinG: 40, fatG: 20, carbsG: 30, fiberG: 10.1)), contains('macros'));
  expect(validateIngredientForm(okForm.copyWith(categoryId: 15)), contains('category_id'));
  expect(validateIngredientForm(okForm.copyWith(densityGPerMl: 0.09)), contains('density'));
  expect(validateIngredientForm(okForm.copyWith(kcal: 901)), contains('calories'));
});
```

- [ ] **Step 2: Chạy `flutter test test/community/ test/admin/ingredient_rules_test.dart`**: FAIL.
- [ ] **Step 3: Cài đặt** theo Interfaces.
- [ ] **Step 4: Chạy lại**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(community): draft, nutrition, image and ingredient rules`

---

### Task 3: `CommunityRepository` + `MyRecipesStore` + `CommunityFeed` + catalog phân trang

**Files:**
- Create: `app/lib/features/community/draft_builder.dart`, `app/lib/features/community/community_repository.dart`, `app/lib/features/community/my_recipes_store.dart`, `app/lib/features/community/community_feed.dart`, `app/test/helpers/fake_community_repository.dart`
- Modify: `app/lib/features/meal_logs/meal_log_models.dart` (`FoodHit.densityGPerMl` đọc `density_g_per_ml`), `app/lib/features/recipes/recipe_repository.dart` (`fetchAllPages`, `fetchAll`)
- Test: `app/test/community/draft_builder_test.dart`, `app/test/community/my_recipes_store_test.dart`, `app/test/community/community_feed_test.dart`, `app/test/recipes/fetch_all_pages_test.dart`

**Interfaces:**
- Consumes: Task 1, Task 2 (`gramsOf`), `FoodHit`.
- Produces:
  - **`draft_builder.dart`**:
    - `RecipeDraft buildDraft(Map<String, dynamic> recipeRow, List<Map<String, dynamic>> ingredientRows, Map<String, FoodHit> active)`: dòng nguyên liệu sắp theo `order_index`; lượng và đơn vị lấy từ `amount`/`unit`. Nếu `amount` null (dữ liệu cũ) thì lấy `amount_g` với đơn vị `g`. Có trong `active` thì lấy `per100` và tỷ trọng hiện tại; không có (hoặc `ingredient_id` null) thì `unavailable: true`, `per100` lấy từ các cột `*_per_100g` đã chụp, tên lấy `ingredient_name_raw`. `steps` dựng từ `instructions` với `key` tăng dần. `rejectReason` chỉ có khi `status == 'rejected'`. `status == 'approved'` thì ném `RecipeLocked`.
    - `List<DraftIngredient> markUnavailable(List<DraftIngredient> list, Set<String> activeIds)`: đánh dấu `unavailable` cho dòng có id không nằm trong `activeIds`, giữ nguyên các dòng khác.
  - **`abstract class CommunityRepository`**:
    - `Future<CommunityPage> listCommunity({required int page, int pageSize = 20})`
    - `Future<SubmitResult> submit(RecipeDraft d)`
    - `Future<void> deleteMine(String id)`
    - `Future<List<MyRecipe>> myRecipes()`: select `id, title, image_url, status, reject_reason, submitted_at, reviewed_at, calories_per_serving`, `created_by = uid`, sắp `submitted_at` giảm dần.
    - `Future<RecipeDraft> loadDraft(String id)`: đọc `recipes` + `recipe_ingredients`, gọi `activeIngredients`, rồi `buildDraft`.
    - `Future<Map<String, FoodHit>> activeIngredients(List<String> ids)`: `from('ingredients').select(...).inFilter('id', ids)` (RLS chỉ trả dòng đang hoạt động).
    - `Future<String> uploadImage(Uint8List bytes, String ext)`: đường dẫn `imagePath(uid, millis, ext)`, trả URL công khai.
    - `Future<void> deleteImage(String publicUrl)`: chỉ xoá khi URL thuộc thư mục `<uid>/` của bucket `user-recipe-images`; mọi lỗi đều nuốt.
    - Mọi lỗi ném ra đã qua `mapCommunityError`.
  - `SupabaseCommunityRepository` (constructor không chạm `supabase`) và `final communityRepo = SupabaseCommunityRepository();`.
  - **`MyRecipesStore extends ChangeNotifier`**:
    - Constructor: `MyRecipesStore({required CommunityRepository repo, Stream<String?>? userIdChanges})`.
    - `enum MyRecipesStatus { idle, loading, ready, error }`; các getter `status`, `List<MyRecipe> items`, `int pendingCount`, `int rejectedCount`, `Set<String> ids`.
    - `Future<void> ensureLoaded()` (chỉ tải một lần), `Future<void> refresh()`.
    - `void upsert(MyRecipe r)`: thêm vào đầu, hoặc thay dòng cùng id.
    - `Future<void> delete(String id)`: thành công thì bỏ dòng. Lỗi `RecipeLocked` thì `refresh()` rồi ném tiếp.
    - Đổi user thì xoá sạch và về `idle`; kết quả tải về muộn của user cũ bị bỏ (đếm generation).
    - `MyRecipesScope extends InheritedNotifier<MyRecipesStore>` có `maybeOf`/`of`.
  - **`CommunityFeed extends ChangeNotifier`**:
    - Constructor: `CommunityFeed({required CommunityRepository repo, int pageSize = 20})`.
    - `enum FeedStatus { loading, ready, empty, error }`; các getter `status`, `items`, `bool hasMore`, `bool loadingMore`, `bool moreFailed`.
    - `Future<void> loadFirst()`, `Future<void> refresh()` (tải lại trang 1, giữ danh sách cũ tới khi có kết quả).
    - `Future<void> loadMore()`: bỏ qua nếu đang tải hoặc `!hasMore`. `hasMore = items.length < totalCount`. Lỗi thì `moreFailed = true`, giữ danh sách.
  - **`recipe_repository.dart`**:
    - `Future<List<Map<String, dynamic>>> fetchAllPages(Future<List<Map<String, dynamic>>> Function(int page) fetchPage, {int pageSize = 100, int maxPages = 10})`: gọi trang 1, 2, …; dừng khi số dòng đã có ≥ `total_count` của dòng đầu trang 1, hoặc trang trả về < `pageSize` dòng, hoặc đã gọi `maxPages` trang. `total_count` thiếu hoặc hỏng thì chỉ dựa vào hai điều kiện sau. Khi ghép trang thì lọc trùng theo `id`, giữ dòng gặp trước (có món được duyệt giữa lúc tải làm lệch trang). Điều kiện "đủ `total_count`" tính theo số dòng đã nhận (trước lọc trùng), để trang lặp không làm gọi thêm trang thừa.
    - `fetchAll()` dùng `fetchAllPages` với `search_recipes {p_page, p_page_size: 100}`. Bỏ `debugPrint` và `kRecipeFetchLimit` (sửa chỗ dùng nếu có).
  - **`fake_community_repository.dart`**: các trường công khai `communityRows` (Map theo trang), `mine`, `drafts`, `active`, `submitResult`, `failOnce` (Map tên hàm → lỗi), `submitCalls`, `deleteCalls`, và `Completer? submitGate` để giữ `submit` chờ.

- [ ] **Step 1: Viết test fail**

```dart
test('P1 0 món: 1 lần gọi', () async { expect(await pages(0), (rows: 0, calls: 1)); });
test('P2 100 món: total_count 100 thì dừng sau trang 1', () async { expect(await pages(100), (rows: 100, calls: 1)); });
test('P3 101 món: 2 trang', () async { expect(await pages(101), (rows: 101, calls: 2)); });
test('P4 250 món: 3 trang', () async { expect(await pages(250), (rows: 250, calls: 3)); });
test('P5 total_count thiếu: dừng khi trang < 100', () async { expect(await pages(150, withTotal: false), (rows: 150, calls: 2)); });
test('P6 total_count 99999, trang nào cũng đủ 100 dòng: chạm trần, đúng 10 lần gọi', () async { expect(await pages(99999), (rows: 1000, calls: 10)); });
test('P7 trang 2 lặp lại 1 dòng của trang 1: kết quả không trùng id, giữ dòng gặp trước', () async {
  final r = await fetchAllPages((p) async => p == 1 ? rowsRange(0, 100, total: 150) : [rowsRange(99, 100, total: 150, title: 'mới').single, ...rowsRange(100, 149, total: 150)]);
  expect(r.map((e) => e['id']).toSet(), hasLength(r.length));
  expect(r.length, 149);
  expect(r[99]['title'], isNot('mới'));
});
test('D1 buildDraft giữ lượng + đơn vị gốc', () {
  final d = buildDraft(recipeRow(status: 'rejected'), [ingRow('a', 200, 'ml', 1), ingRow('b', 150, 'g', 0)], {'a': hit('a'), 'b': hit('b')});
  expect(d.ingredients.map((i) => (i.ingredientId, i.amount, i.unit)), [('b', 150.0, IngredientUnit.g), ('a', 200.0, IngredientUnit.ml)]);
  expect(d.rejectReason, isNotNull);
});
test('D2 nguyên liệu không đọc được → unavailable, dùng số đã chụp', () {
  final d = buildDraft(recipeRow(), [ingRow('a', 200, 'ml', 0, kcal: 884), ingRow(null, 50, 'g', 1)], {});
  expect(d.ingredients.every((i) => i.unavailable), isTrue);
  expect(d.ingredients.first.per100.kcal, 884);
  expect(d.ingredients.first.unit, IngredientUnit.ml);
});
test('D3 món đã duyệt → RecipeLocked', () {
  expect(() => buildDraft(recipeRow(status: 'approved'), const [], const {}), throwsA(isA<RecipeLocked>()));
});
test('D4 markUnavailable chỉ đánh dấu id không còn hoạt động', () {
  final out = markUnavailable([di('a', 1, IngredientUnit.g), di('b', 1, IngredientUnit.g)], {'a'});
  expect(out.map((i) => i.unavailable), [false, true]);
});
test('S1 MyRecipesStore: đếm chờ / từ chối', () async { /* mine: 1 pending, 1 rejected, 1 approved → pendingCount 1, rejectedCount 1 */ });
test('S2 xoá món đã duyệt → RECIPE_LOCKED: tải lại và ném tiếp', () async {
  repo.failOnce['deleteMine'] = RecipeLocked();
  await expectLater(store.delete('ok'), throwsA(isA<RecipeLocked>()));
  expect(repo.myRecipesCalls, 2);
});
test('S3 đổi user xoá sạch, kết quả muộn của user cũ bị bỏ', () async { /* uid u1 → gate myRecipes → emit u2 → mở gate → items rỗng */ });
test('F1 CommunityFeed: tải trang 2 theo total_count, hết thì dừng', () async {
  // 25 món, pageSize 20: loadFirst → 20, hasMore; loadMore → 25, !hasMore; loadMore lần nữa không gọi repo
});
test('F2 loadMore lỗi giữ danh sách, moreFailed; gọi trùng khi đang tải chỉ 1 request', () async { /* … */ });
test('F3 trống và lỗi lần đầu', () async { /* rows rỗng → FeedStatus.empty; failOnce → error */ });
```

(`pages(n, {withTotal = true})` là helper trong test: dựng `fetchPage` giả trả `n` dòng chia trang 100, mỗi dòng có `total_count = n` (trừ khi `withTotal: false`), đếm số lần gọi. `rowsRange(from, to, {total, title})` dựng các dòng id `'r$i'`.)

- [ ] **Step 2: Chạy `flutter test test/community/ test/recipes/fetch_all_pages_test.dart`**: FAIL.
- [ ] **Step 3: Cài đặt** theo Interfaces. `FoodHit` thêm trường `final double? densityGPerMl` (tham số tuỳ chọn, các chỗ tạo `FoodHit` cũ không phải sửa).
- [ ] **Step 4: Chạy `flutter test`** (toàn bộ, vì đổi `fetchAll`): PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(community): community repository, my recipes store, feed; paginate recipe catalog`

---

### Task 4: `AdminRepository` + `AdminGate`

**Files:**
- Create: `app/lib/features/admin/admin_repository.dart`, `app/lib/features/admin/admin_gate.dart`, `app/test/helpers/fake_admin_repository.dart`
- Test: `app/test/admin/admin_gate_test.dart`, `app/test/admin/admin_repository_test.dart`

**Interfaces:**
- Consumes: Task 1 (`admin_models`, `mapCommunityError`, `CommunityFailure`).
- Produces:
  - **`abstract class AdminRepository`**:
    - `Future<bool> isAdmin()`
    - `Future<PendingPage> pending({required int page, int pageSize = 20})`
    - `Future<ReviewDetail> reviewDetail(String id)`: `recipes` select `*, recipe_ingredients(ingredient_name_raw, amount, unit, order_index), recipe_allergens(allergen_id)`.
    - `Future<void> review({required String id, required bool approve, required String submittedAtRaw, String? reason})`
    - `Future<AiReview?> aiReview(String recipeId)`
    - `Future<List<AdminIngredient>> ingredients()`: bảng `ingredients` kèm `ingredient_allergens(allergen_id)`, sắp theo `code`.
    - `Future<List<IngredientCategory>> categories()`: bỏ id 15.
    - `Future<({String id, String code})> saveIngredient(IngredientForm f)`
    - `Future<void> setActive(String id, bool active)`
    - `Future<DeleteOutcome> deleteIngredient(String id)`
    - Lỗi RPC qua `mapCommunityError`.
  - `aiReview` gọi `functions.invoke('recipe-review-assist', body: {'recipe_id': id})`. 200 thì `AiReview.fromJson(data['ai_review'])` (null là hợp lệ). Lỗi map bằng `CommunityFailure mapAiError(Object e)`: `FunctionException` 403 → `Forbidden`, 404 → `RecipeNotFound`, 409 → `RecipeNotPending`, 401 → `UnknownFailure('UNAUTHORIZED')`. Lỗi mạng → `NetworkFailure`. Mã khác → `UnknownFailure`.
  - `SupabaseAdminRepository` và `final adminRepo = SupabaseAdminRepository();`.
  - **`enum AdminStatus { unknown, admin, notAdmin }`**
  - **`AdminGate extends ChangeNotifier`**:
    - Constructor: `AdminGate({required Future<bool> Function() check, Future<int> Function()? countPending, Stream<String?>? userIdChanges})`.
    - Getter: `status`, `bool get isAdmin`, `bool get failed` (lần kiểm gần nhất lỗi), `int? pendingCount`.
    - `Future<void> refresh()`: gọi `check`. Lỗi thì giữ `unknown` và `failed = true`. Là admin thì gọi thêm `countPending` (lỗi thì `pendingCount = null`).
    - `void markNotAdmin()`: `status = notAdmin`, `pendingCount = null`.
    - User đổi sang id mới: `unknown` rồi `refresh()`. User null: `notAdmin`, xoá `pendingCount`. Kết quả về muộn của user cũ bị bỏ.
    - `AdminScope extends InheritedNotifier<AdminGate>` có `maybeOf`/`of`.
  - **`fake_admin_repository.dart`**: `isAdminValue`, `pendingRows`, `details`, `aiResult`, `ingredientRows`, `categoriesList`, `deleteOutcome`, `failOnce`, `reviewCalls` (ghi `(id, approve, submittedAtRaw, reason)`), `aiGate` (Completer).

- [ ] **Step 1: Viết test fail**

```dart
test('G1 đăng nhập admin → admin + pendingCount', () async {
  final g = AdminGate(check: () async => true, countPending: () async => 3, userIdChanges: users.stream);
  users.add('u1'); await pumpEventQueue();
  expect(g.status, AdminStatus.admin); expect(g.pendingCount, 3);
});
test('G2 đăng xuất xoá cache', () async { /* sau G1: users.add(null) → notAdmin, pendingCount null */ });
test('G3 markNotAdmin (FORBIDDEN)', () async { /* admin → markNotAdmin → notAdmin, notifyListeners 1 lần */ });
test('G4 đổi tài khoản: kết quả muộn của user cũ bị bỏ', () async {
  // check của u1 chờ gate; users.add('u2') (check u2 trả false); mở gate u1 trả true → status vẫn notAdmin
});
test('G5 lỗi mạng: unknown + failed; refresh lại thành công thì xoá failed', () async { /* … */ });
test('A1 mapAiError', () {
  expect(mapAiError(FunctionException(status: 403)), isA<Forbidden>());
  expect(mapAiError(FunctionException(status: 409)), isA<RecipeNotPending>());
  expect(mapAiError(const SocketException('x')), isA<NetworkFailure>());
  expect(mapAiError(FunctionException(status: 500)), isA<UnknownFailure>());
});
```

- [ ] **Step 2: Chạy `flutter test test/admin/`**: FAIL.
- [ ] **Step 3: Cài đặt** theo Interfaces.
- [ ] **Step 4: Chạy lại**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(admin): admin repository and admin gate`

---

### Task 5: `ProfileRepository` + hồ sơ mở rộng + làm mới sau khi sửa

**Files:**
- Create: `app/lib/features/profile/name_rules.dart`, `app/lib/features/profile/profile_repository.dart`, `app/test/helpers/fake_profile_repository.dart`
- Modify: `app/lib/features/onboarding/body_info.dart`, `app/lib/features/recipes/recipe.dart` (`UserNutritionProfile`), `app/lib/features/recipes/recipe_repository.dart` (`fetchProfile` select), `app/lib/features/recipes/recipe_catalog.dart` (`refreshProfile`), `app/lib/features/meal_logs/diary_store.dart` (`refreshCachedHistory`), `app/test/helpers/fake_recipe_repository.dart` (nếu cần đếm `fetchProfile`)
- Test: `app/test/profile/name_rules_test.dart`, `app/test/recipes/recipe_model_test.dart` (thêm ca), `app/test/recipes/recipe_catalog_test.dart` (thêm ca), `app/test/diary/…` (thêm ca cho `refreshCachedHistory`, đặt cạnh test `DiaryStore` hiện có)

**Interfaces:**
- Consumes: `BodyInfo`, `Gender`, `ActivityLevel`, `Goal`, `authRepo.updatePassword`.
- Produces:
  - `static Gender? Gender.fromApi(String?)` (`'male'`/`'female'`; `'other'` và giá trị lạ → `null`), `static ActivityLevel? ActivityLevel.fromApi(String?)`, `static Goal? Goal.fromApi(String?)`. Ánh xạ ngược với `BodyInfo.toJson`.
  - **`UserNutritionProfile`** thêm các trường: `Gender? gender`, `int? age`, `double? heightCm`, `double? weightKg`, `ActivityLevel? activity`, `Goal? goal`, `double? bmi`, `bool vegetarian` (`dietary_preference == 'vegetarian'`). Thêm `bool get hasBody` (đủ 6 trường, `gender` có thể null). `fetchProfile` select thêm `gender, age, height_cm, weight_kg, activity_level, goal, bmi, dietary_preference`.
  - `Future<void> RecipeCatalog.refreshProfile()`: chỉ gọi `repo.fetchProfile()`, thay `_profile`, notify. Bỏ kết quả nếu `clear()` chạy giữa chừng.
  - `Future<void> DiaryStore.refreshCachedHistory()`: `refreshHistory` cho mọi khoảng đang có trong `_histories`.
  - **`name_rules.dart`**: `String? validateDisplayName(String raw)`: `trim` rồi kiểm tra; < 2 hoặc > 50 ký tự → `'Tên từ 2 đến 50 ký tự'`; chứa `'@'` → `'Tên không được chứa @'`; hợp lệ → `null`.
  - **`abstract class ProfileRepository`**:
    - `Future<void> updateName(String name)`: ném `ArgumentError` nếu `validateDisplayName` báo lỗi, **không gọi mạng**.
    - `Future<void> setVegetarian(bool on)`: ghi `dietary_preference`.
    - `Future<void> changePassword(String password)`.
  - `SupabaseProfileRepository` và `final profileRepo = SupabaseProfileRepository();`.
  - `fake_profile_repository.dart`: `failOnce`, `calls`.

- [ ] **Step 1: Viết test fail**

```dart
test('N1 tên: @, 1/2/50/51 ký tự, trim', () {
  expect(validateDisplayName('lan@x'), 'Tên không được chứa @');
  expect(validateDisplayName(' A '), 'Tên từ 2 đến 50 ký tự');
  expect(validateDisplayName('An'), isNull);
  expect(validateDisplayName('a' * 51), isNotNull);
});
test('N2 updateName chặn ở app, không gọi mạng', () async {
  final repo = SupabaseProfileRepository();
  expect(() => repo.updateName('a@b'), throwsArgumentError); // ném trước khi chạm supabase
});
test('P1 hồ sơ: other → gender null, vegetarian, very_active', () {
  final p = UserNutritionProfile.fromRow({'gender': 'other', 'activity_level': 'very_active', 'goal': 'lose_weight', 'dietary_preference': 'vegetarian', 'age': 22, 'height_cm': '160', 'weight_kg': 52});
  expect(p.gender, isNull); expect(p.activity, ActivityLevel.veryActive); expect(p.vegetarian, isTrue); expect(p.heightCm, 160);
});
test('C1 refreshProfile chỉ gọi fetchProfile', () async { /* fetchAllCalls không đổi; profile mới; notify */ });
test('H1 refreshCachedHistory tải lại mọi khoảng đang cache', () async { /* ensureHistory 2 khoảng → đổi target trong repo giả → refreshCachedHistory → cả 2 khoảng có target mới ở ngoài, days[] giữ target cũ */ });
```

- [ ] **Step 2: Chạy `flutter test test/profile/ test/recipes/ test/diary/`**: FAIL.
- [ ] **Step 3: Cài đặt** theo Interfaces.
- [ ] **Step 4: Chạy `flutter test`** (toàn bộ): PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(profile): profile repository, extended profile, catalog and diary refresh`

**→ DỪNG**: báo tóm tắt Task 1–5 và số test.

---

### Task 6: Router, guard admin, scope ở gốc app (native)

**Files:**
- Create (khung, chỉ `Scaffold` + `AppBar` tiêu đề đúng): `community/submit_recipe_screen.dart`, `community/my_recipes_screen.dart`, `admin/admin_screen.dart`, `admin/review_detail_screen.dart`, `admin/ingredient_form_screen.dart`, `profile/edit_body_screen.dart`, `profile/change_password_screen.dart`
- Modify: `app/lib/core/router.dart`, `app/lib/main.dart`, `app/lib/features/recipes/recipe_search_screen.dart` (`requestedMode`), `app/test/helpers/test_app.dart`
- Test: `app/test/core/router_test.dart` (thêm ca)

**Interfaces:**
- Consumes: Task 3 (`MyRecipesStore`, `MyRecipesScope`, `communityRepo`), Task 4 (`AdminGate`, `AdminScope`, `adminRepo`), `CommunityRecipe`, `PendingRecipe`.
- Produces:
  - `enum RecipeListMode { all, community, favorites }`; `RecipeListMode parseListMode(String? v)` (`'community'`, `'favorites'`, còn lại `all`); `RecipeSearchScreen({super.key, RecipeListMode? requestedMode})`. Mode được áp ở `initState`, và ở `didUpdateWidget` khi giá trị mới khác giá trị cũ. Task này chưa vẽ segment Cộng đồng: tạm hiện chữ "Cộng đồng" ở thân màn.
  - `buildRouter({..., AdminGate? admin, Map<String, WidgetBuilder>? screenOverrides})`:
    - `refreshListenable: Listenable.merge([auth, if (admin != null) admin])`.
    - `admin == null` hoặc `admin.status == AdminStatus.notAdmin`, mà `loc` bắt đầu bằng `/admin` → `'/profile'`.
  - Route mới, tất cả `parentNavigatorKey: rootKey`:
    - `/community/new` → `SubmitRecipeScreen()`.
    - `/community/:id/edit` → `SubmitRecipeScreen(editId: id)`.
    - `/my-recipes` → `MyRecipesScreen()`.
    - `/admin` → `AdminScreen()`.
    - `/admin/review/:id` → `ReviewDetailScreen(id: id, initial: extra as PendingRecipe?)`.
    - `/admin/ingredients/new` → `IngredientFormScreen()`.
    - `/admin/ingredients/:id` → `IngredientFormScreen(id: id)`.
    - `/profile/body` → `EditBodyScreen()`.
    - `/profile/password` → `ChangePasswordScreen()`.
  - `/recipes` builder: `RecipeSearchScreen(requestedMode: parseListMode(state.uri.queryParameters['view']))`.
  - `/recipes/:id` builder: `extra` là `Recipe` → `initial`; là `CommunityRecipe` → `initial: c.toRecipe(), authorName: c.authorName`. `RecipeDetailScreen` thêm tham số `String? authorName` (Task 9 mới dùng).
  - `main.dart`: tạo `MyRecipesStore(repo: communityRepo, userIdChanges: …)` và `final adminGate = AdminGate(check: adminRepo.isAdmin, countPending: () async => (await adminRepo.pending(page: 1, pageSize: 1)).totalCount, userIdChanges: …)` (biến toàn cục cấp file, khởi tạo lười như `authNotifier`). Bọc thêm `MyRecipesScope` và `AdminScope`. `final router = buildRouter(auth: authNotifier, admin: adminGate);`.
  - `pumpTestApp` thêm tham số `AdminGate? admin`, `MyRecipesStore? myRecipes` (mặc định dùng bản giả).

- [ ] **Step 1: Viết test fail**

```dart
testWidgets('deep link /admin khi không phải admin → /profile', (t) async {
  final gate = AdminGate(check: () async => false)..markNotAdmin();
  final r = await pumpTestApp(t, auth: FakeAuth(isLoggedIn: true), catalog: catalog, admin: gate, initialLocation: '/admin');
  expect(r.routeInformationProvider.value.uri.path, '/profile');
});
testWidgets('/admin/review/x khi gate unknown → ở lại; gate báo notAdmin → /profile', (t) async { /* … */ });
testWidgets('admin vào được /admin/ingredients/new', (t) async { /* gate admin → tìm thấy AppBar 'Nguyên liệu' */ });
testWidgets('/recipes?view=favorites mở đúng segment', (t) async { /* segment Yêu thích được chọn */ });
testWidgets('/community/new che thanh tab', (t) async { expect(find.byType(NavigationBar), findsNothing); });
```

- [ ] **Step 2: Chạy `flutter test test/core/router_test.dart`**: FAIL.
- [ ] **Step 3: Cài đặt** theo Interfaces.
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(core): routes for community, admin and profile with admin guard`

---

### Task 7: Tab Cá nhân mới + sửa tên + sửa thể trạng (native)

**Ảnh cần so:** `ca-nhan-01-nguoi-dung-thuong.png`, `ca-nhan-02-quan-tri-vien-chua-co-ten.png`, `ca-nhan-03-sua-the-trang.png`, `ca-nhan-04-sheet-sua-ten.png`, `ca-nhan-06-dang-tai.png`, `ca-nhan-07-loi-tai-the-trang.png` (node trong README Sprint 7).

**Files:**
- Create: `profile/widgets/profile_header.dart`, `profile/widgets/body_stats_card.dart`, `profile/widgets/settings_row.dart`, `profile/widgets/edit_name_sheet.dart`
- Modify: `app/lib/features/profile/profile_screen.dart` (viết lại), `app/lib/features/profile/edit_body_screen.dart`
- Test: `app/test/profile/profile_screen_test.dart` (viết lại), `app/test/profile/edit_body_screen_test.dart`

**Interfaces:**
- Consumes: Task 3 (`MyRecipesScope`), Task 4 (`AdminScope`), Task 5 (`profileRepo`, `UserNutritionProfile`, `refreshProfile`, `refreshCachedHistory`, `validateDisplayName`), `FavoritesScope` (`count`), `NutritionCalculator.compute`, `bmi`/`bmiCategory`/`minHealthyWeightKg` (`body_info_rules.dart`), `ChoiceCard`/`MeasureCard`/`SectionLabel` (`wizard_widgets.dart`), `showAppSheet`, `nutritionRepo.save`.
- Produces:
  - `ProfileScreen({super.key, Future<void> Function()? signOut, String? Function()? email, ProfileRepository? repo})`: giữ hai tham số tiêm cũ.
  - `SettingsRow({required IconData icon, required String title, String? subtitle, String? value, int? badge, Widget? trailing, bool danger = false, VoidCallback? onTap})`: cao ≥ 56, chevron khi có `onTap` và không có `trailing`.
  - `ProfileHeader({String? name, String? email, bool isAdmin, VoidCallback onEditName})`: chưa có tên thì hiện "Thêm tên của bạn" và icon `person`.
  - `BodyStatsCard({required UserNutritionProfile profile, required VoidCallback onEdit})`.
  - `Future<void> showEditNameSheet(BuildContext context, {String? current, required ProfileRepository repo})`: lưu xong gọi `RecipeScope.of(context).refreshProfile()`.
  - `EditBodyScreen({super.key, Future<void> Function(BodyInfo)? save})` (mặc định `nutritionRepo.save`). Theo §6.5.3:
    - Giới tính chỉ Nam / Nữ; hồ sơ `gender == null` thì không chọn sẵn.
    - "Lưu thay đổi" khoá khi chưa đổi gì, còn lỗi, hoặc chưa chọn giới tính.
    - Thẻ so sánh tính bằng `NutritionCalculator.compute`.
    - Lưu xong: `catalog.refreshProfile()`, `diary.refreshDay(isoDate(vnNow()))`, `diary.refreshCachedHistory()`, rồi `pop` và hiện snackbar "Đã cập nhật mục tiêu".
  - Dòng "Món của tôi" và "Quản trị nội dung" gọi `ensureLoaded()` / `refresh()` của store tương ứng ở `initState` (không await).

- [ ] **Step 1: Viết test fail**

```dart
testWidgets('P1 user thường: không có Quản trị, badge Món của tôi = 2', (t) async {
  await pumpProfile(t, admin: notAdminGate, mine: [pending, rejected, approved]);
  expect(find.text('Quản trị nội dung'), findsNothing);
  expect(find.text('1 chờ duyệt · 1 bị từ chối'), findsOneWidget);
  expect(find.text('2'), findsOneWidget);
});
testWidgets('P2 admin chưa có tên: "Thêm tên của bạn", chip Quản trị viên, badge hàng chờ', (t) async { /* … */ });
testWidgets('P3 sheet sửa tên: có @ thì báo lỗi, không gọi repo', (t) async { /* … */ });
testWidgets('P4 đang tải / lỗi có Thử lại', (t) async { /* catalog loading → skeleton; error → 'Thử lại' gọi refresh */ });
testWidgets('B1 sửa thể trạng: thẻ so sánh cũ → mới', (t) async {
  await pumpEditBody(t, profile: lanAnh); // 1.936 kcal
  await t.enterText(find.byKey(const Key('weight')), '55'); await t.pump();
  expect(find.textContaining('1.936'), findsOneWidget);
  expect(find.textContaining(kcalVi(NutritionCalculator.compute(lanAnh55).targetKcal)), findsOneWidget);
});
testWidgets('B2 gender other: không chọn sẵn, Lưu khoá tới khi chọn', (t) async { /* … */ });
testWidgets('B3 lưu: gọi save rồi refreshProfile + refreshDay(hôm nay) + refreshCachedHistory', (t) async {
  // DiaryStore giả: ensureHistory 1 khoảng trước; sau Lưu: repo giả nhận getDay(hôm nay) và getHistory(khoảng) thêm 1 lần
});
```

- [ ] **Step 2: Chạy `flutter test test/profile/`**: FAIL.
- [ ] **Step 3: Cài đặt** theo §6.5.1–6.5.3, so với ảnh ở trên. Đăng xuất giữ logic `flushPendingDeletes` hiện có.
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(profile): profile tab, edit name and edit body`

**→ DỪNG** để nhóm chạy app và so với `ca-nhan-01`, `02`, `03`, `04`, `06`, `07`.

---

### Task 8: Ăn chay, dị ứng, đổi mật khẩu trong Cá nhân (native)

**Ảnh cần so:** `ca-nhan-01-nguoi-dung-thuong.png` (khối Ăn uống), `ca-nhan-05-doi-mat-khau.png`.

**Files:**
- Modify: `app/lib/features/profile/profile_screen.dart`, `app/lib/features/profile/change_password_screen.dart`, `app/lib/features/auth/reset_password_screen.dart` (chỉ khi cần tách form dùng chung)
- Create (nếu tách): `app/lib/features/auth/widgets/new_password_fields.dart`
- Test: `app/test/profile/profile_screen_test.dart` (thêm ca), `app/test/profile/change_password_screen_test.dart`

**Interfaces:**
- Consumes: Task 5 (`ProfileRepository.setVegetarian`, `changePassword`), `showAllergenSheet`, `RecipeCatalog.userAllergenIds`/`allergens`, `authErrorMessage`.
- Produces:
  - Switch "Ăn chay": optimistic; lỗi thì trả về giá trị cũ và hiện snackbar `'Chưa lưu được, thử lại'`; thành công thì gọi `refreshProfile()` (chạy nền). Đang ghi thì bỏ qua lần bấm tiếp.
  - Dòng "Dị ứng": giá trị là tên các dị ứng đã chọn nối bằng ", ", hoặc "Chưa chọn"; chạm gọi `showAllergenSheet(context)`.
  - `ChangePasswordScreen({super.key, ProfileRepository? repo})`: 2 ô (≥ 8 ký tự, nhập lại khớp), dùng chung validator với `ResetPasswordScreen`. Thành công thì `pop` và snackbar "Đã đổi mật khẩu". Lỗi thì hiện `authErrorMessage(e)`.

- [ ] **Step 1: Viết test fail**

```dart
testWidgets('V1 bật ăn chay lỗi mạng → trả lại, snackbar', (t) async {
  profileRepo.failOnce['setVegetarian'] = const SocketException('x');
  await pumpProfile(t);
  await t.tap(find.byType(Switch)); await t.pump();
  expect(t.widget<Switch>(find.byType(Switch)).value, isTrue); // optimistic
  await t.pumpAndSettle();
  expect(t.widget<Switch>(find.byType(Switch)).value, isFalse);
  expect(find.text('Chưa lưu được, thử lại'), findsOneWidget);
});
testWidgets('V2 dị ứng: "Chưa chọn" / "Trứng, Hải sản"', (t) async { /* … */ });
testWidgets('W1 đổi mật khẩu: < 8 ký tự hoặc không khớp thì khoá; hợp lệ gọi changePassword', (t) async { /* … */ });
```

- [ ] **Step 2: Chạy `flutter test test/profile/`**: FAIL.
- [ ] **Step 3: Cài đặt** theo §6.5.4.
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(profile): vegetarian switch, allergens and change password`

---

### Task 9: Segment Cộng đồng + chi tiết món cộng đồng (native)

**Ảnh cần so:** `cong-dong-01-co-mon-toan-trang.png`, `cong-dong-02-chua-co-mon.png`, `cong-dong-03-dang-tai.png`, `cong-dong-04-mat-mang.png`, `cong-dong-05-chi-tiet-mon-cong-dong.png`.

**Files:**
- Create: `app/lib/features/community/community_tab.dart`, `community/widgets/contribute_banner.dart`, `community/widgets/community_recipe_card.dart`
- Modify: `app/lib/features/recipes/recipe_search_screen.dart` (`_ModeSegments` 3 đoạn, ẩn hàng ô tìm ở Cộng đồng), `app/lib/features/recipes/recipe.dart` (`Recipe.createdBy`), `app/lib/features/recipes/recipe_repository.dart` (đọc `created_by` trong `fetchDetail`), `app/lib/features/recipes/recipe_detail_screen.dart`, `app/test/helpers/test_app.dart` (tiêm `CommunityRepository` giả)
- Test: `app/test/community/community_tab_test.dart`, `app/test/recipes/recipe_search_screen_test.dart` (thêm ca), `app/test/recipes/recipe_detail_screen_test.dart` (thêm ca)

**Interfaces:**
- Consumes: Task 1 (`CommunityRecipe`), Task 3 (`CommunityFeed`, `communityRepo`), Task 6 (`RecipeListMode.community`, `authorName`), `RecipeCard`, `FavoriteButton`, `RecipeImage`.
- Produces:
  - `CommunityList({super.key, CommunityRepository? repo, DateTime Function()? now})`: tạo `CommunityFeed` ở `initState`.
  - `ContributeBanner({required VoidCallback onContribute, required VoidCallback onMine})`.
  - `CommunityRecipeCard({required CommunityRecipe recipe, required DateTime now, VoidCallback? onTap})`: `RecipeCard` cộng dòng "bởi {authorName} · {relative}"; `String relativeDays(DateTime utc, DateTime nowVn)` → "hôm nay" / "hôm qua" / "n ngày trước" (đặt trong `community_tab.dart`, có test).
  - `Recipe.createdBy (String?)`. `RecipeDetailScreen` hiện chip "Cộng đồng" khi `createdBy != null` (từ `initial` hoặc chi tiết), và dòng "Đóng góp bởi {authorName}" khi có `authorName`.

- [ ] **Step 1: Viết test fail**

```dart
testWidgets('C1 segment Cộng đồng: ẩn ô tìm, có banner và dòng tác giả', (t) async {
  await pumpSearch(t); await t.tap(find.text('Cộng đồng')); await t.pumpAndSettle();
  expect(find.byType(TextField), findsNothing);
  expect(find.text('Chia sẻ công thức của bạn'), findsOneWidget);
  expect(find.textContaining('bởi Lan Anh'), findsOneWidget);
  expect(find.textContaining('@'), findsNothing);
});
testWidgets('C2 cuộn tới cuối tải trang 2', (t) async {
  // 25 món: kéo tới cuối → repo nhận listCommunity(page: 2); có 25 thẻ
});
testWidgets('C3 trống: CTA Đóng góp; mất mạng: Thử lại', (t) async { /* … */ });
testWidgets('C4 kéo để làm mới gọi lại trang 1', (t) async { /* … */ });
testWidgets('C5 chi tiết: mở từ Cộng đồng có "Đóng góp bởi"; mở từ Tìm kiếm chỉ có chip', (t) async { /* … */ });
test('C6 relativeDays', () { /* cùng ngày VN → 'hôm nay'; 23:30 UTC hôm qua (= 06:30 VN hôm nay) → 'hôm nay'; 3 ngày → '3 ngày trước' */ });
```

- [ ] **Step 2: Chạy `flutter test test/community/ test/recipes/`**: FAIL.
- [ ] **Step 3: Cài đặt** theo §6.1. Khi đổi qua lại giữa các segment, từ khoá của Tất cả / Yêu thích giữ nguyên như hiện tại.
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(community): community segment and community recipe detail`

**→ DỪNG** để nhóm chạy app và so với `cong-dong-01…05`.

---

### Task 10: Form đăng món 3 bước + ảnh + đã gửi (native)

**Ảnh cần so:** `form-01-buoc-1-thong-tin.png` → `form-13-thoat-giua-chung.png` (13 ảnh).

**Files:**
- Modify: `app/pubspec.yaml` (thêm `image_picker`, phiên bản ổn định mới nhất tương thích Flutter 3.47), `app/lib/features/community/submit_recipe_screen.dart`
- Create: `community/submit_recipe_controller.dart`, `community/submitted_screen.dart`, `community/widgets/stepper_header.dart`, `recipe_image_picker.dart`, `ingredient_draft_row.dart`, `draft_nutrition_card.dart`, `instruction_step_editor.dart`, `ingredient_search_sheet.dart`, `amount_sheet.dart`, `status_chip.dart`
- Test: `app/test/community/submit_recipe_controller_test.dart`, `app/test/community/submit_recipe_screen_test.dart`

**Interfaces:**
- Consumes: Task 1–3, `FoodSearchRepository.searchIngredients`, `FoodRow`, `showAppSheet`, `MyRecipesStore`.
- Produces:
  - `typedef PickImage = Future<PickedImage?> Function(ImageSource source);` với `PickedImage({required String name, required Uint8List bytes, String? mimeType})`. Bản thật dùng `ImagePicker().pickImage(source:, maxWidth: 1600, imageQuality: 85)`.
  - **`SubmitRecipeController extends ChangeNotifier`**:
    - Constructor: `SubmitRecipeController({required CommunityRepository repo, required MyRecipesStore store, String? editId})`.
    - Getter: `RecipeDraft draft`, `int step` (0–2), `Map<String, String> errors`, `bool dirty`, `SubmitPhase phase`.
    - `enum SubmitPhase { editing, loading, loadFailed, uploading, submitting, checking, done }`; `SubmitResult? result`; `String? imageError`; `CommunityFailure? lastFailure`.
    - `Future<void> load()`: khi sửa, gọi `loadDraft`.
    - Sửa nháp: `void update(RecipeDraft Function(RecipeDraft) f)` (xoá lỗi của trường vừa đổi).
    - `bool goTo(int step)`: khi tạo mới, đi tới chỉ được nếu các bước ở giữa không lỗi; đi lùi luôn được; khi sửa thì luôn được.
    - Ảnh: `Future<void> setImage(PickedImage img)` (kiểm `checkImage` rồi upload), `void removeImage()`.
    - Nguyên liệu: `void addOrUpdateIngredient(DraftIngredient i, {int? index})`, `void removeIngredient(int i)`.
    - Bước: `void addStep()`, `void removeStep(int i)`, `void reorderSteps(int from, int to)`.
    - `Future<void> submit()`: theo §6.2.6 và §6.2.5.
  - `SubmitRecipeScreen({super.key, String? editId, SubmitRecipeController Function()? create, PickImage? pickImage, FoodSearchRepository? search})`.
  - `SubmittedScreen({required SubmitResult result, required String title})`.
  - `StatusChip({required StatusKind kind})` với `enum StatusKind { pending, approved, rejected, disabled }` (dùng lại ở Task 11, 14).

- [ ] **Step 1: Viết test fail**

```dart
test('S1 goTo: tạo mới không nhảy qua bước lỗi; sửa thì nhảy tự do', () async { /* … */ });
test('S2 ảnh > 5 MB: imageError, không gọi upload, draft.imageUrl null', () async {
  await c.setImage(PickedImage(name: 'a.jpg', bytes: Uint8List(kMaxImageBytes + 1)));
  expect(c.imageError, 'Ảnh lớn hơn 5 MB'); expect(repo.uploadCalls, 0); expect(c.draft.imageUrl, isNull);
});
test('S3 upload lỗi: imageError, không có URL', () async { /* … */ });
test('S4 đổi ảnh xoá ảnh cũ vừa upload; ảnh của món đang sửa không xoá', () async { /* … */ });
test('S5 VALIDATION_ERROR hint=servings → step 0, errors[servings]', () async { /* … */ });
test('S6 bấm 2 lần chỉ 1 request', () async {
  repo.submitGate = Completer();
  unawaited(c.submit()); unawaited(c.submit());
  expect(repo.submitCalls.length, 1);
});
test('S7 lỗi mạng khi tạo mới, có id mới cùng tên → done (không gửi lại)', () async {
  store.items = [old]; repo.failOnce['submit'] = const SocketException('x');
  repo.mineAfter = [newSameTitle, old];
  await c.submit();
  expect(c.phase, SubmitPhase.done); expect(repo.submitCalls.length, 1);
});
test('S8 lỗi mạng, chỉ có món cũ trùng tên → editing + lỗi "Chưa gửi được…"', () async { /* … */ });
test('S9 INGREDIENT_NOT_FOUND: kiểm lại, đánh dấu dòng, về bước 2, khoá gửi', () async {
  repo.failOnce['submit'] = IngredientUnavailable(); repo.active = {'a'};
  await c.submit();
  expect(c.step, 1); expect(c.draft.ingredients.where((i) => i.unavailable).map((i) => i.ingredientId), ['b']);
  expect(canSubmit(c.draft), isFalse);
});
test('S10 RATE_LIMITED giữ nháp', () async { /* lastFailure is RateLimited; draft không đổi */ });
test('S11 thành công: store.upsert, result là số server', () async { /* result.kcal == 285 */ });
testWidgets('W1 sửa món bị từ chối: banner lý do ở bước 1; dòng ngừng dùng có "Thay"', (t) async { /* … */ });
testWidgets('W2 back khi có thay đổi → "Bỏ công thức đang soạn?"', (t) async { /* … */ });
testWidgets('W3 sheet nhập lượng: đổi g/ml, chip 50/100/200/500', (t) async { /* … */ });
testWidgets('W4 thẻ tạm tính đổi ngay khi sửa lượng', (t) async { /* … */ });
testWidgets('W5 nút icon có Semantics (ensureSemantics)', (t) async { /* xoá nguyên liệu, xoá bước, kéo bước */ });
```

- [ ] **Step 2: Chạy `flutter test test/community/`**: FAIL.
- [ ] **Step 3: `flutter pub add image_picker`**, rồi cài đặt theo §6.2. Ở Android không cần xin quyền (Photo Picker); chụp ảnh cần `<uses-feature android:name="android.hardware.camera" android:required="false"/>` trong manifest nếu plugin yêu cầu.
- [ ] **Ghi chú (sau Task 1–5):** `RecipeDraft.copyWith` không đặt lại được giá trị nullable về null. Thêm cách xoá rõ ràng: `RecipeDraft withoutImage()` (xoá `imageUrl`) và tương tự cho trường nullable khác cần xoá (vd. `category`), hoặc đổi `copyWith` sang sentinel. Có test cho `removeImage()` → `draft.imageUrl == null`. `FakeCommunityRepository.submitCalls`, `deleteCalls`, `deleteImageCalls` là danh sách: test dùng `.length`.
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(community): submit recipe form with image upload`

**→ DỪNG** để nhóm chạy app và so với `form-01…13`.

---

### Task 11: Món của tôi + sửa / gửi lại + xoá (native)

**Ảnh cần so:** `mon-cua-toi-01-co-mon.png`, `mon-cua-toi-02-chua-co-mon.png`, `mon-cua-toi-03-xac-nhan-xoa.png`, `mon-cua-toi-04-dang-tai.png`.

**Files:**
- Modify: `app/lib/features/community/my_recipes_screen.dart`
- Create: `community/widgets/my_recipe_tile.dart`
- Test: `app/test/community/my_recipes_screen_test.dart`

**Interfaces:**
- Consumes: Task 3 (`MyRecipesStore`), Task 10 (`StatusChip`).
- Produces: `MyRecipesScreen({super.key, DateTime Function()? now})`; `MyRecipeTile({required MyRecipe recipe, VoidCallback? onEdit, VoidCallback? onDelete, VoidCallback? onOpen})`.

- [ ] **Step 1: Viết test fail**

```dart
testWidgets('M1 bị từ chối: lý do 2 dòng, Xoá + "Sửa và gửi lại"', (t) async { /* … */ });
testWidgets('M2 đã duyệt: không có Sửa / Xoá, chạm mở /recipes/:id, có ghi chú cuối', (t) async {
  expect(find.text('Sửa'), findsNothing);
  expect(find.textContaining('Món đã duyệt không sửa hay xoá được'), findsOneWidget);
});
testWidgets('M3 chip lọc có số đếm', (t) async { /* 'Chờ duyệt (1)' → chỉ còn món chờ */ });
testWidgets('M4 xoá: hộp thoại có "Xoá không trả lại lượt gửi trong ngày", xác nhận thì mất dòng', (t) async { /* … */ });
testWidgets('M5 xoá gặp RECIPE_LOCKED: snackbar "Món vừa được duyệt nên không xoá được"', (t) async { /* … */ });
testWidgets('M6 trống: "Đóng góp món đầu tiên" → /community/new', (t) async { /* … */ });
```

- [ ] **Step 2: Chạy `flutter test test/community/my_recipes_screen_test.dart`**: FAIL.
- [ ] **Step 3: Cài đặt** theo §6.3. Ngày hiện "dd/MM" theo giờ VN.
- [ ] **Ghi chú (sau Task 1–5):** `MyRecipesStore.refresh()` lỗi khi đã có danh sách thì giữ danh sách cũ: `status` vẫn `ready`, thêm cờ `bool refreshFailed` (xoá khi lần tải sau thành công). Màn hiện snackbar "Không tải lại được. Thử lại sau"; chỉ hiện khung lỗi `mon-cua-toi-04` khi chưa có dữ liệu. Thêm test cho store (refresh lỗi sau ready → items giữ, `refreshFailed` true) và cho màn (snackbar, danh sách vẫn hiện).
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(community): my recipes screen with edit, resubmit and delete`

**→ DỪNG** để nhóm chạy app và so với `mon-cua-toi-01…04`.

---

### Task 12: Admin – hàng chờ, chi tiết, từ chối, duyệt, `RECIPE_CHANGED` (native)

**Ảnh cần so:** `admin-01-hang-cho-co-mon.png` → `admin-08-ban-da-doi.png`, **trừ khối AI** ở `admin-03` (khối AI làm ở Task 13; ở task này để chỗ trống bằng `SizedBox.shrink()`).

**Files:**
- Modify: `app/lib/features/admin/admin_screen.dart`, `app/lib/features/admin/review_detail_screen.dart`
- Create: `admin/review_queue.dart` (ChangeNotifier hàng chờ), `admin/widgets/review_queue_card.dart`, `admin/widgets/reject_sheet.dart`
- Test: `app/test/admin/review_queue_test.dart`, `app/test/admin/review_detail_screen_test.dart`, `app/test/admin/reject_sheet_test.dart`

**Interfaces:**
- Consumes: Task 1, 4 (`AdminRepository`, `AdminGate.markNotAdmin`), `RecipeScope` (`refresh`, `allergens`).
- Produces:
  - `ReviewQueue extends ChangeNotifier`: `ReviewQueue({required AdminRepository repo})`; `items`, `totalCount`, `status`, `loadFirst()`, `loadMore()`, `refresh()`, `void remove(String id)` (giảm `totalCount`), `void replace(PendingRecipe p)`. Tạo ở state của `AdminScreen`.
  - Chi tiết trả kết quả về hàng chờ bằng `context.pop(ReviewOutcome)`. `sealed class ReviewOutcome`: `Reviewed(String id, bool approved)` → `remove` + snackbar; `Gone(String id)` → `remove`; `Updated(PendingRecipe p)` → `replace` (dùng khi `RECIPE_CHANGED` đã đọc bản mới, và ở Task 13 khi có kết quả AI). Back thường (null) thì hàng chờ không đổi.
  - `const kRejectReasons = ['Không phải món ăn', 'Khối lượng nguyên liệu chưa hợp lý', 'Thiếu hoặc sai bước nấu', 'Ảnh không phù hợp', 'Trùng món đã có'];`
  - `String appendReason(String current, String chip)`: ô trống → `chip`; có chữ → `'${current.trimRight()}; $chip'`.
  - `Future<String?> showRejectSheet(BuildContext context)`: trả lý do đã `trim`, hoặc null nếu huỷ.
  - `ReviewDetailScreen({super.key, required String id, PendingRecipe? initial, AdminRepository? repo})`.

- [ ] **Step 1: Viết test fail**

```dart
test('Q1 remove giảm totalCount; replace thay đúng dòng', () { /* … */ });
test('Q2 appendReason', () {
  expect(appendReason('', 'Ảnh không phù hợp'), 'Ảnh không phù hợp');
  expect(appendReason('Sai ', 'Trùng món đã có'), 'Sai; Trùng món đã có');
});
testWidgets('R1 sheet từ chối: < 5 ký tự thì khoá; chip ghép vào ô; bộ đếm', (t) async {
  await t.enterText(find.byType(TextField), 'abcd'); await t.pump();
  expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Từ chối món')).onPressed, isNull);
  await t.tap(find.text('Không phải món ăn')); await t.pump();
  expect(find.text('abcd; Không phải món ăn'), findsOneWidget);
});
testWidgets('R2 hàng chờ: chip "Gửi lại" và "AI: 2 cảnh báo"; trống', (t) async { /* … */ });
testWidgets('R3 duyệt: hộp thoại xác nhận → review(approve: true, submittedAtRaw nguyên văn, reason: null) → pop Reviewed → snackbar, món mất khỏi hàng chờ, catalog.refresh được gọi', (t) async { /* … */ });
testWidgets('R4 RECIPE_CHANGED: banner, đọc lại chi tiết, lần Duyệt sau gửi submitted_at mới', (t) async {
  admin.failOnce['review'] = RecipeChanged();
  admin.details['r1'] = detailWithSubmittedAt('2026-12-01T05:00:00.5+00:00');
  // bấm Duyệt → xác nhận → thấy 'Người dùng vừa gửi bản mới. Đang tải lại…' → bấm Duyệt lại
  expect(admin.reviewCalls.last.submittedAtRaw, '2026-12-01T05:00:00.5+00:00');
});
testWidgets('R5 RECIPE_NOT_PENDING: snackbar "Món đã được xử lý", pop Gone', (t) async { /* … */ });
testWidgets('R6 FORBIDDEN → gate.markNotAdmin', (t) async { /* … */ });
testWidgets('R7 có reject_reason thì hiện khối "Lý do lần trước"; deep link không có initial thì ẩn tác giả', (t) async { /* … */ });
```

- [ ] **Step 2: Chạy `flutter test test/admin/`**: FAIL.
- [ ] **Step 3: Cài đặt** theo §6.4.1–6.4.2. Duyệt thành công thì gọi `RecipeScope.of(context).refresh()` (không await).
- [ ] **Ghi chú (sau Task 1–5):** bấm Duyệt thì gọi `review(..., approve: true, reason: null)`, không gửi lý do. Test R3 kiểm `reviewCalls.last.reason == null`.
- [ ] **Ghi chú (khi làm Task 12):** `submitted_at` gửi nguyên chuỗi gốc của bản đang xem (`ReviewDetail.submittedAtRaw`, không parse rồi format lại); sau `RECIPE_CHANGED` dùng chuỗi của bản vừa đọc lại. Duyệt xong: `catalog.refresh()` chạy nền, bỏ món khỏi hàng chờ tại chỗ, cập nhật `AdminGate.pendingCount` (`setPendingCount`), và nếu món có trong `MyRecipesStore` (món của chính admin) thì `refresh()` store đó. Hộp thoại Duyệt dùng `showAppDialog`. Bỏ món tại chỗ làm trang sau trên server dịch lên: `ReviewQueue.loadMore` tải trang chứa vị trí kế tiếp (có thể tải lại trang cũ) và bỏ món trùng.
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(admin): review queue, review detail, approve and reject`

**→ DỪNG** để nhóm chạy app và so với `admin-01…08` (trừ khối AI).

---

### Task 13: Admin – AI chấm sẵn (native)

**Ảnh cần so:** khối AI ở `admin-03-chi-tiet-cho-duyet-toan-trang.png`, `admin-04-ai-dang-cham.png`, `admin-05-ai-loi.png`.

**Files:**
- Create: `app/lib/features/admin/widgets/ai_review_panel.dart`
- Modify: `app/lib/features/admin/review_detail_screen.dart`
- Test: `app/test/admin/ai_review_panel_test.dart`

**Interfaces:**
- Consumes: Task 1 (`AiReview`), Task 4 (`AdminRepository.aiReview`, `mapAiError`), `categoryLabel`.
- Produces:
  - `enum AiPanelState { idle, loading, done, failed }`.
  - `AiReviewPanel({required AiPanelState state, AiReview? review, required String submittedCategory, required VoidCallback onRequest})`: dạng trình bày, không tự gọi mạng.
  - Chi tiết giữ trạng thái panel. Đã có `ai_review` thì mở ở `done`, kèm nút "Chấm lại". Có kết quả AI mới mà admin quay lại không duyệt thì `pop(Updated(initial.copyWith(aiReview: …)))` để chip "AI: n cảnh báo" ở hàng chờ đổi theo. `RECIPE_CHANGED` thì đưa panel về `idle`.

- [ ] **Step 1: Viết test fail**

```dart
testWidgets('A1 ai_review null → "AI đang bận, vui lòng duyệt thủ công", nút Duyệt vẫn bật', (t) async { /* … */ });
testWidgets('A2 done: "Là món ăn 97 %", danh mục gợi ý chỉ khi matches_submitted false, 5 nấc, cảnh báo, "Chỉ để tham khảo"', (t) async { /* … */ });
testWidgets('A3 loading có vòng quay (dùng pump, không pumpAndSettle)', (t) async { /* … */ });
testWidgets('A4 409 → xử lý như RECIPE_NOT_PENDING', (t) async { /* … */ });
```

- [ ] **Step 2: Chạy `flutter test test/admin/ai_review_panel_test.dart`**: FAIL.
- [ ] **Step 3: Cài đặt** theo §6.4.3.
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(admin): ai review assist panel`

---

### Task 14: Admin – danh sách + form nguyên liệu, bật / tắt / xoá (native)

**Ảnh cần so:** `admin-09-nguyen-lieu.png`, `admin-10-form-nguyen-lieu-co-loi.png`, `admin-11-xac-nhan-xoa-nguyen-lieu.png`, `admin-12-ket-qua-xoa-da-tat.png`.

**Files:**
- Create: `admin/ingredient_list.dart`, `admin/widgets/admin_ingredient_row.dart`
- Modify: `app/lib/features/admin/admin_screen.dart` (segment Nguyên liệu), `app/lib/features/admin/ingredient_form_screen.dart`
- Test: `app/test/admin/ingredient_list_test.dart`, `app/test/admin/ingredient_form_screen_test.dart`

**Interfaces:**
- Consumes: Task 1, 2 (`validateIngredientForm`, `macroSum`), 4, 10 (`StatusChip`), `removeDiacritics`, `RecipeScope.allergens`.
- Produces:
  - `List<AdminIngredient> filterIngredients(List<AdminIngredient> all, {required String query, required bool active})`: so khớp không dấu, không phân biệt hoa thường, theo `nameVi`, `nameEn` và `code`.
  - `IngredientList({super.key, AdminRepository? repo})`: switch optimistic qua `setActive`, lỗi thì trả lại và hiện snackbar.
  - `IngredientFormScreen({super.key, String? id, AdminRepository? repo})`: lưu xong thì pop và trả `true` để danh sách tải lại.

- [ ] **Step 1: Viết test fail**

```dart
test('L1 filterIngredients: không dấu, theo mã', () {
  expect(filterIngredients(all, query: 'dau phu', active: true).map((i) => i.nameVi), ['Đậu phụ']);
  expect(filterIngredients(all, query: 'A00012', active: false), hasLength(1));
});
testWidgets('L2 switch lỗi → trả lại + snackbar', (t) async { /* … */ });
testWidgets('L3 form: tổng macro > 100 hiện lỗi ở dòng tổng, chặn gửi', (t) async {
  expect(find.textContaining('= 101 / 100 g'), findsOneWidget);
});
testWidgets('L4 lỗi server hint=name_vi hiện dưới ô Tên', (t) async { /* … */ });
testWidgets('L5 xoá nguyên liệu đã dùng → deactivated → "Nguyên liệu đang được dùng nên đã chuyển sang tắt"', (t) async { /* … */ });
testWidgets('L6 xoá chưa dùng → "Đã xoá", về danh sách', (t) async { /* … */ });
testWidgets('L7 dropdown nhóm không có nhóm 15', (t) async { /* … */ });
```

- [ ] **Step 2: Chạy `flutter test test/admin/`**: FAIL.
- [ ] **Step 3: Cài đặt** theo §6.4.4.
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch.
- [ ] **Step 5: Commit**: `feat(admin): ingredient list and form with toggle and delete`

**→ DỪNG** để nhóm chạy app và so với `admin-09…12`.

---

### Task 15: Ẩn tủ lạnh (G8); kiểm CI (G10) (native)

**Files:**
- Modify: `app/lib/features/recipes/recipe_search_screen.dart` (bỏ chip "Từ tủ lạnh"), `app/lib/features/recipes/widgets/filter_sheet.dart` (bỏ mục "Nguyên liệu trong tủ lạnh"), `app/lib/features/recipes/recipe_search_controller.dart` (xoá `fridge`, `toggleFridge`)
- Test: `app/test/recipes/recipe_search_controller_test.dart`, `app/test/recipes/recipe_search_screen_test.dart`, `app/test/recipes/recipe_sheets_test.dart` (sửa ca liên quan)

- [ ] **Step 1: Viết test fail**: `expect(find.text('Từ tủ lạnh'), findsNothing)` ở tab Món ăn, `expect(find.textContaining('tủ lạnh'), findsNothing)` trong sheet Lọc. Xoá các test cũ đang dùng `fridge`/`toggleFridge`.
- [ ] **Step 2: Chạy `flutter test test/recipes/`**: FAIL.
- [ ] **Step 3: Xoá code** theo §6.6.
- [ ] **Step 4: Chạy `flutter test`**: PASS. `flutter analyze` sạch. `grep -rn "fridge" app/lib` không ra gì.
- [ ] **Step 5: Commit**: `chore(recipes): hide fridge filter`
- [ ] **Step 6: CI**: người dùng tự kiểm GitHub Actions. Nếu job `app-security-lint` của `security-audit.yml` còn đỏ thì sửa trong 1 commit `chore(ci): …`, cho người dùng xem diff trước khi commit, không thêm comment giải thích vào workflow.

---

## Kết thúc nhánh: kiểm thử thủ công và review

**Files:**
- Modify: `CLAUDE.md`: thêm vào mục "Kiến trúc app" một dòng về `MyRecipesStore`/`MyRecipesScope` và `AdminGate`/`AdminScope` (gốc app, cạnh `DiaryStore`; `AdminGate` là `Listenable` của router cho guard `/admin…`), và ghi rằng `RecipeCatalog.profile` là nguồn hồ sơ duy nhất (`refreshProfile`).

- [ ] **Step 1:** `flutter analyze` sạch; `flutter test` toàn bộ PASS. Ghi lại số test (Sprint 6: 548).
- [ ] **Step 2:** Kiểm bằng grep, các lệnh dưới đều không được ra kết quả nào:
  - `grep -rn "supabase\." app/lib/features/community/*_screen.dart app/lib/features/community/widgets app/lib/features/admin/*_screen.dart app/lib/features/admin/widgets app/lib/features/profile/*_screen.dart app/lib/features/profile/widgets`
  - `grep -rn "Color(0x" app/lib/features/community app/lib/features/admin app/lib/features/profile`
  - `grep -rn "toLocal()" app/lib`

  Thêm một lần kiểm: `git diff --stat main -- supabase/` phải rỗng.
- [ ] **Step 3:** Back-end (Minh Anh, 1 lần trên production): `node supabase/scripts/test_community_admin_e2e.mjs`.
- [ ] **Step 4:** Chạy app trên máy ảo với 2 tài khoản thật (U thường, A admin; `flutter run --dart-define-from-file=env.json`), đi hết checklist §10 (mục 1–15). Lỗi tìm được thì sửa, kèm test, mỗi lỗi một commit `fix(community|admin|profile): …`.
- [ ] **Step 5: Commit**: `docs: note community and admin stores in CLAUDE.md`
- [ ] **Step 6:** Review toàn nhánh (`/code-review` hoặc reviewer subagent), sửa, rồi mở PR → `main` (nội dung PR không có `Co-Authored-By`). Minh Anh duyệt. Sau đó viết `sprint7-tong-ket.md`.
