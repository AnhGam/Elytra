# Sprint 7: Cộng đồng, Admin, Cá nhân – Thiết kế triển khai

Ngày: 02/12/2026 · Nhánh `feat/community-admin-profile-ui` (tách từ `main` @ `15b7a90`, đã có commit thiết kế `docs/design/sprint7/`).
Thiết kế: `docs/design/sprint7/README.md` (node Figma, component, quy ước) và `docs/design/sprint7/screens/*.png` (41 khung + `components.png`).
API: `docs/api-contract.md` mục 5 (bảng, Storage), 6 (cộng đồng), 7 (admin). Thiết kế và cách test back-end: `docs/week11-12/README.md`.
Phân tích gốc: `sprint7-ke-hoach-cong-dong-admin-ca-nhan.md` (project "Đồ án 1"), mục 1–8.

## 1. Mục đích

Back-end cộng đồng và admin đã chạy trên production từ 12/11, nhưng app chưa gọi RPC nào trong số đó. Tab Cá nhân hiện mới có tên và nút Đăng xuất. Sprint 7 làm ba việc:

- **Cộng đồng**: người dùng đăng công thức (chọn nguyên liệu, nhập lượng; hệ thống tự tính dinh dưỡng và dị ứng), theo dõi trạng thái duyệt, sửa và gửi lại món bị từ chối, xem món cộng đồng đã duyệt trong tab Món ăn.
- **Admin**: duyệt hoặc từ chối món kèm lý do, nhờ AI chấm sẵn để tham khảo, quản lý nguyên liệu.
- **Cá nhân**: làm đủ phần "quản lý hồ sơ cá nhân" của đề cương (G1). Gồm sửa thể trạng và tính lại mục tiêu, sửa tên, bật ăn chay, sửa dị ứng, đổi mật khẩu, và lối vào Món của tôi / Quản trị.

Mọi con số dinh dưỡng chính thức do DB tính. App chỉ tạm tính trong form để người dùng thấy ngay, và ghi rõ là số tạm tính.

## 2. Mục tiêu / Không làm / Thất bại nếu

**Mục tiêu**
- Segmented **Tất cả | Cộng đồng | Yêu thích (n)** ở tab Món ăn, khớp `cong-dong-01…05`.
- Form đăng / sửa món 3 bước trên root navigator (`/community/new`, `/community/:id/edit`), khớp `form-01…13`.
- Món của tôi (`/my-recipes`), khớp `mon-cua-toi-01…04`.
- Admin (`/admin`, `/admin/review/:id`, `/admin/ingredients/new`, `/admin/ingredients/:id`), khớp `admin-01…12`.
- Tab Cá nhân làm lại, cùng `/profile/body` và `/profile/password`, khớp `ca-nhan-01…07`.
- Ẩn tính năng "tủ lạnh" ở tab Món ăn (G8). Kiểm CI Flutter (G10).
- Unit test cho logic thuần, map lỗi, store; widget test cho các màn chính; checklist 2 tài khoản trên production (§10).

**Không làm**
- Sửa `supabase/`. Nhờ back-end sửa `search_recipes` để trả tác giả.
- Bình luận / đánh giá món, theo dõi tác giả, thông báo đẩy khi món được duyệt.
- Sửa món đã duyệt, admin sửa nội dung món (back-end đã chốt không cho).
- Lưu nháp bền (nháp chỉ giữ trong bộ nhớ khi app còn chạy). Xem nhật ký thao tác admin (P2, chỉ làm nếu dư thời gian).
- Xoá tài khoản (G11). Theo dõi cân nặng, huy hiệu, chuỗi ngày (G12).
- 4 trường lộ trình của onboarding trong màn sửa thể trạng (G9: chưa có cột; giữ nguyên onboarding).
- Gọi Figma MCP (hết lượt gói Starter). Số đo lấy từ `screens/` hoặc `fig-inspect` trên `Elytra.fig` local.

**Thất bại nếu** (kể cả khi chạy được)
- Bấm "Gửi duyệt" 2 lần, hoặc thử lại sau lỗi mạng, mà tạo 2 món và mất 2 lượt trong ngày.
- Số dinh dưỡng ở màn "Đã gửi!" hoặc Món của tôi lấy từ số tạm tính của app thay vì số server trả về.
- Mở lại món để sửa mà lượng hoặc đơn vị bị đổi (vd. 200 ml thành 200 g), hoặc nguyên liệu đã bị tắt lặng lẽ biến mất.
- Lỗi theo trường của server hiện ở chỗ chung, không nhảy tới bước và ô sai.
- User thường thấy dòng Quản trị, hoặc mở được màn admin bằng deep link.
- Duyệt nhầm bản cũ khi user vừa gửi bản mới (không gửi `submitted_at` của bản đang xem).
- Lưu thể trạng xong mà Dashboard vẫn hiện mục tiêu cũ, hoặc biểu đồ các ngày trước bị đổi theo mục tiêu mới.
- Món cộng đồng hiện email tác giả ở bất kỳ đâu.
- Dùng ảnh minh hoạ trong Figma làm asset ảnh món.

## 3. Ràng buộc

- Giữ quy ước `CLAUDE.md` và Global Constraints của plan Sprint 6. Commit và PR không có dòng `Co-Authored-By`.
- **Thêm đúng 1 package: `image_picker`** (ở Task 10). Bộ chọn ảnh của Android 13+ không cần xin quyền.
- Màu chỉ dùng `AppColors`, không thêm token (README Sprint 7: Figma dùng đúng 33 token sẵn có). Font Be Vietnam Pro.
- Số kiểu Việt Nam qua `NumberFormat(..., 'vi')`. "Bây giờ" lấy từ `vnNow()`, ngày dạng chuỗi qua `isoDate()`. Mốc giờ UTC từ DB (`submitted_at`, `reviewed_at`) đổi sang giờ VN bằng `+7h`, không gọi `toLocal()`.
- Ảnh món luôn lấy từ `image_url`. Null hoặc lỗi tải thì dùng `RecipeImage` (placeholder của `RecipeCard`).
- Vùng chạm ≥ 48. Skeleton là khối tĩnh. Các màn mới không dùng `CircularProgressIndicator`, trừ chỗ thiết kế vẽ rõ vòng quay ("Đang tải thêm…" ở `cong-dong-01`, `form-08`, `admin-04`). Test phải tắt được animation để `pumpAndSettle` không treo.
- Widget test không dùng `buildAppTheme()` và không chạm `supabase` toàn cục: mọi repository có interface và bản giả.
- Bật `ensureSemantics()` trong test cho các nút icon mới (bài học nút tim ở Sprint 6).
- Mọi store mới nhận `userIdChanges` (giống `RecipeCatalog`, `DiaryStore`, `FavoritesStore` trong `main.dart`) và tự xoá khi đăng xuất hoặc đổi tài khoản.

