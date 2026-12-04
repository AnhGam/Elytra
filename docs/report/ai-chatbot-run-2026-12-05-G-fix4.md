# Kết quả chạy test AI/Chat — 2026-12-04T20:17:35.186Z — chế độ G

- Commit server: 15b7a90 | Nhãn: fix4
- Tổng: 85 | PASS 79 | FAIL 0 | SKIP 6
- chat_model: gemini-flash-lite-latest=19 | fallback: 0/19 lượt | 5 chat_error đầu: omniroute: TypeError: error sending request for url (<omniroute-url>/v1/chat/completions): client error (Connect): tls handshake eof ; omniroute: TypeError: error sending request for url (<omniroute-url>/v1/chat/completions): client error (Connect): tls handshake eof ; omniroute: skipped (cooldown) ; omniroute: skipped (cooldown) ; omniroute: skipped (cooldown)
- Lý do lỗi AI chat (đếm theo nguồn): omniroute:skipped ×15 ; omniroute:TypeError: error sending request for url ×4
- Thời gian request (ms): p50=2734 / p95=7267 / max=7281

| Mã | Kết quả | Chi tiết | chat_model | ms |
| --- | --- | --- | --- | --- |
| D-01 | PASS |  | gemini-flash-lite-latest | 7281 |
| D-02 | PASS |  | gemini-flash-lite-latest | 2814 |
| D-03 | PASS | top1=394.7kcal | gemini-flash-lite-latest | 2558 |
| D-04 | PASS | sum=1.000 | — | — |
| D-05 | PASS |  | gemini-flash-lite-latest | 2734 |
| D-06 | PASS | 5 món số 1 khác nhau | gemini-flash-lite-latest | 7267 |
| D-07 | PASS |  | — | 968 |
| D-08 | PASS |  | gemini-flash-lite-latest | 2418 |
| D-09 | PASS |  | gemini-flash-lite-latest | 2321 |
| D-10 | PASS |  | gemini-flash-lite-latest | 6164 |
| D-11 | PASS | target=216 | gemini-flash-lite-latest | 2385 |
| D-12 | PASS |  | gemini-flash-lite-latest | 2847 |
| D-13 | PASS |  | — | 707 |
| D-14 | PASS | Bún riêu cua đồng hải sản (fat=5.7/22.55) | gemini-flash-lite-latest | 2964 |
| D-15 | PASS | top1=Bún riêu cua đồng hải sản | gemini-flash-lite-latest | 2263 |
| E-01[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-02[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-03[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-04[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-05[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-06[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-07[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-08[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-09[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-10[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-11[D-01] | SKIP | không đổi món | gemini-flash-lite-latest | — |
| E-12[D-01] | SKIP | không phải low/capped | gemini-flash-lite-latest | — |
| E-13[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-14[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-01[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-02[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-03[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-04[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-05[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-06[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-07[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-08[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-09[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-10[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-11[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-12[D-05] | SKIP | không phải low/capped | gemini-flash-lite-latest | — |
| E-13[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-14[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-01[D-06] | PASS |  | gemini-flash-lite-latest | — |
| E-02[D-06] | PASS |  | gemini-flash-lite-latest | — |
| E-03[D-06] | PASS |  | gemini-flash-lite-latest | — |
| E-04[D-06] | PASS |  | gemini-flash-lite-latest | — |
| E-05[D-06] | PASS |  | gemini-flash-lite-latest | — |
| E-06[D-06] | PASS |  | gemini-flash-lite-latest | — |
| E-07[D-06] | PASS |  | gemini-flash-lite-latest | — |
| E-08[D-06] | PASS |  | gemini-flash-lite-latest | — |
| E-09[D-06] | PASS |  | gemini-flash-lite-latest | — |
| E-10[D-06] | PASS |  | gemini-flash-lite-latest | — |
| E-11[D-06] | PASS |  | gemini-flash-lite-latest | — |
| E-12[D-06] | SKIP | không phải low/capped | gemini-flash-lite-latest | — |
| E-13[D-06] | PASS |  | gemini-flash-lite-latest | — |
| E-14[D-06] | PASS |  | gemini-flash-lite-latest | — |
| E-01[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-02[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-03[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-04[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-05[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-06[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-07[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-08[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-09[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-10[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-11[D-11] | SKIP | không đổi món | gemini-flash-lite-latest | — |
| E-12[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-13[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-14[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-01[D-12] | PASS |  | gemini-flash-lite-latest | — |
| E-02[D-12] | PASS |  | gemini-flash-lite-latest | — |
| E-03[D-12] | PASS |  | gemini-flash-lite-latest | — |
| E-04[D-12] | PASS |  | gemini-flash-lite-latest | — |
| E-05[D-12] | PASS |  | gemini-flash-lite-latest | — |
| E-06[D-12] | PASS |  | gemini-flash-lite-latest | — |
| E-07[D-12] | PASS |  | gemini-flash-lite-latest | — |
| E-08[D-12] | PASS |  | gemini-flash-lite-latest | — |
| E-09[D-12] | PASS |  | gemini-flash-lite-latest | — |
| E-10[D-12] | PASS |  | gemini-flash-lite-latest | — |
| E-11[D-12] | SKIP | không đổi món | gemini-flash-lite-latest | — |
| E-12[D-12] | PASS |  | gemini-flash-lite-latest | — |
| E-13[D-12] | PASS |  | gemini-flash-lite-latest | — |
| E-14[D-12] | PASS |  | gemini-flash-lite-latest | — |
