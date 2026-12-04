# Kiểm thử Trợ lý AI / Chat — 05/12/2026

Bộ test: `docs/test-cases/ai-chatbot.md` (196 test: 153 tự chạy bằng `supabase/scripts/test_ai_matrix.mjs`, 20 so trên giao diện, 5 bấm tay Android, còn lại unit). Đo độ trễ: `supabase/scripts/measure_ai_latency.mjs`.
Chế độ **G** = chỉ Google AI (OmniRoute tắt), **O** = OmniRoute bật.

## 1. Lỗi gốc (03/12/2026)

Người dùng gõ "Cho tôi cách làm món Gà kho măng tươi đi." sau khi được gợi ý món khác → nhận công thức **món đang gợi ý**, kèm "AI đang bận".

| Nguyên nhân | Bằng chứng | Đã sửa |
| --- | --- | --- |
| BE bỏ qua tên món trong câu, luôn lấy món số 1 lượt gợi ý gần nhất | Nhóm C đỏ 15/15 trên code cũ (cả G và O): hỏi "Gà kho măng tươi" → nhận "Bún riêu cua đồng hải sản" | Tìm món theo tên (bỏ dấu, tên dài nhất thắng), "món thứ 2", báo "chưa có công thức" kèm món gần giống, không bao giờ trả nhầm món |
| "AI đang bận": OmniRoute tắt + Gemini quá mức chờ 6,5 s | 3/3 lượt ngày 03/12 có `chat_error` = `omniroute: dns error; gemini: timeout`. Đo 180 lượt: **21 % lượt Gemini > 6,5 s** | Mức chờ chốt theo số đo (mục 3) |

## 2. Kết quả trước / sau

| Lần chạy | Đạt | Lỗi | Câu mẫu ("AI đang bận") | p95 thời gian |
| --- | --- | --- | --- | --- |
| G, code cũ (`ai-chatbot-run-…-G-baseline.md`) | 132 | 20 | 31/90 (34 %) | 9,0 s |
| O, code cũ (`…-O-baseline.md`) | 148 | 19 | 0/90 | 5,2 s |
| G, bản sửa (`…-G-fix3.md`, `…-G-fix4.md`) | 200 (+79 chạy lại D, E) | 1 → 0 | 1/96 (Gemini 503) | — |
| O, bản sửa cuối (`…-O-final.md`, `…-O-final-C.md`) | 199 (+25 nhóm C) | **0** | 0/96 | 4,5 s |
| G, bản sửa cuối (`…-G-final.md`) | 133 | 3 (lỗi script, đã sửa; `…-G-final-F.md` 11/0) | 92/96 — **Gemini hết hạn mức ngày** (HTTP 429), câu mẫu chạy đúng | — |

Không còn test nào chấm tay (17 test "cần chấm" đã thành luật tự kiểm).

## 3. Mức chờ AI (đo 300 lượt, 2 khung giờ 01:39–02:00 và 03:44–03:57) — `ai-latency-2026-12-05.md`

| Nguồn | p50 | p90 | p95 | max | Vượt 6,5 s | Vượt 9,5 s |
| --- | --- | --- | --- | --- | --- | --- |
| Gemini `gemini-flash-lite-latest` (180 lượt) | 3,3 s | 8,0 s | 9,0 s | 15,7 s | 21,1 % | ~4 % |
| OmniRoute `agy/gemini-3-flash` (120 lượt) | 2,0 s | — | 3,1 s | 4,4 s | — | — |

Chốt (p95 làm tròn lên 0,5 s): **Gemini 9,5 s** (cũ 6,5 s), **OmniRoute 3,5 s** (cũ 5 s; giảm thời gian treo khi máy nhóm tắt — Funnel không báo lỗi ngay mà treo tới hết mức chờ). Xấu nhất người dùng chờ ≈ 21 s. Gemini còn lỗi 503 "high demand" ~4–8 % lượt (phía Google, tăng mức chờ không cứu được).

## 4. Các lỗi BE khác tìm ra và đã sửa