## 4. Kết quả kiểm trong code (02/12)

| Điểm kiểm | Kết quả | Hệ quả |
|---|---|---|
| `recipe_ingredients` có lưu đơn vị gốc không | Có. `submit_recipe` ghi `amount` và `unit` (`g`/`ml`) đúng như người dùng nhập; `amount_g` là số gam đã đổi theo tỷ trọng | Form sửa món hiện lại **đúng lượng và đơn vị gốc** |
| Nguyên liệu bị tắt sau khi gửi món | `submit_recipe` chỉ trả `INGREDIENT_NOT_FOUND`, `hint = 'ingredients'`, không có vị trí. RLS `ingredients` chỉ cho user thường đọc dòng `is_active = true` | Phải tự phát hiện ở app (§6.2.5) |
| Segmented tab Món ăn | `enum RecipeListMode { all, favorites }`; `_ModeSegments` 2 đoạn trong `recipe_search_screen.dart`; đường Tất cả / Yêu thích tách bằng `_isFav` | Thêm `community` vào enum, `_ModeSegments` thành 3 đoạn, thân Cộng đồng là widget riêng (§6.1). Đường cũ giữ nguyên |
| Tab Cá nhân | `profile_screen.dart` 98 dòng: tên (hoặc email) + Đăng xuất | Viết lại |
| Hồ sơ trong `RecipeCatalog` | `fetchProfile` chỉ select `target_*`, `full_name`. Không có giới tính, tuổi, chiều cao, cân nặng, vận động, mục tiêu, `dietary_preference` | Mở rộng `UserNutritionProfile` (§5.1) |
| Làm mới sau khi sửa thể trạng | `RecipeCatalog.refresh()`, `DiaryStore.refreshDay(date)`, `refreshHistory(from, to)` đã có. `days[].target_kcal` của ngày cũ là mục tiêu lúc ghi; `target_kcal` ở ngoài là mục tiêu hiện tại | Lưu xong: `catalog.refresh()` + `diary.refreshDay(today)` + `refreshHistory` cho mọi khoảng đang cache |
| Chi tiết món biết món cộng đồng | `fetchDetail` select `*` từ `recipes`, có cột `created_by` | Chip "Cộng đồng" hiện khi `created_by != null`, cả khi mở từ Tìm kiếm |
| `FoodHit` (sheet tìm nguyên liệu) | Có `per100` nhưng chưa đọc `density_g_per_ml` (dù `search_ingredients` có trả) | Đọc thêm tỷ trọng để tạm tính khi nhập `ml` |
| "Tủ lạnh" | Dòng "Ưu tiên món dùng nhiều nguyên liệu bạn đang có · Sắp có" trong `filter_sheet.dart`, **và** chip nhanh "Từ tủ lạnh" trong `recipe_search_screen.dart`; biến `fridge` chỉ là trạng thái UI | Ẩn cả hai, xoá `fridge` + `toggleFridge` (§6.6) |
| CI Flutter (G10) | `security-audit.yml` ghim Flutter 3.47.7 stable. Máy local 3.47.7: `flutter analyze` sạch | Task 15 chỉ kiểm lại; còn đỏ trên GitHub thì sửa trong 1 commit `chore(ci)` |

## 5. Phương án đã cân nhắc

### 5.1 Nguồn dữ liệu hồ sơ cho tab Cá nhân

| Phương án | Ưu | Nhược |
|---|---|---|
| **A. Mở rộng `RecipeCatalog.profile`.** `fetchProfile` select thêm `gender, age, height_cm, weight_kg, activity_level, goal, bmi, dietary_preference`; `UserNutritionProfile` thêm các trường này | Một nguồn sự thật. Dashboard, lời chào, tab Cá nhân và Chat cùng đọc một chỗ. Lưu xong chỉ cần `catalog.refresh()` | Catalog tải cả danh sách món, nên lỗi tải món cũng làm tab Cá nhân hiện lỗi |
| B. `ProfileStore` riêng chỉ đọc `profiles` | Tab Cá nhân không phụ thuộc danh sách món | Hai bản sao hồ sơ; sửa tên hoặc thể trạng phải làm mới cả hai, dễ lệch |

**Chọn A** (đúng nguyên tắc "một nguồn sự thật" đã chốt). Để giảm nhược điểm: thêm `RecipeCatalog.refreshProfile()` chỉ tải lại `profiles` (dùng sau khi sửa tên, ăn chay, thể trạng). Lỗi tải ở tab Cá nhân hiện khung `ca-nhan-07` với nút Thử lại gọi `catalog.refresh()`.

### 5.2 Guard admin

`go_router` `redirect` là hàm đồng bộ, còn `is_admin()` là RPC.

| Phương án | Ưu | Nhược |
|---|---|---|
| **A. `AdminGate` (ChangeNotifier) truyền vào `buildRouter` như `AuthNotifier`.** Trạng thái `unknown / admin / notAdmin`. `redirect`: `notAdmin` + đường `/admin…` → `/profile`. `unknown` thì cho qua, màn admin hiện skeleton, chờ gate trả lời rồi `go('/profile')` nếu không phải admin | Deep link đúng cả khi gate chưa tải. Router chạy lại khi gate đổi (dùng `Listenable.merge`) | Thêm 1 listenable vào router |
| B. Chỉ kiểm trong `AdminScreen` | Không đụng router | Mỗi màn con (`/admin/review/:id`, form nguyên liệu) phải tự kiểm, dễ sót |

**Chọn A.** Gate gọi `is_admin` khi có phiên, cache lại, xoá khi đăng xuất. Bất kỳ RPC admin nào trả `FORBIDDEN` thì gọi `adminGate.markNotAdmin()`, router tự đưa về `/profile`.

### 5.3 Mở tab Món ăn ở một segment cụ thể

Tab Cá nhân ("Món yêu thích") và màn "Đã gửi!" ("Về Cộng đồng") cần mở tab Món ăn ở đúng segment.

**Chọn:** `context.go('/recipes?view=favorites|community')`. Builder của `/recipes` đọc `state.uri.queryParameters['view']` và truyền `requestedMode` cho `RecipeSearchScreen`; `didUpdateWidget` đổi mode khi giá trị mới khác. Không thêm store. (Phương án khác: `ValueNotifier` giống `DiaryStore.requestDiaryView`. Cách này cũng chạy được nhưng tốn thêm một đối tượng toàn cục cho một việc nhỏ.)

