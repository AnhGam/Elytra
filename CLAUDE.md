# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Elytra: app Android (Flutter) gợi ý dinh dưỡng và món ăn. Mọi con số dinh dưỡng do rule-based engine và DB tính; AI (Gemini, gọi từ Edge Function) chỉ lo phần hội thoại.

## Bố cục repo

- `app/` – ứng dụng Flutter (mọi lệnh `flutter` chạy trong thư mục này).
- `supabase/` – back-end chạy trên **Supabase production**: `migrations/` (DB, RPC, RLS), `functions/` (Edge Functions `calculate-bmr-tdee`, `meal-logs`, `recommend-ai`, `recipe-review-assist`; code dùng chung ở `_shared/`), `scripts/` (test + công cụ dữ liệu). Nhánh làm UI không sửa `supabase/`.
- `docs/api-contract.md` – **đọc trước khi gọi back-end**: mục "Đọc nhanh" liệt kê mọi Edge Function, RPC, bảng app gọi được và quyền của app trên từng bảng. Chỉ ghi những gì đã chạy.
- `docs/BACKEND_ROADMAP.md` – kế hoạch back-end còn lại (chưa làm; đừng coi là API đã có).
- `docs/DEPLOYMENT.md` – checklist triển khai back-end (secrets, migration, deploy, cấu hình sau deploy).
- `docs/week*/README.md` – back-end đã làm theo từng sprint (file nào, quyết định gì, cách test). Màn Chat AI: `docs/api-contract.md` mục 2 + `docs/week9-10/`.
- `docs/design/sprint4/README.md` – thiết kế và quy ước màn hình Sprint 4 (Tìm kiếm món, Chi tiết món), kèm node Figma và ảnh trong `screens/`. Thiết kế triển khai đã duyệt: `docs/superpowers/specs/2026-10-28-recipe-search-detail-design.md`.
- `docs/design/sprint5/README.md` – thiết kế và quy ước màn hình Sprint 5 (Dashboard, Ghi bữa ăn, Nhật ký), kèm node Figma và ảnh trong `screens/`. Thiết kế triển khai đã duyệt: `docs/superpowers/specs/2026-11-11-dashboard-diary-design.md`.
- `docs/design/sprint6/README.md` – thiết kế và quy ước màn hình Sprint 6 (Chat AI, Món yêu thích), kèm node Figma và ảnh trong `screens/`. Thiết kế triển khai: `docs/superpowers/specs/2026-12-04-chat-favorites-design.md`. Figma MCP đã hết lượt (gói Starter): số đo lấy từ `screens/`, cần chính xác thì đọc `Elytra.fig` local bằng `fig-inspect` (xem plan Sprint 6).
- `docs/design/sprint7/README.md` – thiết kế và quy ước màn hình Sprint 7 (Cộng đồng, Form đóng góp, Món của tôi, Admin, Cá nhân), kèm node Figma và ảnh trong `screens/`. Số đo lấy từ `screens/` hoặc `Elytra.fig` local (Figma MCP vẫn hết lượt). Thiết kế triển khai: `docs/superpowers/specs/2026-12-04-community-admin-profile-design.md`.

## Lệnh (chạy trong `app/`)

```powershell
flutter pub get
flutter analyze                                   # phải sạch trước khi commit
flutter test                                      # toàn bộ unit test
flutter test test/nutrition_calculator_test.dart  # một file
flutter test --plain-name "tên test"              # một test theo tên
flutter run --dart-define-from-file=env.json      # cần app/env.json (copy từ env.example.json)
```

`env.json` chứa `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `USE_MOCK_CALC`; đọc qua `String.fromEnvironment` trong `main.dart`. Không commit file này.

## Kiến trúc app

- `lib/main.dart` khởi tạo Supabase và export client toàn cục `supabase`; các repository dùng trực tiếp biến này.
- `lib/core/auth_stream.dart` là nguồn stream auth duy nhất: `authEvents` / `authUserIds` là `onAuthStateChange` đã bỏ lỗi (gotrue đẩy lỗi làm mới phiên khi mất mạng vào stream; không bắt thì thành uncaught, app đứng). Không `listen` thẳng `supabase.auth.onAuthStateChange`.
- `lib/core/router.dart`: go_router với `redirect` tập trung. `AuthNotifier` nghe `authEvents` để redirect chạy lại khi đăng nhập/đăng xuất/khôi phục mật khẩu. `publicRoutes` / `guestOnlyRoutes` quyết định màn nào cần đăng nhập. `/result` nhận `BodyInfo` qua `state.extra`.
- Luồng onboarding: khai báo thể trạng khi chưa đăng nhập (`/onboarding` → `/result`) → giữ trong `pendingBodyInfo` (`core/pending_onboarding.dart`) → đăng ký/đăng nhập → `ProfileGate` (`/gate`) lưu hồ sơ qua `nutritionRepo` rồi vào `/home`. Bảng `profiles` có sẵn dòng do trigger tạo, nên "đã khai báo" = `target_calories != null`.
- `DiaryStore` (`features/meal_logs/diary_store.dart`) là nguồn dữ liệu nhật ký duy nhất (cache `DayLog` theo ngày, `History` theo khoảng, món chờ xoá); tạo ở gốc app cạnh `RecipeCatalog`, chia sẻ qua `DiaryScope`, mọi thao tác ghi/sửa/xoá đi qua store.
- `MyRecipesStore` (`features/community/my_recipes_store.dart`, chia sẻ qua `MyRecipesScope`) và `AdminGate` (`features/admin/admin_gate.dart`, chia sẻ qua `AdminScope`) cũng tạo ở gốc app cạnh `DiaryStore`. `AdminGate` cho biết quyền admin và số món chờ duyệt (badge); router dùng `AdminGate.statusListenable` (chỉ báo khi quyền đổi, không báo khi badge đổi) làm `refreshListenable` cho guard `/admin…`.
- `RecipeCatalog.profile` là nguồn hồ sơ dinh dưỡng duy nhất của app; sửa hồ sơ xong thì gọi `refreshProfile()`.
- `features/<tên>/`: mỗi tính năng gồm screen, repository (singleton cấp file, vd. `nutritionRepo`), logic thuần (vd. `nutrition_calculator.dart`, `body_info_rules.dart`) và `widgets/`. Unit test nhắm vào logic thuần.
- `NutritionCalculator` phải khớp công thức trong DB; RLS chỉ cho người dùng sửa dòng `profiles` của chính mình.

## Quy ước UI

- Màu: chỉ dùng `AppColors` trong `app/lib/core/theme.dart`, không hard-code mã màu. Theme dựng bằng `buildAppTheme()`.
- Font: Be Vietnam Pro (qua `google_fonts`, đã đặt trong theme).
- Số hiển thị kiểu Việt Nam, dùng `NumberFormat(..., 'vi')` của `intl`: `"38,5 g"`, `"1.968 kcal"` (phẩy thập phân, chấm phân cách nghìn).
- Chuỗi giao diện và comment code viết bằng tiếng Việt.

## Quy trình git

- `main` được bảo vệ; mọi thay đổi qua Pull Request, cần thành viên còn lại duyệt.
- Nhánh: `feat/...`, `fix/...`, `docs/...`, `chore/...`. Commit: `loại(phạm vi): mô tả`, vd. `feat(auth): login and register screens`.
