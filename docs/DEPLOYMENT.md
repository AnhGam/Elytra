# Triển khai back-end Elytra (Supabase)

## Cần có

- [ ] Supabase CLI (`npx supabase`) và đã đăng nhập (`supabase login`).
- [ ] Project ref của Supabase project mục tiêu.
- [ ] Quyền Owner hoặc Admin trên Supabase project đó.

## Secrets (Edge Functions)

| Secret | Bắt buộc | Ghi chú |
| --- | --- | --- |
| `GEMINI_API_KEY` | Có (cho tính năng AI) | Lấy ở Google AI Studio; thiếu thì app vẫn chạy với thứ tự SQL + câu mẫu |
| `OMNIROUTE_URL` | Không | URL công khai của OmniRoute (Tailscale Funnel, dạng `https://<máy>.<tailnet>.ts.net`). Thiếu → chat gọi thẳng Gemini |
| `OMNIROUTE_API_KEY` | Không | Key riêng cho Elytra trong OmniRoute (chỉ 1 tài khoản, chỉ model chat, có giới hạn lượt/ngày, `no_log`) |
| `OMNIROUTE_MODEL` | Không | Mặc định `agy/gemini-3-flash` (đo 23/11/2026: ~2 s/câu; họ 3.8 mất 14–25 s, quá giờ chờ 5 s) |
| `GEMINI_CHAT_TIMEOUT_MS` | Không | Mức chờ Gemini viết câu trả lời (ms), mặc định 9500 (p95 đo 05/12/2026), kẹp 1000–30000 |
| `OMNIROUTE_TIMEOUT_MS` | Không | Mức chờ OmniRoute (ms), mặc định 3500 (p95 đo 05/12/2026), kẹp 1000–30000 |
| `SUPABASE_URL` | Không cần đặt | Supabase tự cấp cho Edge Function |
| `SUPABASE_ANON_KEY` | Không cần đặt | Supabase tự cấp cho Edge Function |
| `SUPABASE_SERVICE_ROLE_KEY` | Không cần đặt | Supabase tự cấp cho Edge Function |

> OmniRoute chạy trên máy nhóm: chỉ là cấu hình demo. Máy tắt → chat tự dùng Gemini trực tiếp, rồi câu mẫu; không cần sửa gì.

- [ ] Đặt khóa Gemini: `supabase secrets set GEMINI_API_KEY=...`
- [ ] Kiểm tra lại danh sách secret: `supabase secrets list`

## Áp migration

- [ ] Liên kết project: `supabase link --project-ref <ref>`
- [ ] Kiểm tra trạng thái migration (cột local và remote phải khớp): `supabase migration list --linked`
- [ ] Chạy thử trước khi đẩy: `supabase db push --linked --dry-run`
- [ ] Đẩy migration lên database: `supabase db push --linked`

## Deploy Edge Functions

Lưu ý: `recommend-ai` và `recipe-review-assist` dùng chung `supabase/functions/_shared/`, sửa `_shared/` thì phải deploy lại cả hai hàm.

- [ ] `supabase functions deploy calculate-bmr-tdee --project-ref <ref>`
- [ ] `supabase functions deploy meal-logs --project-ref <ref>`
- [ ] `supabase functions deploy recommend-ai --project-ref <ref>`
- [ ] `supabase functions deploy recipe-review-assist --project-ref <ref>`

## Cấu hình sau khi deploy

- [ ] Thêm tài khoản admin (chạy trong Supabase Dashboard → SQL Editor):

```sql
insert into admins (user_id, note) values ('<uuid>', '<ghi chú>');
```

- [ ] Kiểm tra gốc URL dùng để kiểm ảnh: chạy `select * from app_config;` — giá trị `storage_public_base` phải là `https://<ref>.supabase.co`. Nếu đổi project thì cập nhật:

```sql
update app_config set value = 'https://<ref>.supabase.co' where key = 'storage_public_base';
```

- [ ] Xác nhận các bucket Storage `recipe-images`, `recipe-videos`, `user-recipe-images` đã có sẵn (tạo qua migration).

## Kiểm tra sau deploy

- [ ] Chạy 3 bộ test E2E trên Supabase thật (tự tạo và xóa user tạm):

```powershell
$env:SUPABASE_URL="https://<ref>.supabase.co"; $env:ANON_KEY="..."; $env:SERVICE_ROLE_KEY="..."
node supabase/scripts/test_rls_matrix_e2e.mjs
node supabase/scripts/test_recommend_ai_e2e.mjs
node supabase/scripts/test_community_admin_e2e.mjs
```

- [ ] Kiểm tra Storage và bảng `recipes` không còn dữ liệu test (`created_by is not null` phải rỗng nếu chưa có món cộng đồng thật).

## CI/CD