## 6. Thiết kế theo khu

### 6.1 Cộng đồng (tab Món ăn) – Task 9 · `cong-dong-*.png`

- `RecipeListMode { all, community, favorites }`. `_ModeSegments` 3 đoạn: "Tất cả", "Cộng đồng" (icon `people`, nền chọn `primaryContainer`), "Yêu thích (n)" (giữ như Sprint 6).
- Segment Cộng đồng **ẩn cả hàng ô tìm + nút lọc và hai hàng chip** (giống `cong-dong-01`). Chuyển segment giữ nguyên từ khoá của Tất cả / Yêu thích như hiện tại.
- Thân là `CommunityList` (widget riêng, file `features/community/community_tab.dart`):
  - Đầu danh sách: `ContributeBanner` ("Chia sẻ công thức của bạn", nút "Đóng góp" → `/community/new`, nút "Món của tôi" → `/my-recipes`). Khách chưa đăng nhập không vào được tab Món ăn nên không cần xử lý.
  - Tiêu đề "Mới duyệt gần đây", sau đó là `CommunityRecipeCard`: `RecipeCard` cộng thêm dòng tác giả (avatar chữ cái đầu + "bởi {author_name} · {n ngày trước}"). Có tim (`FavoriteButton`). RPC sắp theo lúc duyệt nhưng không trả `reviewed_at`, nên "n ngày trước" tính từ `submitted_at` (ngày đăng). Không nhờ back-end thêm cột.
  - Phân trang `list_community_recipes(p_page, 20)`. Cuộn còn khoảng 300 px tới cuối thì tải trang sau, hết khi `số đã tải ≥ total_count`. Cuối danh sách là "Đang tải thêm…". Kéo xuống để làm mới (tải lại trang 1).
  - Trạng thái: đang tải lần đầu (skeleton, `cong-dong-03`), trống (`cong-dong-02`, CTA "Đóng góp"), mất mạng (`cong-dong-04`, Thử lại). Lỗi khi tải trang sau thì giữ danh sách cũ, thay dòng cuối bằng "Không tải được. Thử lại".
  - Dữ liệu giữ trong `CommunityFeed` (ChangeNotifier, tạo ở state của màn), không cần store toàn cục.
- Chạm thẻ → `/recipes/:id` với `extra: CommunityRecipe`. Builder chi tiết nhận `extra` là `Recipe` hoặc `CommunityRecipe` (dùng `CommunityRecipe.toRecipe()` cho phần đầu, `authorName` cho dòng tác giả).
- **Bỏ giới hạn 100 món của catalog** (Task 3): `SupabaseRecipeRepository.fetchAll()` hiện gọi `search_recipes` với `p_limit: 100`. Món cộng đồng đã duyệt cũng nằm trong danh sách này, nên khi tổng vượt 100 thì có món lặng lẽ biến khỏi Tìm kiếm, Yêu thích và Chat. Sửa: tải lần lượt `p_page_size: 100, p_page: 1, 2, …` tới khi số đã tải ≥ `total_count` hoặc trang trả về < 100 dòng, chặn tối đa 10 trang. Bỏ `debugPrint` "có thể thiếu món". Vòng lặp tách thành hàm thuần `fetchAllPages(Future<List<Map>> Function(int page))` để test với nguồn giả (0, 100, 101, 250 món; trang đầu `total_count` 0; chạm trần 10 trang).
- **Chi tiết món** (`cong-dong-05`): thêm chip "Cộng đồng" khi `Recipe.createdBy != null` (đọc thêm `created_by` trong `fetchDetail`). Dòng "Đóng góp bởi {tác giả}" chỉ hiện khi có `authorName` từ `extra` (G7). Mở từ Tìm kiếm thì chỉ có chip.

### 6.2 Form đăng món – Task 10 · `form-*.png`

#### 6.2.1 Khung

- `SubmitRecipeScreen` + `SubmitRecipeController` (ChangeNotifier giữ `RecipeDraft`, bước hiện tại, lỗi theo trường, trạng thái gửi).
- `StepperHeader` 3 bước (Thông tin · Nguyên liệu · Cách làm) **bấm được**: nhảy thẳng tới bước đó. Khi tạo mới thì được nhảy lùi tự do; nhảy tới thì phải qua kiểm lỗi các bước ở giữa. Khi sửa món thì nhảy tự do. Dưới đáy có nút Quay lại / Tiếp; bước 3 thay bằng "Gửi duyệt".
- Nháp sống cùng controller. Controller giữ ở mức route nên thoát màn là mất nháp. Back hoặc nút đóng khi nháp có thay đổi → hộp thoại "Bỏ công thức đang soạn?" (`form-13`) dùng `PopScope`.

#### 6.2.2 Bước 1 – Thông tin (`form-01…03`, `form-12`)

- Ảnh tuỳ chọn, dùng `RecipeImagePicker` với 4 trạng thái: Trống / Đang tải / Đã có ảnh / Lỗi. Chạm mở sheet "Chụp ảnh / Chọn từ thư viện" (`form-02`). `image_picker` gọi với `maxWidth: 1600, imageQuality: 85`, rồi `image_rules` kiểm đuôi (`jpg/jpeg/png/webp`) và kích thước ≤ 5 MB **trước** khi upload. Sai thì hiện trạng thái Lỗi (`form-03`), không upload.
- Upload ngay khi chọn ảnh: `<uid>/<millis>.<ext>`, `contentType` theo đuôi, lấy `getPublicUrl` rồi giữ trong nháp. Có tiến độ (không xác định % thì dùng thanh chạy). Chọn ảnh khác hoặc xoá ảnh thì xoá file cũ trong thư mục của mình, bỏ qua lỗi. Ảnh của món đang sửa (đã gửi) thì không xoá.
- Tên món (3–120), danh mục (7 danh mục, bỏ `gia_vi_an_kem`), mô tả (≤ 2000, có bộ đếm), khẩu phần (stepper 1–20), sơ chế / nấu (0–600 phút, mặc định 15 / 30), độ khó (`easy` / `medium` / `hard`).
- Sửa món bị từ chối: đầu bước 1 có banner lý do (`errorContainer`, `form-12`).

#### 6.2.3 Bước 2 – Nguyên liệu (`form-04…06`)

