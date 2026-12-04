# Kết quả chạy test AI/Chat — 2026-12-04T21:15:16.703Z — chế độ G

- Commit server: 15b7a90 | Nhãn: final-F
- Tổng: 12 | PASS 11 | FAIL 0 | SKIP 1
- chat_model: null=5 | fallback: 5/5 lượt | 5 chat_error đầu: omniroute: TypeError: error sending request for url (<omniroute-url>/v1/chat/completions): client error (Connect): tls handshake eof; gemini: HTTP 429: {
  "error": {
    "code": 429,
 ; omniroute: TypeError: error sending request for url (<omniroute-url>/v1/chat/completions): client error (Connect): tls handshake eof; gemini: HTTP 429: {
  "error": {
    "code": 429,
 ; omniroute: TypeError: error sending request for url (<omniroute-url>/v1/chat/completions): client error (Connect): tls handshake eof; gemini: HTTP 429: {
  "error": {
    "code": 429,
 ; omniroute: TypeError: error sending request for url (<omniroute-url>/v1/chat/completions): client error (Connect): tls handshake eof; gemini: HTTP 429: {
  "error": {
    "code": 429,
 ; omniroute: skipped (cooldown); gemini: HTTP 429: {
  "error": {
    "code": 429,
    "message": "You exceeded your current quota, please check your plan and billing details. For more information on th
- Lý do lỗi AI chat (đếm theo nguồn): gemini:HTTP 429: {
  "error": {
    "code": 429,
    "messag ×5 ; omniroute:TypeError: error sending request for url ×4 ; omniroute:skipped ×1
- Thời gian request (ms): p50=1406 / p95=5734 / max=5734

| Mã | Kết quả | Chi tiết | chat_model | ms |
| --- | --- | --- | --- | --- |
| F-01 | PASS |  | — | 1486 |
| F-02 | PASS |  | — | — |
| F-03 | PASS |  | — | — |
| F-04 | PASS | bước=[1,2,3,4,5,6,7,8,9] | — | — |
| F-05 | PASS | steps=1 | — | 1406 |
| F-06 | PASS | len=2244 | — | — |
| F-07 | PASS |  | — | 5734 |
| F-08 | PASS | allergens=Hải sản (Tôm, Cua, Mực, Cá) | — | 1443 |
| F-09 | PASS | recipe=Chè đậu trắng | — | 931 |
| F-10 | SKIP | cả 2 lượt dùng câu mẫu | — | — |
| F-11 | PASS | ing=19, steps=9 | — | — |
| F-12 | PASS |  | — | 559 |
