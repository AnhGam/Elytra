# Sprint 6 – Thiết kế Chat AI & Món yêu thích

- Nguồn: Figma **Elytra**, Section "Sprint 6 – Chat AI & Yêu thích" (893:4371). Section nằm trên trang "Sprint 5 – Dashboard & Nhật ký" (865:2) vì gói Starter chỉ có 3 trang. Link: https://www.figma.com/design/pXJPotFfWA1Xmsottbf0mX/Elytra?node-id=893-4371
- Kế hoạch, quyết định, API: `sprint6-task6-phan-tich-chat-ai-yeu-thich.md` (project "Đồ án 1"); `docs/api-contract.md` mục 2, 4.4, 5.1, 5.2.
- Script dựng Figma: `Claude outputs/figma-plugin-sprint6/` (đã qua review 2, 30/11/2026).
- Ảnh màn hình: `screens/` (PNG 2x), tên file ghi ở cột đầu bảng Khung.

## Lưu ý về ảnh món
Mọi ảnh món trong Figma dùng chung **1 ảnh minh hoạ** (file chỉ có ảnh này, lấy từ Sprint 4). Ảnh chỉ để giữ chỗ:
- **Không** lấy ảnh này làm asset.
- Trong app, ảnh món lấy từ `image_url` của API: `suggested_recipes[].image_url` khi chat, `recipes.image_url` khi khôi phục phiên và ở danh sách Yêu thích.
- `image_url` null hoặc lỗi tải: dùng placeholder giống `RecipeCard` Sprint 4.

## Khung

| Ảnh | Khung Figma | Node |
|---|---|---|
| `components.png` | Components – Sprint 6 | 893:4372 |
| `chat-00a-lan-dau.png` | ChatScreen – 00a Lần đầu (chưa có phiên) | 893:4540 |
| `chat-00b-dang-tai-lich-su.png` | ChatScreen – 00b Đang tải lịch sử | 893:4590 |
| `chat-00c-da-khoi-phuc-phien-cu.png` | ChatScreen – 00c Đã khôi phục phiên cũ | 893:4643 |
| `chat-00d-khong-tai-duoc-lich-su.png` | ChatScreen – 00d Không tải được lịch sử | 893:4751 |
| `chat-00e-menu-dang-mo.png` | ChatScreen – 00e Menu ⋮ đang mở | 893:4810 |
| `chat-00f-xac-nhan-xoa-lich-su.png` | ChatScreen – 00f Xác nhận xoá lịch sử | 893:4929 |
| `chat-01-dang-cho-tra-loi.png` | ChatScreen – 01 Đang chờ trả lời | 893:5046 |
| `chat-02-co-goi-y-toan-trang.png` | ChatScreen – 02 Có gợi ý (toàn trang, cao 1194) | 893:5107 |
| `chat-03-goi-y-mon-nhe-low-capped.png` | ChatScreen – 03 Gợi ý món nhẹ (low · capped) | 893:5244 |
| `chat-04-dat-muc-tieu.png` | ChatScreen – 04 Đạt mục tiêu (goal_reached) | 893:5349 |
| `chat-05-het-mon-hop-le.png` | ChatScreen – 05 Hết món hợp lệ | 893:5404 |
| `chat-06-tra-loi-dinh-duong.png` | ChatScreen – 06 Trả lời Dinh dưỡng | 893:5466 |
| `chat-07-tra-loi-cach-nau.png` | ChatScreen – 07 Trả lời Cách nấu | 893:5548 |
| `chat-08-fallback-ai-dang-ban.png` | ChatScreen – 08 Fallback (AI đang bận) | 893:5606 |
| `chat-09-ngoai-pham-vi.png` | ChatScreen – 09 Ngoài phạm vi (out_of_scope) | 893:5668 |
| `chat-10-sau-khi-an-mon-nay.png` | ChatScreen – 10 Sau khi Ăn món này (Hoàn tác) | 893:5734 |
| `chat-11-het-luot-hoi-429.png` | ChatScreen – 11 Hết lượt hỏi (429) | 893:5846 |
| `chat-12-mat-mang.png` | ChatScreen – 12 Mất mạng (Gửi lại) | 893:5936 |
| `chat-13-chua-co-ho-so.png` | ChatScreen – 13 Chưa có hồ sơ (PROFILE_NOT_FOUND) | 893:6006 |
| `chat-14-cho-lau.png` | ChatScreen – 14 Chờ lâu (> 8 giây) | 893:6044 |
| `chat-15-chon-bua-sheet.png` | ChatScreen – 15 Chọn bữa (sheet) | 893:6106 |
| `fav-01-co-mon.png` | RecipeSearchScreen – Yêu thích – Có món | 893:6198 |
| `fav-02-trong.png` | RecipeSearchScreen – Yêu thích – Trống | 893:6366 |
| `fav-03-dang-tai.png` | RecipeSearchScreen – Yêu thích – Đang tải | 893:6421 |
| `fav-04-mat-mang.png` | RecipeSearchScreen – Yêu thích – Mất mạng | 893:6480 |
| `detail-nut-yeu-thich.png` | RecipeDetailScreen – Nút yêu thích (bổ sung) | 893:6537 |