- "+ Thêm nguyên liệu" → sheet tìm (`form-05`), dùng `FoodSearchRepository.searchIngredients` và `FoodRow`. Nguyên liệu đã có trong nháp thì đánh dấu, chọn lại sẽ mở sheet sửa lượng.
- Chọn xong → sheet nhập lượng (`form-06`): ô số, đổi **g / ml**, chip 50 · 100 · 200 · 500. Ghi chú cố định "Nhập khối lượng phần ăn được, đã sơ chế (không tính xương, vỏ)". Giới hạn 0 < lượng ≤ 5000.
- Danh sách `IngredientDraftRow` (tên, lượng + đơn vị, sửa / xoá), bộ đếm "n / 40". Ít nhất 2 nguyên liệu mới được qua bước.
- `DraftNutritionCard`: kcal và 3 thanh P/C/F **mỗi phần**, cập nhật ngay khi sửa. Ghi "Số chính thức do hệ thống tính khi gửi". Công thức (`draft_nutrition.dart`) khớp `submit_recipe`: `gam = ml × (tỷ trọng ?? 1)` hoặc `g`; phần ăn được = 100 %; tổng `gam × chỉ số/100g ÷ 100`, chia số khẩu phần, làm tròn 1 chữ số.

#### 6.2.4 Bước 3 – Cách làm (`form-07`)

- `InstructionStepEditor` dùng `ReorderableListView` (kéo bằng tay nắm `drag_indicator`). Mỗi bước có tiêu đề (tuỳ chọn, ≤ 120) và mô tả (1–1000). Có thêm và xoá bước, bộ đếm "n / 30".
- Thẻ tóm tắt: tên, số nguyên liệu, số bước, kcal tạm tính mỗi phần. Nút ghim "Gửi duyệt" kèm dòng phụ "Món sẽ được quản trị viên kiểm tra trước khi hiện cho mọi người".

#### 6.2.5 Sửa / gửi lại và nguyên liệu đã ngừng dùng

- `/community/:id/edit` gọi `CommunityRepository.loadDraft(id)`: đọc `recipes` (món của mình) và `recipe_ingredients` (`ingredient_id, amount, unit, ingredient_name_raw`, các cột `*_per_100g`, `order_index`), rồi đọc `ingredients` với `in('id', ids)` (chỉ trả dòng đang hoạt động, kèm chỉ số/100g và tỷ trọng hiện tại).
- Nguyên liệu **không đọc được** từ `ingredients` (đã tắt, hoặc `ingredient_id` null) thì coi là **đã ngừng dùng**: dòng vẫn giữ tên, lượng và đơn vị gốc, hiện thêm dòng màu `error` "Nguyên liệu không còn dùng, hãy thay hoặc xoá". Tạm tính dùng chỉ số/100g đã chụp trong `recipe_ingredients`. Nút "Gửi duyệt" **bị khoá** cho tới khi không còn dòng nào như vậy. Bấm "Thay" mở sheet tìm, chọn xong thì giữ lượng và đơn vị cũ.
- Gửi mà vẫn nhận `INGREDIENT_NOT_FOUND` (admin tắt giữa chừng): đọc lại `ingredients` cho các id trong nháp, đánh dấu dòng đã ngừng dùng như trên rồi nhảy về bước 2. Nếu không tìm ra dòng nào thì hiện lỗi chung ở bước 2.
- Món `approved` thì không mở form (Món của tôi không có nút Sửa). Deep link vào thì `loadDraft` báo `RECIPE_LOCKED` và hiện "Món đã duyệt không sửa được".

#### 6.2.6 Gửi (`form-08…11`)

- Nút khoá ngay khi bấm (`_submitting`); controller bỏ qua lời gọi thứ hai. Đang gửi: `form-08`.
- Thành công → màn "Đã gửi!" (`form-09`) hiện **số server trả về**: kcal / P / C / F mỗi phần, tên các dị ứng tự gắn (tra `allergens` trong catalog). Hai nút "Xem Món của tôi" (`/my-recipes`, thay route form) và "Về Cộng đồng" (`/recipes?view=community`). `MyRecipesStore` thêm hoặc cập nhật món tại chỗ rồi tải lại nền.
- Lỗi theo trường (`VALIDATION_ERROR` + `hint`, `form-10`): map `hint` sang bước và ô (§7), nhảy tới bước đó, hiện lỗi dưới ô. Ô đó sửa xong thì lỗi biến mất.
- `RATE_LIMITED` (`form-11`): "Bạn đã gửi 5 món hôm nay, quay lại vào ngày mai". Nháp giữ nguyên.
- **Lỗi mạng / timeout khi tạo mới** (không biết server đã ghi chưa): không cho gửi lại ngay. Ngay trước khi gửi, controller chụp tập `id` món của tôi đang có. Gặp lỗi mạng thì gọi `MyRecipesStore.refresh()` (thử lại tới khi có mạng, nút vẫn khoá, hiện "Đang kiểm tra món đã gửi chưa…"). Có món **id mới** (không nằm trong tập đã chụp) và cùng tên thì coi là đã gửi, mở "Đã gửi!" với dữ liệu đọc lại từ bảng. Không có thì mở khoá nút, hiện "Chưa gửi được. Kiểm tra mạng rồi thử lại". So theo id nên không phụ thuộc đồng hồ máy, và món cũ trùng tên không gây báo nhầm. Khi **sửa** món (`p_recipe_id`), gửi lại không tốn lượt nên chỉ cần mở khoá nút.

### 6.3 Món của tôi – Task 11 · `mon-cua-toi-*.png`

- `/my-recipes` (root navigator). App bar có "+" → `/community/new`.
- `MyRecipesStore` (toàn cục, cạnh các store khác): đọc `recipes` select `id, title, image_url, status, reject_reason, submitted_at, reviewed_at, calories_per_serving` với `created_by = uid`, sắp `submitted_at` giảm dần. Có `pendingCount`, `rejectedCount` cho badge ở tab Cá nhân.
- Chip lọc: Tất cả (n) · Chờ duyệt (n) · Đã duyệt (n) · Bị từ chối (n), cuộn ngang.
- Dòng món: ảnh, tên, `StatusChip`, "Gửi dd/MM · {kcal} kcal / phần" (món đã duyệt thì "Duyệt dd/MM", lấy từ `reviewed_at`).
  - **Chờ duyệt**: "Xoá" (chữ `error`) và "Sửa".
  - **Bị từ chối**: khối "Lý do" (`errorContainer`, tối đa 2 dòng ở danh sách), "Xoá" và "Sửa và gửi lại". Thiết kế có Xoá cho cả món bị từ chối; `delete_my_recipe` cho phép.
  - **Đã duyệt**: chevron, chạm mở `/recipes/:id`. Không có Sửa / Xoá. Cuối danh sách có ghi chú "Món đã duyệt không sửa hay xoá được. Muốn đổi, hãy tạo món mới."