| Mã test | Lỗi | Sửa |
| --- | --- | --- |
| J-02 | Response "Ăn món này" không có `replayed` (app đọc trường này) | Trả `replayed` ở gốc |
| F-08 | AI bỏ sót dị ứng khi trả lời dinh dưỡng | Server tự thêm dòng dị ứng nếu thiếu |
| K-03 | AI viết số kcal người dùng tự nêu ("lệch 10 kcal", thật 5,9) | Số kcal không có trong dữ liệu → dùng câu mẫu (`chat_error: invalid_numbers`) |
| E-06, E-07 | `•` giữa đoạn, `*nghiêng*`, số kiểu Anh `195.9` | Server chuẩn hóa: `•` đầu dòng, chỉ `**`, `195,9` |
| E-11, E-12 | Không xác nhận đổi món / thiếu câu nhắc ngân sách | Server chèn câu khi AI thiếu |
| F-05 | Dữ liệu bước nấu bị cắt ("Lột vỏ tôm...") → AI tự viết tiếp | Prompt cấm viết tiếp, nhắc xem video |
| C-19 | "Món thứ 2 nấu sao?" → món số 1 | Hiểu "món thứ / số N" |
| C-20, C-25 | Gõ đúng tên món muốn ăn không được ưu tiên; câu phủ định | Món hợp lệ (qua lọc dị ứng, calo, ăn chay) lên đầu; "không muốn ăn X" thì không |
| C-21…C-24 | "Món này có tốt cho bà bầu không?" bị coi là tên món (lỗi phát sinh khi sửa, edge-case-hunter tìm ra) | Chỉ báo "chưa có công thức" khi mô hình quyết định nói có tên món, hoặc cụm từ khớp gần tên món thật |
| L-01 | 3 request song song cùng phiên → lịch sử xen kẽ sai thứ tự | Ghi cặp user/assistant bằng 1 lệnh |
| EC-02 | Danh sách tên món bị cắt ở 1000 dòng | Đọc theo trang |

## 5. Lỗi phía app (FE) — để người làm app sửa, BE không đụng

So trên app bản web (Chrome, 412×915), tài khoản test tạm, dữ liệu đối chiếu bằng `chat_messages`.

| # | Lỗi | Bằng chứng | Vị trí |
| --- | --- | --- | --- |
| 1 | Sau câu trả lời cách nấu / dinh dưỡng món A, chip "Ăn món này" / "Dinh dưỡng" / "Đổi món khác" vẫn nhắm **món trên thẻ cũ** | Hỏi "Gà kho măng tươi" xong bấm "Dinh dưỡng" → trả lời về "Sườn chay rim mặn ngọt". "Ăn món này" sẽ ghi nhầm món | `app/lib/features/chat/chat_controller.dart`: nhánh `AnsweredReply` không cập nhật `_currentRecipe` |
| 2 | Link video trong câu trả lời là chữ thường, không bấm được | Câu trả lời cách nấu "Tôm rim mặn ngọt…" có `https://www.youtube.com/watch?v=…` | `markdown_lite.dart` |
| 3 | Dải ngân sách sau "Ăn món này" ghi "đã ghi 167 kcal", mở lại Chat thành "khoảng 183 kcal" | Ảnh trước / sau khi tải lại | chưa xác định (cần xem cách app gọi `meal_calorie_budget` cho bữa đã ghi) |

Đã kiểm đạt trên giao diện: mở Chat không tự gửi request; thẻ món khớp server; Markdown; "AI đang bận" chỉ hiện khi câu mẫu; "chưa có công thức"; món gần giống; đổi món; câu ngoài phạm vi; `<script>` hiện nguyên văn; Ăn món này; mở lại lịch sử; xóa lịch sử (chỉ của mình, nhật ký giữ nguyên); 429 khóa nút + giờ thử lại; mất mạng → Gửi lại, không gửi trùng; đạt mục tiêu calo; đổi bữa.

## 6. Còn lại / lưu ý

- **Hạn mức Gemini free**: `gemini-flash-lite-latest` ~500 lượt/ngày; chạy full bộ test chế độ G tốn ~100 lượt, đo độ trễ ~90 lượt. Mỗi ngày chỉ nên chạy full chế độ G 2–3 lần. Hết hạn mức → app vẫn chạy bằng câu mẫu (đã kiểm).
- **Dữ liệu món**: 17/47 món chỉ có 1 bước nấu và bị cắt ("..."). Cần crawl lại bước nấu.
- 5 test bấm tay trên Android (nhóm M) chưa chạy: máy dev không có Android SDK.
- Chạy lại: `node --env-file=../.elytra-test.env supabase/scripts/test_ai_matrix.mjs --mode G|O` (file env ngoài repo: `SUPABASE_URL`, `ANON_KEY`, `SERVICE_ROLE_KEY`, `OMNI_PUBLIC_URL`).
