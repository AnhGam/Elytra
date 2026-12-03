# Sprint 7 – Thiết kế Cộng đồng, Admin & Cá nhân

- Nguồn: Figma **Elytra**, Section "Sprint 7 – Cộng đồng, Admin & Cá nhân" (897:3229). Section nằm trên trang "Sprint 5 – Dashboard & Nhật ký" (865:2) vì gói Starter chỉ có 3 trang. Link: https://www.figma.com/design/pXJPotFfWA1Xmsottbf0mX/Elytra?node-id=897-3229
- Kế hoạch, quyết định, API: `sprint7-ke-hoach-cong-dong-admin-ca-nhan.md` (project "Đồ án 1"); `docs/api-contract.md` mục 6 (cộng đồng, Storage `user-recipe-images`) và mục 7 (admin).
- Script dựng Figma: `Claude outputs/figma-plugin-sprint7/` (phần 1–3 bản 2 + fix-review-1, fix-review-2; review 3 sạch, 02/12/2026).
- Ảnh màn hình: `screens/` (PNG 2x), tên file ghi ở cột đầu bảng Khung. Xuất bằng `Claude outputs/figma-export-sprint7/`.

## Quyết định đã chốt
- **Cộng đồng** nằm trong tab Món ăn: segmented "Tất cả | Cộng đồng | Yêu thích" + banner **Đóng góp** (theo prototype). Không thêm tab thứ 5.
- **Lối vào Admin**: dòng "Quản trị" trong tab Cá nhân, chỉ hiện khi `is_admin()` = true.
- **Form đóng góp**: stepper 3 bước (Thông tin → Nguyên liệu → Cách làm), thanh bước bấm được để nhảy tới bước.
- Ẩn tính năng "tủ lạnh" ở tab Món ăn (chưa có back-end): dòng "Ưu tiên món dùng nguyên liệu bạn đang có · Sắp có" trong sheet Lọc và chip nhanh "Từ tủ lạnh".
- Tên tác giả chỉ có ở danh sách cộng đồng (`list_community_recipes`); món mở từ tìm kiếm chỉ có chip "Cộng đồng". Không đổi back-end.
- Từ chối món: 5 chip lý do nhanh + ô ghi chú.
- Onboarding giữ nguyên 4 trường mục tiêu; sẽ báo BE thêm cột sau.

## Lưu ý về ảnh món
Mọi ảnh món trong Figma dùng chung **1 ảnh minh hoạ** (lấy từ Sprint 4), chỉ để giữ chỗ:
- **Không** lấy ảnh này làm asset.
- Trong app, ảnh món lấy từ `image_url` (món cộng đồng: ảnh người dùng upload vào bucket `user-recipe-images`).
- `image_url` null hoặc lỗi tải: dùng placeholder giống `RecipeCard` Sprint 4.

## Khung