- Xoá: hộp thoại xác nhận (`mon-cua-toi-03`) có câu "Xoá không trả lại lượt gửi trong ngày". Xoá xong thì bỏ món khỏi danh sách tại chỗ. Gặp `RECIPE_LOCKED` (vừa được duyệt) thì tải lại và báo "Món vừa được duyệt nên không xoá được".
- Trống (`mon-cua-toi-02`): CTA "Đóng góp món đầu tiên". Đang tải / lỗi: `mon-cua-toi-04`.

### 6.4 Admin – Task 12, 13, 14 · `admin-*.png`

#### 6.4.1 Hàng chờ (Task 12 · `admin-01`, `admin-02`)

- `/admin` (root navigator), app bar "Quản trị", segmented **Duyệt món (n) | Nguyên liệu**. `n` = `total_count` của hàng chờ.
- `admin_list_pending_recipes(p_page, 20)`, gửi trước hiện trước, cuộn tải thêm như Cộng đồng, có kéo để làm mới.
- `ReviewQueueCard`: ảnh, tên, "bởi {tác giả} · gửi {2 giờ trước}", kcal/phần. Chip "Gửi lại" khi có `reject_reason`, chip "AI: n cảnh báo" khi có `ai_review` (n = số `warnings`; 0 cảnh báo thì "AI: ổn").
- Chạm → `/admin/review/:id` với `extra: PendingRecipe`.

#### 6.4.2 Chi tiết, duyệt, từ chối (Task 12 · `admin-03`, `admin-06…08`)

- Đọc chi tiết: `recipes` (cả `submitted_at`, `reject_reason`, `ai_review`, `instructions`) + `recipe_ingredients` + `recipe_allergens`. Admin đọc được mọi món. Tác giả lấy từ `extra`. Deep link không có `extra` thì ẩn dòng tác giả.
- Hiện: ảnh, tên, danh mục, khẩu phần, thời gian, độ khó, nguyên liệu kèm lượng + đơn vị, các bước, dinh dưỡng mỗi phần, dị ứng. Nếu có `reject_reason` thì hiện khối "Lý do lần trước".
- Hai nút ghim đáy: **Từ chối** (viền `error`) và **Duyệt**.
- **Từ chối** → sheet (`admin-06`): 5 chip lý do nhanh ("Không phải món ăn" · "Khối lượng nguyên liệu chưa hợp lý" · "Thiếu hoặc sai bước nấu" · "Ảnh không phù hợp" · "Trùng món đã có"). Chạm chip thì ghép câu vào ô lý do: ô trống thì điền câu, ô có chữ thì thêm "; " rồi câu. Ô lý do có bộ đếm, giới hạn 5–500 ký tự sau khi `trim`. Nút "Từ chối món" khoá khi chưa đủ 5 ký tự.
- **Duyệt** → hộp thoại "Món sẽ hiện cho mọi người và không sửa được nữa" (`admin-07`).
- Gọi `admin_review_recipe(id, approve, submitted_at của bản đang xem, reason)`. Thành công thì quay về hàng chờ, **bỏ món khỏi danh sách tại chỗ**, giảm `n`, hiện snackbar ("Đã duyệt …" / "Đã từ chối …"). Duyệt xong thì gọi thêm `catalog.refresh()` (chạy nền) để món mới vào Tìm kiếm, Yêu thích và Chat ngay.
- `RECIPE_CHANGED` (`admin-08`): banner "Người dùng vừa gửi bản mới. Đang tải lại…", tự đọc lại chi tiết (lấy `submitted_at` mới), bỏ kết quả AI cũ, rồi cập nhật món trong hàng chờ.
- `RECIPE_NOT_PENDING`: snackbar "Món đã được xử lý", quay về hàng chờ và bỏ món khỏi danh sách.
- `FORBIDDEN`: `adminGate.markNotAdmin()` → router đưa về `/profile`.

#### 6.4.3 AI chấm sẵn (Task 13 · khối AI ở `admin-03`, `admin-04`, `admin-05`)

- `AiReviewPanel` có 4 trạng thái: **Chưa chấm** (nút "Nhờ AI chấm") · **Đang chấm** (`admin-04`, khoảng 3–8 giây) · **Đã chấm** · **Lỗi** (`admin-05`).
- Món đã có `ai_review` thì mở ra ở trạng thái Đã chấm, kèm nút "Chấm lại".
- Đã chấm: "Là món ăn {is_dish × 100} %". Danh mục gợi ý chỉ hiện khi `matches_submitted == false`. Mức calo là thanh 5 nấc theo `kcal_plausibility.level` (0 quá thấp … 4 quá cao). Sau đó là danh sách `warnings`. Luôn có dòng "Chỉ để tham khảo".
- `ai_review: null` (200), lỗi mạng, hoặc 5xx → trạng thái Lỗi "AI đang bận, vui lòng duyệt thủ công". Nút Duyệt / Từ chối vẫn dùng được. `409 RECIPE_NOT_PENDING` xử lý như §6.4.2.
- Parse phòng thủ: thiếu khoá hoặc sai kiểu thì bỏ phần đó, không crash.

#### 6.4.4 Nguyên liệu (Task 14 · `admin-09…12`)

- Segment Nguyên liệu: đọc thẳng bảng `ingredients` (admin thấy cả dòng đã tắt), tải hết một lần (bảng FCT 2017 chỉ vài trăm dòng), sắp theo `code`. Tìm theo tên **ở app**, không phân biệt dấu (dùng hàm bỏ dấu sẵn có trong `recipe_text.dart`). Chip "Đang dùng · Đã tắt".
- `AdminIngredientRow`: tên, mã `A000xx` (hoặc mã FCT), "{kcal} kcal / 100 g", nhóm, `Switch` bật / tắt. Switch đổi ngay (optimistic) qua `admin_set_ingredient_active`, lỗi thì trả lại và hiện snackbar. Nút "+ Thêm".
- Form (`/admin/ingredients/new`, `/admin/ingredients/:id`, `admin-10`): tên VI (bắt buộc, 2–150), tên EN, nhóm (dropdown `ingredient_categories`, bỏ nhóm 15), kcal (0–900), Đạm / Béo / Bột / Xơ (0–100 g), Natri (0–40000 mg), % phần ăn được (1–100), tỷ trọng (0,1–3 g/ml), "Nổi bật", chip dị ứng. Dòng tổng "Đạm + Béo + Bột + Xơ = x / 100 g" chuyển màu `error` khi vượt 100. `ingredient_rules.dart` kiểm trước khi gửi. Lỗi server theo `hint` hiện dưới đúng ô (`macros` → dòng tổng).
- Xoá ở cuối form → xác nhận (`admin-11`) → `admin_delete_ingredient`. `deleted` thì về danh sách với snackbar "Đã xoá". `deactivated` (`admin-12`) thì báo "Nguyên liệu đang được dùng nên đã chuyển sang tắt" và cập nhật dòng thành Đã tắt.