## Component

| Component | Node | Gợi ý widget Flutter |
|---|---|---|
| `FavoriteButton` (Trạng thái Chưa thích / Đã thích × Nền Sáng / Ảnh) | 893:4427 | `FavoriteButton` (IconButton, vùng chạm 48, Semantics) |
| `ActionChip` (Kiểu Chính / Phụ) | 893:4441 | `FilledButton.icon` / `OutlinedButton.icon` cao 40 |
| `QuickChip` | 893:4447 | `ActionChip` trong hàng cuộn ngang |
| `Avatar / Trợ lý` | 893:4453 | `CircleAvatar` 28, nền `primaryContainer` |
| `TypingIndicator` | 893:4458 | 3 chấm nhấp nháy |
| `BudgetStrip` (Bình thường / Nhắc / Đạt mục tiêu) | 893:4482 | `BudgetStrip` |
| `ChatInput` (Thường / Có chữ / Khoá) | 893:4508 | `ChatInput` |
| `SuggestionCard` | 893:4538 | `SuggestionCard` |
| icon/send, favorite, favorite_border, more_vert, info, auto_awesome, refresh, swap_horiz, menu_book, lock, tune | 893:4378 – 893:4408 | Material Icons |

`RecipeCard`, `NavigationBar / Món ăn`, `FAB / Trợ lý AI` (Sprint 4) và `Button / Chính` (Sprint 5) dùng lại, không vẽ lại.

## Quy ước
- **Màu**: 31 token cũ + 2 token mới `favorite` #EC4899, `favorite-container` #FCE7F3 (khung ElytraPalette 824:1497). Bản Figma không có màu nào nằm ngoài palette. Font: Be Vietnam Pro.
- **Bubble**:
  - Người dùng: nền `primaryDark`, chữ trắng, bo 18/18/4/18, rộng tối đa 250.
  - Trợ lý: nền `surface`, viền `outline`, bo 18/18/18/4, rộng tối đa 300, có avatar 28 bên trái. Markdown chỉ dùng **đậm**, "• " và "1. ".
- **Hàng chip gợi ý** cuộn ngang. Chip thứ 3 bị cắt ở mép phải là cố ý, để báo còn cuộn được.
- **Thẻ món**: số liệu lấy từ JSON. `match_reason` là dòng phụ; thẻ khôi phục từ lịch sử ẩn dòng này và nhãn "Elytra chọn". Nhóm hành động 2 × 2 chỉ có ở lượt gợi ý mới nhất trong hôm nay.
- **Fallback**: ghi chú ⓘ "AI đang bận, đây là thông tin từ dữ liệu Elytra." (`textMuted`, 12).
- **Khoá** (429, chưa có hồ sơ): chip mờ 40 %, ô nhập chuyển biến thể Khoá.
- **Dữ liệu mẫu** khớp Sprint 5: mục tiêu 1.968 kcal, đã nạp 1.152 kcal, còn 816 kcal. Bữa tối khoảng 612 kcal (816 × 30 / 40).

## Ảnh màn hình

27 ảnh PNG 2x trong `screens/`, xuất ngày 30/11/2026 từ Figma web, **sau** khi chạy fix-review-2. Khung màn hình 390 × 827 cho ảnh 780 × 1654; khung 02 "toàn trang" cho ảnh 780 × 2388. Ảnh chỉ để xem nhanh; cần số đo chính xác thì mở Figma theo node ID.