| Ảnh | Khung Figma | Node |
|---|---|---|
| `components.png` | Components – Sprint 7 | 897:3230 |
| `cong-dong-01-co-mon-toan-trang.png` | RecipeSearchScreen – Cộng đồng – Có món (toàn trang, cao 1391) | 897:3769 |
| `cong-dong-02-chua-co-mon.png` | RecipeSearchScreen – Cộng đồng – Chưa có món | 897:3969 |
| `cong-dong-03-dang-tai.png` | RecipeSearchScreen – Cộng đồng – Đang tải | 897:4031 |
| `cong-dong-04-mat-mang.png` | RecipeSearchScreen – Cộng đồng – Mất mạng | 897:4097 |
| `cong-dong-05-chi-tiet-mon-cong-dong.png` | RecipeDetailScreen – Món cộng đồng (bổ sung) | 897:4166 |
| `form-01-buoc-1-thong-tin.png` | SubmitRecipeScreen – Bước 1 Thông tin (đã điền, có ảnh; cao 999) | 897:4197 |
| `form-02-sheet-chon-anh.png` | SubmitRecipeScreen – Sheet chọn ảnh | 897:4308 |
| `form-03-anh-loi.png` | SubmitRecipeScreen – Ảnh lỗi (> 5 MB hoặc sai định dạng) | 897:4439 |
| `form-04-buoc-2-nguyen-lieu.png` | SubmitRecipeScreen – Bước 2 Nguyên liệu (có món + tạm tính; cao 953) | 897:4549 |
| `form-05-sheet-tim-nguyen-lieu.png` | SubmitRecipeScreen – Sheet tìm nguyên liệu | 897:4675 |
| `form-06-sheet-nhap-luong.png` | SubmitRecipeScreen – Sheet nhập lượng (g / ml) | 897:4886 |
| `form-07-buoc-3-cach-lam.png` | SubmitRecipeScreen – Bước 3 Cách làm (có tóm tắt; cao 901) | 897:5053 |
| `form-08-dang-gui.png` | SubmitRecipeScreen – Đang gửi | 897:5155 |
| `form-09-da-gui.png` | SubmitRecipeScreen – Đã gửi | 897:5256 |
| `form-10-loi-theo-truong.png` | SubmitRecipeScreen – Lỗi theo trường (VALIDATION_ERROR) | 897:5299 |
| `form-11-het-luot-gui.png` | SubmitRecipeScreen – Hết lượt gửi hôm nay (RATE_LIMITED) | 897:5420 |
| `form-12-sua-mon-bi-tu-choi.png` | SubmitRecipeScreen – Sửa món bị từ chối (banner lý do) | 897:5529 |
| `form-13-thoat-giua-chung.png` | SubmitRecipeScreen – Thoát giữa chừng (hộp thoại) | 897:5646 |
| `mon-cua-toi-01-co-mon.png` | MyRecipesScreen – Có món (3 trạng thái) | 897:5782 |
| `mon-cua-toi-02-chua-co-mon.png` | MyRecipesScreen – Chưa có món | 897:5868 |
| `mon-cua-toi-03-xac-nhan-xoa.png` | MyRecipesScreen – Xác nhận xoá | 897:5903 |
| `mon-cua-toi-04-dang-tai.png` | MyRecipesScreen – Đang tải | 897:5998 |
| `admin-01-hang-cho-co-mon.png` | AdminScreen – Hàng chờ có món | 897:6044 |
| `admin-02-hang-cho-trong.png` | AdminScreen – Hàng chờ trống | 897:6133 |
| `admin-03-chi-tiet-cho-duyet-toan-trang.png` | AdminReviewScreen – Chi tiết chờ duyệt (toàn trang, AI đã chấm; cao 1414) | 897:6158 |
| `admin-04-ai-dang-cham.png` | AdminReviewScreen – AI đang chấm | 897:6278 |
| `admin-05-ai-loi.png` | AdminReviewScreen – AI lỗi | 897:6340 |
| `admin-06-sheet-tu-choi.png` | AdminReviewScreen – Sheet Từ chối | 897:6407 |
| `admin-07-xac-nhan-duyet.png` | AdminReviewScreen – Xác nhận Duyệt | 897:6496 |
| `admin-08-ban-da-doi.png` | AdminReviewScreen – Bản đã đổi (RECIPE_CHANGED) | 897:6589 |
| `admin-09-nguyen-lieu.png` | AdminScreen – Nguyên liệu | 897:6660 |
| `admin-10-form-nguyen-lieu-co-loi.png` | IngredientFormScreen – Sửa nguyên liệu (có lỗi; cao 1314) | 897:6769 |
| `admin-11-xac-nhan-xoa-nguyen-lieu.png` | AdminScreen – Xác nhận xoá nguyên liệu | 897:6916 |
| `admin-12-ket-qua-xoa-da-tat.png` | AdminScreen – Kết quả xoá → đã tắt | 897:7029 |
| `ca-nhan-01-nguoi-dung-thuong.png` | ProfileScreen – Người dùng thường (toàn trang, cao 1161) | 897:7139 |
| `ca-nhan-02-quan-tri-vien-chua-co-ten.png` | ProfileScreen – Quản trị viên, chưa có tên (toàn trang, cao 1311) | 897:7290 |
| `ca-nhan-03-sua-the-trang.png` | EditBodyScreen – Sửa thể trạng (có thẻ so sánh; cao 938) | 897:7460 |
| `ca-nhan-04-sheet-sua-ten.png` | ProfileScreen – Sheet sửa tên | 897:7553 |
| `ca-nhan-05-doi-mat-khau.png` | ChangePasswordScreen – Đổi mật khẩu | 897:7723 |
| `ca-nhan-06-dang-tai.png` | ProfileScreen – Đang tải | 897:7761 |
| `ca-nhan-07-loi-tai-the-trang.png` | ProfileScreen – Lỗi tải thể trạng | 897:7813 |

## Component