### 6.5 Tab Cá nhân – Task 7, 8 · `ca-nhan-*.png`

#### 6.5.1 Màn chính (Task 7 · `ca-nhan-01`, `02`, `06`, `07`)

Thứ tự từ trên xuống:
1. `ProfileHeader`: avatar chữ cái đầu (chưa có tên thì icon người), tên hoặc "Thêm tên của bạn" kèm icon bút. Chạm mở sheet sửa tên. Dưới là email nhỏ, và chip "Quản trị viên" nếu là admin.
2. `BodyStatsCard` "Thể trạng & mục tiêu": BMI + phân loại (màu như `ResultScreen`), "Nữ · 22 tuổi · 160 cm · 52 kg", "{mục tiêu} · {mức vận động}", "Calo mục tiêu / ngày" và chip P/C/F. Nút "Chỉnh sửa" → `/profile/body`.
3. **Ăn uống**: `SettingsRow` "Dị ứng" (giá trị "Trứng, Hải sản" hoặc "Chưa chọn", mở `allergen_sheet`); `SettingsRow` switch "Ăn chay" ("Trợ lý AI chỉ gợi ý món chay").
4. **Cộng đồng**: "Món của tôi" (phụ đề "1 chờ duyệt · 1 bị từ chối", badge = chờ + từ chối) → `/my-recipes`; "Món yêu thích" ("n món") → `/recipes?view=favorites`.
5. **Quản trị** (chỉ khi `adminGate` là admin): "Quản trị nội dung" (badge số món chờ duyệt) → `/admin`.
6. **Tài khoản**: "Đổi mật khẩu" → `/profile/password`; "Đăng xuất" (`error`, giữ logic `flushPendingDeletes` hiện có).
7. Chân trang: "Elytra 1.0.0 · Dữ liệu: Bảng thành phần thực phẩm Việt Nam 2017".

Đang tải: skeleton (`ca-nhan-06`). Lỗi tải: `ca-nhan-07` với nút Thử lại. Badge của Món của tôi và Quản trị tải nền; lỗi thì ẩn badge, không chặn màn.

#### 6.5.2 Sửa tên (Task 7 · `ca-nhan-04`)

Sheet có 1 ô: 2–50 ký tự sau khi `trim`, không chứa "@". Ghi chú "Tên hiện trên món bạn đóng góp". Lưu qua `ProfileRepository.updateName`, rồi `catalog.refreshProfile()`. Dashboard (lời chào) và header tự đổi.

#### 6.5.3 Sửa thể trạng (Task 7 · `ca-nhan-03`)

- `/profile/body` (root navigator), một trang gồm 6 trường: giới tính, tuổi, chiều cao, cân nặng, mức vận động, mục tiêu. Điền sẵn từ `catalog.profile`.
- **Giới tính chỉ có Nam / Nữ**, dù ảnh vẽ thêm "Khác". Lý do: onboarding và `NutritionCalculator` chỉ có 2 giá trị, còn DB tính mọi giá trị khác `female` theo công thức nam, nên giữ "Khác" là tính sai mà không ai biết. Hồ sơ có `gender = 'other'` thì không chọn sẵn ô nào, và nút Lưu khoá tới khi chọn. Dùng lại widget của `wizard_widgets.dart` và `body_info_rules` (giới hạn, câu lỗi), không đi qua stepper onboarding.
- Thẻ so sánh "Calo mục tiêu mỗi ngày: {cũ} → {mới} kcal", kèm BMI, TDEE, mức chênh và chip P/C/F mới, cập nhật ngay bằng `NutritionCalculator.compute`. Cảnh báo BMI thấp giống bước 5 onboarding.
- Ghi chú "Mục tiêu mới áp dụng từ hôm nay. Biểu đồ các ngày trước giữ mục tiêu lúc đó."
- "Lưu thay đổi" (khoá khi chưa đổi gì hoặc còn lỗi) → `nutritionRepo.save(BodyInfo)` với 4 trường lộ trình để null. Sau đó `catalog.refreshProfile()`, `diary.refreshDay(isoDate(vnNow()))`, `refreshHistory` cho mọi khoảng đang cache (thêm `DiaryStore.refreshCachedHistory()`), rồi pop và hiện snackbar "Đã cập nhật mục tiêu".
- Lưu lỗi: giữ form, hiện snackbar.

#### 6.5.4 Ăn chay, dị ứng, đổi mật khẩu (Task 8 · `ca-nhan-01`, `05`)

- **Ăn chay**: đổi switch là ghi ngay (optimistic) `profiles.dietary_preference = vegetarian | none`. Lỗi thì trả switch về trạng thái cũ và hiện snackbar.
- **Dị ứng**: mở `allergen_sheet` sẵn có (lưu qua `catalog.saveAllergens`).
- **Đổi mật khẩu** (`/profile/password`, `ca-nhan-05`): mật khẩu mới + nhập lại, dùng lại phần form và luật của `ResetPasswordScreen` (tách widget dùng chung nếu cần). Gọi `authRepo.updatePassword`, lỗi đổi sang câu tiếng Việt bằng hàm map lỗi auth sẵn có. Thành công thì pop và hiện snackbar.

### 6.6 Tủ lạnh và CI – Task 15

- Bỏ chip nhanh "Từ tủ lạnh" (`recipe_search_screen.dart`) và mục "Nguyên liệu trong tủ lạnh" / dòng "Ưu tiên món dùng nhiều nguyên liệu bạn đang có · Sắp có" (`filter_sheet.dart`). Xoá `fridge` và `toggleFridge` trong `recipe_search_controller.dart`, sửa test liên quan.
- Kiểm `security-audit.yml` trên GitHub Actions. Nếu job `app-security-lint` còn đỏ thì sửa trong 1 commit `chore(ci)`, cho người dùng xem diff trước khi commit.

## 7. Map lỗi (`community_errors.dart`)

`PostgrestException.message` là mã, `hint` là trường. Lỗi khác (`SocketException`, `TimeoutException`, `ClientException`) là lỗi mạng. Mã lạ thì thành lỗi chung, không crash.