- [ ] `backend-tests.yml`: chạy test back-end (unit + dựng lại DB bằng PGlite) ở mọi PR vào `main`.
- [ ] `api-release.yml`: phát hành tài liệu API lên GitHub Releases tag `api-latest` khi push `main`, chỉ chạy khi `backend-tests.yml` qua.
- [ ] `security-audit.yml`: quét secret, kiểm tra bảo mật RLS/schema và `flutter analyze`.
- [ ] `keep-supabase-alive.yml`: ping 2 ngày/lần để dự án gói miễn phí không bị tạm dừng; cần đặt 2 secret `SUPABASE_URL` và `SUPABASE_PUBLISHABLE_KEY` trên GitHub.

## Sao lưu

- Sao lưu tự động: workflow `db-backup.yml` chạy vào 2:00 sáng thứ Hai giờ VN; chạy tay tại GitHub → Actions → Weekly DB Backup → Run workflow.
- [ ] Thiết lập 1 lần: thêm GitHub secret `SUPABASE_ACCESS_TOKEN` (tạo tại https://supabase.com/dashboard/account/tokens); tùy chọn thêm `SUPABASE_DB_PASSWORD`. Lệnh: `gh secret set SUPABASE_ACCESS_TOKEN -R AnhGam/Elytra` (dán token khi được hỏi).
- Nơi lưu: bucket riêng tư `db-backups`, thư mục `YYYY-MM-DD_HHMM/` gồm `schema.sql.gz`, `data.sql.gz`, `auth_data.sql.gz`; giữ 8 bản mới nhất. Xem/tải tại Dashboard → Storage → `db-backups`.
- KHÔNG gồm: file ảnh/video trong Storage; nếu project bị xóa thì mất luôn bản sao lưu (do lưu cùng project) — muốn an toàn hơn thì tải bản mới nhất về máy định kỳ.
- Khôi phục (vào project mới hoặc sau sự cố): giải nén các file `.gz`, rồi chạy `psql "<connection string>" -f schema.sql`, sau đó `auth_data.sql`, rồi `data.sql`; connection string lấy tại Dashboard → Connect.
- Chạy tay trên máy: cần Supabase CLI 2.122.0 (bản đã kiểm), Docker Desktop đang chạy, `supabase login`, `supabase link`, rồi `bash supabase/scripts/backup_db.sh`.

## Giới hạn gói miễn phí cần biết

- [ ] Không có sao lưu tự động của Supabase trên gói miễn phí → dự án tự sao lưu hằng tuần (mục Sao lưu).
- [ ] Dự án bị tạm dừng nếu 7 ngày không có truy vấn.
- [ ] Hạn mức Gemini miễn phí chưa công bố rõ, app tự chuyển sang câu mẫu khi hết hoặc lỗi.

## Build APK (GitHub Actions `android-apk.yml`)

- **PR vào `main`**: build kiểm tra, tải APK ở tab Actions → Artifacts (14 ngày).
- **Push `main`**: cập nhật Release `nightly` (pre-release) với APK mới nhất.
- **Tag `v*`** (vd `git tag v1.0.0 && git push origin v1.0.0`): Release chính thức, `versionName` = số trong tag.
- `versionCode` = `github.run_number` (luôn tăng → cài đè được bản cũ).
- 2 file mỗi lần build: `elytra-<ver>-universal.apk` (mọi máy) và `elytra-<ver>-arm64-v8a.apk` (máy 64-bit, nhẹ hơn).
- `env.json` tạo lúc build từ secrets `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`. Hai giá trị này là thông tin công khai (vẫn đọc được từ APK); bảo mật dựa vào RLS, không dựa vào việc giấu key.
- Ký app: secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`. Bản gốc keystore + mật khẩu giữ ngoài repo (người phụ trách: Minh Anh). **Mất keystore = không cập nhật đè app được nữa.** Build trên máy không có `android/key.properties` thì release ký bằng debug key.
- Đổi keystore: `base64 -w0 file.jks | gh secret set ANDROID_KEYSTORE_BASE64` và đặt lại 3 secret mật khẩu/alias.

### Việc còn lại: bật R8 (thu gọn code)

`isMinifyEnabled`/`isShrinkResources` đang tắt (`app/android/app/build.gradle.kts`). Trước khi bật, build bản có R8 rồi thử trên **máy Android thật** đủ các luồng sau, không được crash hay lỗi im lặng:
1. Mở app lần đầu, khai báo thể trạng, tắt hẳn app rồi mở lại: bản khai báo còn (`flutter_secure_storage`).
2. Đăng ký, đăng nhập, quên mật khẩu (mở link reset từ email), đăng xuất.
3. Dashboard, ghi bữa ăn, nhật ký, biểu đồ.
4. Chat AI: gợi ý, đổi món, cách nấu, "Ăn món này" với món gợi ý 0,5 phần.
5. Cộng đồng: chọn ảnh, gửi món; Admin: duyệt món, sửa nguyên liệu.
6. Mục Cá nhân khi bật chế độ máy bay: vẫn hiện số.
Nếu có lỗi, thêm luật giữ code vào `app/android/app/proguard-rules.pro` hoặc giữ R8 tắt.