| Component | Node | Gợi ý widget Flutter |
|---|---|---|
| `StatusChip` (Chờ duyệt / Đã duyệt / Bị từ chối / Đã tắt) | 897:3302 | `StatusChip` (3 trạng thái món; "Đã tắt" cho nguyên liệu) |
| `Switch` (Bật / Tắt) | 897:3314 | `Switch` Material 3 trong dòng cao ≥ 48 |
| `ImagePicker` (Trống / Đang tải / Đã có ảnh / Lỗi) | 897:3350 | `RecipeImagePicker` (upload ngay khi chọn; JPG/PNG/WebP ≤ 5 MB) |
| `StepperHeader` (Bước 1 / 2 / 3) | 897:3419 | `StepperHeader` (bấm thanh bước để nhảy tới bước) |
| `ContributeBanner` | 897:3438 | `ContributeBanner` |
| `CommunityRecipeCard` | 897:3485 | `RecipeCard` Sprint 4 + dòng tác giả + `FavoriteButton` |
| `IngredientDraftRow` | 897:3500 | `IngredientDraftRow` (sửa lượng / xoá, vùng chạm 48) |
| `DraftNutritionCard` | 897:3525 | `DraftNutritionCard` (tạm tính, số do DB tính lại khi duyệt) |
| `InstructionStepEditor` | 897:3539 | `InstructionStepEditor` (`ReorderableListView`) |
| `ReviewQueueCard` | 897:3565 | `ReviewQueueCard` |
| `AdminIngredientRow` | 897:3578 | `AdminIngredientRow` |
| `AiReviewPanel` (Chưa chấm / Đang chấm / Đã chấm / Lỗi) | 897:3650 | `AiReviewPanel` (gọi `recipe-review-assist`) |
| `SettingsRow` (Chevron / Switch / Badge / Nguy hiểm) | 897:3695 | `SettingsRow` (`ListTile`) |
| `ProfileHeader` | 897:3714 | `ProfileHeader` |
| `BodyStatsCard` | 897:3745 | `BodyStatsCard` |
| `NavigationBar / Cá nhân` | 897:3747 | `NavigationBar` (tab Cá nhân đang chọn) |
| icon/photo_camera, photo_library, add_photo, drag_indicator, person, logout, verified_user, vpn_key, eco, people, hourglass, check_circle, cancel, visibility, egg | 897:3236 – 897:3278 | Material Icons |

`RecipeCard`, `NavigationBar / Món ăn`, `FavoriteButton` (Sprint 4–6) và `Button / Chính` (Sprint 5) dùng lại, không vẽ lại.

## Quy ước
- **Màu**: 33 token (khung ElytraPalette 824:1497), không thêm token mới. Bản Figma không có màu nào ngoài palette. Font: Be Vietnam Pro.
- **Khung** 390 × 827; khung "toàn trang" cao hơn để thấy hết nội dung cuộn.
- **Hàng chip** (lý do từ chối, bộ lọc) cuộn ngang; chip bị cắt ở mép phải là cố ý.
- **Số liệu dinh dưỡng** của món đóng góp là tạm tính ở app; số chính thức do DB tính khi admin duyệt.
- **Giới tính ở Sửa thể trạng** (`ca-nhan-03`): ảnh vẽ 3 lựa chọn Nam / Nữ / Khác, nhưng app chỉ làm **Nam / Nữ** cho khớp onboarding và công thức BMR (DB tính mọi giá trị khác `female` theo công thức nam). Hồ sơ cũ có `other` thì không chọn sẵn, bắt chọn lại trước khi lưu.
- **Segment Tất cả / Cộng đồng / Yêu thích** (`cong-dong-01`): ảnh vẽ icon (người, tim) ở đoạn đang chọn, nhưng app **không có icon**; đoạn đang chọn chỉ đổi nền và chữ đậm. Lý do: 3 đoạn bằng nhau thì "Yêu thích (n)" kèm tim tràn khỏi nền. Màn 360 với "Yêu thích (12)" chữ đậm vẫn thiếu khoảng 1 px nên chữ thu nhỏ khoảng 99% thay vì bị cắt.
- **Màn trống segment Cộng đồng** (`cong-dong-02`): tiêu đề là "Chưa có món nào được chia sẻ" (ảnh ghi "Chưa có món cộng đồng"); dòng phụ giữ như ảnh.
- **Lỗi back-end** có màn riêng: `VALIDATION_ERROR` (lỗi theo trường), `RATE_LIMITED` (hết lượt gửi), `RECIPE_CHANGED` (bản đã đổi khi duyệt).

## Ảnh màn hình

42 ảnh PNG 2x trong `screens/`, xuất ngày 02/12/2026 từ Figma web (Scripter + "Export 42 layers") **sau** fix-review-2, rồi đổi tên theo cột "Ảnh". Khung 390 × 827 cho ảnh 780 × 1654; khung toàn trang cao hơn (vd. `cong-dong-01` 780 × 2782, `admin-03` 780 × 2828); `components.png` 3088 × 4988. Ảnh chỉ để xem nhanh; cần số đo chính xác thì mở Figma theo node ID.