| Mã | `hint` | Xử lý |
|---|---|---|
| `VALIDATION_ERROR` | `title`, `category`, `description`, `servings`, `prep_time_minutes`, `difficulty`, `image_url` | Bước 1, lỗi dưới ô tương ứng (`prep_time_minutes` gắn với cả hai ô thời gian) |
| `VALIDATION_ERROR` | `ingredients` | Bước 2, lỗi trên danh sách |
| `VALIDATION_ERROR` | `instructions` | Bước 3, lỗi trên danh sách |
| `INGREDIENT_NOT_FOUND` | `ingredients` | §6.2.5 |
| `RATE_LIMITED` | (câu, không phải trường) | `form-11` |
| `RECIPE_NOT_FOUND` / `RECIPE_LOCKED` | `recipe_id` | Form sửa / xoá: báo rồi tải lại Món của tôi |
| `RECIPE_CHANGED` / `RECIPE_NOT_PENDING` | | §6.4.2 |
| `VALIDATION_ERROR` (admin) | `reason`, `name_vi`, `category_id`, `macros`, `sodium_mg`, `edible_portion_pct`, `allergen_ids`, … | Sheet từ chối / form nguyên liệu, lỗi dưới ô |
| `FORBIDDEN` | | `adminGate.markNotAdmin()` |
| `UNAUTHORIZED`, `PROFILE_NOT_FOUND`, 401 | | Lỗi chung. Router tự xử lý mất phiên |

Kết quả map là `FieldError { step?, field?, message }` hoặc một loại lỗi có tên (`RateLimited`, `IngredientUnavailable`, `RecipeChanged`…). Lớp UI không đọc chuỗi mã thô.

## 8. Kiến trúc file

```
app/lib/features/community/
  community_models.dart       CommunityRecipe, MyRecipe, RecipeStatus, RecipeDraft, DraftIngredient (+ unavailable), DraftStep, SubmitResult
  community_errors.dart       §7
  community_repository.dart   interface + Supabase: listCommunity, submit, deleteMine, myRecipes, loadDraft, checkActive(ids), uploadImage, deleteImage
  draft_rules.dart            kiểm từng bước (giới hạn §6.2)
  draft_nutrition.dart        tạm tính mỗi phần
  image_rules.dart            đuôi, ≤ 5 MB, tên file
  my_recipes_store.dart       ChangeNotifier toàn cục + MyRecipesScope
  community_feed.dart         phân trang danh sách cộng đồng
  community_tab.dart, submit_recipe_screen.dart, submit_recipe_controller.dart, submitted_screen.dart, my_recipes_screen.dart
  widgets/                    contribute_banner, community_recipe_card, status_chip, stepper_header, recipe_image_picker,
                              ingredient_draft_row, draft_nutrition_card, instruction_step_editor, ingredient_search_sheet, amount_sheet
app/lib/features/admin/
  admin_models.dart           PendingRecipe, AiReview, AdminIngredient, IngredientDraft
  admin_gate.dart             ChangeNotifier: unknown/admin/notAdmin, cache, markNotAdmin, xoá khi đăng xuất
  admin_repository.dart       hàng chờ, chi tiết, review, AI chấm, ingredients + 3 RPC
  ingredient_rules.dart       giới hạn admin_save_ingredient
  admin_screen.dart, review_detail_screen.dart, ingredient_form_screen.dart
  widgets/                    review_queue_card, reject_sheet, ai_review_panel, admin_ingredient_row
app/lib/features/profile/
  profile_repository.dart     updateName, setVegetarian, changePassword (+ name_rules)
  profile_screen.dart (viết lại), edit_body_screen.dart, change_password_screen.dart
  widgets/                    profile_header, body_stats_card, settings_row, edit_name_sheet
```

Sửa file cũ: `recipe.dart` (`UserNutritionProfile` thêm trường, `Recipe.createdBy`), `recipe_repository.dart` (select thêm), `recipe_catalog.dart` (`refreshProfile`), `diary_store.dart` (`refreshCachedHistory`), `meal_log_models.dart` (`FoodHit.densityGPerMl`), `recipe_search_screen.dart` + controller (segment, tủ lạnh), `filter_sheet.dart`, `recipe_detail_screen.dart` (chip, tác giả), `router.dart`, `main.dart` (`MyRecipesStore`, `AdminGate`), `pubspec.yaml` (`image_picker`).

Route mới, tất cả trên root navigator: `/community/new`, `/community/:id/edit`, `/my-recipes`, `/admin`, `/admin/review/:id`, `/admin/ingredients/new`, `/admin/ingredients/:id`, `/profile/body`, `/profile/password`.

## 9. Thứ tự task

Task dữ liệu / logic chạy subagent-driven (có reviewer). Task UI làm native, xong thì dừng để so với ảnh. Task 1–6 không cần ảnh. Mỗi task kết thúc khi `flutter analyze` sạch và `flutter test` qua. Commit dạng `feat(community|admin|profile): …`.

| # | Task | Kiểu | Ưu tiên | Test |
|---|---|---|---|---|
| 1 | Models + map lỗi cộng đồng / admin | Subagent | P0 | `hint` → trường; `INGREDIENT_NOT_FOUND`; message lạ không crash; `ai_review` null hoặc thiếu khoá |
| 2 | `draft_rules`, `draft_nutrition`, `image_rules`, `ingredient_rules` (TDD) | Subagent | P0 | Đủ biên: 2 / 40 nguyên liệu, 5000, 1 / 30 bước, ml × tỷ trọng, tổng macro 100 g, 5 MB |
| 3 | `CommunityRepository` + `MyRecipesStore` + `fetchAll` phân trang (bỏ giới hạn 100 món) | Subagent | P0 | Bản giả: phân trang `total_count`; xoá món đã duyệt → `RECIPE_LOCKED`; `loadDraft` đánh dấu nguyên liệu ngừng dùng, giữ lượng + đơn vị; `fetchAllPages` với 0 / 100 / 101 / 250 món |
| 4 | `AdminRepository` + `AdminGate` | Subagent | P0 | Đăng xuất xoá cache; `FORBIDDEN` → gate = false |
| 5 | `ProfileRepository` (tên, ăn chay, đổi mật khẩu) + mở rộng `UserNutritionProfile`, `refreshProfile`, `refreshCachedHistory` | Subagent | P0 | Tên chứa "@" bị chặn ở app |
| 6 | Router: `/community/*`, `/my-recipes`, `/admin/*`, `/profile/*`, `?view=` + guard admin | Native | P0 | Deep link `/admin` khi không phải admin → `/profile` |
| 7 | Tab Cá nhân mới + sửa tên + sửa thể trạng | Native, dừng so ảnh | P0 | Lưu thể trạng → Dashboard đổi mục tiêu; ngày cũ giữ nguyên |
| 8 | Ăn chay, dị ứng, đổi mật khẩu trong Cá nhân | Native | P1 | Switch lỗi mạng thì trả lại trạng thái cũ |
| 9 | Segment Cộng đồng + chi tiết món cộng đồng | Native, dừng so ảnh | P0 | Cuộn tải trang 2; trống / lỗi |
| 10 | Form đăng món 3 bước + ảnh + đã gửi (thêm `image_picker`) | Native, dừng so ảnh | P0 | Bấm 2 lần chỉ 1 request; lỗi theo trường nhảy đúng bước; `INGREDIENT_NOT_FOUND` → bước 2 |
| 11 | Món của tôi + sửa / gửi lại + xoá | Native, dừng so ảnh | P0 | Món bị từ chối hiện lý do; món đã duyệt không có Sửa |
| 12 | Admin: hàng chờ, chi tiết, từ chối, duyệt, `RECIPE_CHANGED`; duyệt xong `catalog.refresh()` | Native, dừng so ảnh | P0 | Lý do < 5 ký tự thì khoá nút; bản đã đổi thì tự tải lại |
| 13 | Admin: AI chấm sẵn | Native | P1 | `ai_review: null` hiện thông báo, không lỗi |
| 14 | Admin: danh sách + form nguyên liệu, bật / tắt / xoá | Native, dừng so ảnh | P0 | Xoá nguyên liệu đã dùng → hiện "đã tắt" |
| 15 | Ẩn tủ lạnh (G8); kiểm CI (G10) | Native | P2 | `flutter analyze` sạch |

Ảnh cần so cho từng task UI:

| Task | Ảnh cần so |
|---|---|
| 7–8 | `ca-nhan-*.png` |
| 9 | `cong-dong-*.png` |
| 10 | `form-*.png` |
| 11 | `mon-cua-toi-*.png` |
| 12 | `admin-01` → `admin-08` (trừ khối AI) |
| 13 | khối AI ở `admin-03`, `admin-04`, `admin-05` |
| 14 | `admin-09` → `admin-12` |


## 10. Kiểm thử

**Tự động** (`flutter test`, Sprint 6 kết thúc ở 548 test): logic thuần Task 2 (TDD, đủ các biên), map lỗi, store (`MyRecipesStore`, `AdminGate`, `CommunityFeed`), widget test cho `StatusChip`, sheet từ chối, guard admin, từng bước form, tab Cá nhân (user thường và admin).

**Back-end** (Minh Anh, 1 lần trên production): `node supabase/scripts/test_community_admin_e2e.mjs`.

**Checklist thủ công trên production** (U là user thường, A là admin):

1. U đặt tên, rồi đăng món có ảnh. Món chỉ hiện trong Món của tôi với trạng thái Chờ duyệt; U2 / khách không thấy.
2. A thấy món trong hàng chờ, bấm AI chấm, từ chối với lý do ngắn hơn 5 ký tự (bị chặn), rồi với lý do hợp lệ.
3. U thấy Bị từ chối kèm lý do, sửa và gửi lại. Lý do cũ vẫn hiện. A thấy chip "Gửi lại".
4. A mở chi tiết, U gửi lại thêm lần nữa, A bấm Duyệt → `RECIPE_CHANGED` → tải lại → Duyệt.
5. Món hiện trong Cộng đồng (tên tác giả đúng, không lộ email), trong Tìm kiếm; thả tim được, ghi bữa được, Trợ lý AI gợi ý được.
6. U không còn Sửa / Xoá với món đã duyệt.
7. U gửi món mới thứ 6 trong ngày → `RATE_LIMITED`.
8. Ảnh lớn hơn 5 MB hoặc tệp không phải ảnh → báo lỗi, không gửi.
9. U mở deep link `/admin` → về tab Cá nhân. Tab Cá nhân của U không có dòng Quản trị.
10. A thêm nguyên liệu (tổng macro lớn hơn 100 g thì bị chặn), tắt nguyên liệu đó → không còn trong form đăng món và màn Ghi bữa. Xoá một nguyên liệu đã dùng → chuyển thành đã tắt.
11. U sửa cân nặng / mục tiêu → Dashboard đổi mục tiêu hôm nay, biểu đồ ngày cũ giữ đường mục tiêu cũ.
12. U bật Ăn chay → Trợ lý AI chỉ gợi ý món chay. Tắt → gợi ý lại đủ món.
13. U đổi mật khẩu, đăng xuất, đăng nhập lại bằng mật khẩu mới.
14. Tắt mạng giữa lúc gửi món hoặc duyệt → báo lỗi, không tạo món trùng.
15. A tắt một nguyên liệu mà món bị từ chối của U đang dùng. U mở "Sửa và gửi lại": dòng đó báo "Nguyên liệu không còn dùng", nút Gửi bị khoá; thay nguyên liệu khác thì gửi được.

## 11. Quyết định đã chốt và phần để người làm

**Đã chốt** (01/12, 02/12): Cộng đồng là segment trong tab Món ăn, không thêm tab. Lối vào Admin nằm trong tab Cá nhân. Form stepper 3 bước, bỏ bước Xem lại. Ẩn tủ lạnh (cả chip và dòng trong sheet). Tác giả ở chi tiết truyền qua `extra`. Dùng 5 chip lý do từ chối. Sửa thể trạng chỉ gồm 6 trường. Nguyên liệu đã ngừng dùng xử lý như §6.2.5. Segment Cộng đồng ẩn cả hàng ô tìm. Làm mới sau khi lưu thể trạng theo §6.5.3. Catalog tải hết món theo trang (§6.1), duyệt xong thì làm mới catalog. Giới tính chỉ có Nam / Nữ (§6.5.3).

**Quyết định của Claude (cần xem lại khi đọc):**
- §5.1 mở rộng `RecipeCatalog.profile` và thêm `refreshProfile()`.
- §5.2 `AdminGate` nằm trong router.
- §5.3 `?view=` để mở tab Món ăn ở một segment.
- Lỗi mạng khi tạo mới thì đối chiếu Món của tôi theo id mới + tên (§6.2.6).
- "n ngày trước" ở Cộng đồng tính từ `submitted_at` (§6.1).
- Danh sách nguyên liệu admin tải hết rồi tìm ở app (§6.4.4).
- Chip lý do ghép bằng "; " (§6.4.2).
- Món bị từ chối có nút Xoá (theo ảnh `mon-cua-toi-01`).

**Để người làm tự quyết:** tên widget nội bộ, cách chia file trong `widgets/`, chiều cao skeleton, câu chữ snackbar không có trong ảnh (giữ giọng như Sprint 5–6).
