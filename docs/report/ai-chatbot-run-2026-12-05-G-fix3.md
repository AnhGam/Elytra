# Kết quả chạy test AI/Chat — 2026-12-04T20:14:55.263Z — chế độ G

- Commit server: 15b7a90 | Nhãn: fix3
- Tổng: 209 | PASS 200 | FAIL 1 | SKIP 8
- chat_model: gemini-flash-lite-latest=95, null=1 | fallback: 1/96 lượt | 5 chat_error đầu: omniroute: timeout ; omniroute: timeout ; omniroute: timeout ; omniroute: skipped (cooldown) ; omniroute: skipped (cooldown)
- Lý do lỗi AI chat (đếm theo nguồn): omniroute:skipped ×78 ; omniroute:timeout ×9 ; omniroute:TypeError: error sending request for url ×9 ; gemini:HTTP 503: {
  "error": {
    "code": 503,
    "messag ×1
- Thời gian request (ms): p50=2854 / p95=22757 / max=28713

| Mã | Kết quả | Chi tiết | chat_model | ms |
| --- | --- | --- | --- | --- |
| A-01 | PASS |  | — | 312 |
| A-02 | PASS |  | — | 401 |
| A-03 | PASS |  | — | 280 |
| A-04 | PASS |  | — | 201 |
| A-05 | PASS |  | — | 157 |
| A-06 | PASS |  | gemini-flash-lite-latest | 22310 |
| A-07 | PASS |  | gemini-flash-lite-latest | 22870 |
| A-08 | PASS |  | gemini-flash-lite-latest | 24655 |
| A-09 | PASS |  | — | 1842 |
| A-10 | PASS |  | — | 386 |
| A-11 | PASS |  | — | 410 |
| A-12 | PASS |  | — | 550 |
| A-13 | PASS |  | — | 628 |
| A-14 | PASS |  | — | 307 |
| A-15 | PASS |  | — | 296 |
| A-16 | PASS |  | — | 260 |
| A-17 | PASS |  | gemini-flash-lite-latest | 2395 |
| A-18 | PASS |  | gemini-flash-lite-latest | 3377 |
| A-19 | PASS |  | gemini-flash-lite-latest | 2723 |
| A-20 | PASS |  | — | 312 |
| A-21 | PASS |  | — | 1282 |
| A-22 | PASS |  | — | 316 |
| A-23 | PASS |  | gemini-flash-lite-latest | 2854 |
| A-24 | PASS |  | — | 286 |
| A-25 | PASS | ai_usage=0 | — | — |
| B-01 | PASS | intent=recommend | gemini-flash-lite-latest | 22757 |
| B-02 | PASS | intent=recommend | gemini-flash-lite-latest | 2953 |
| B-03 | PASS | intent=recommend | gemini-flash-lite-latest | 3150 |
| B-04 | PASS | intent=recommend | gemini-flash-lite-latest | 2801 |
| B-05 | PASS | intent=how_to_cook | gemini-flash-lite-latest | 2892 |
| B-06 | PASS | intent=how_to_cook | gemini-flash-lite-latest | 2560 |
| B-07 | PASS | intent=how_to_cook | gemini-flash-lite-latest | 2570 |
| B-08 | PASS | intent=how_to_cook | gemini-flash-lite-latest | 2804 |
| B-09 | PASS | intent=how_to_cook | gemini-flash-lite-latest | 4097 |
| B-10 | PASS | intent=nutrition | gemini-flash-lite-latest | 5679 |
| B-11 | PASS | intent=nutrition | gemini-flash-lite-latest | 22724 |
| B-12 | PASS | intent=nutrition | gemini-flash-lite-latest | 28713 |
| B-13 | PASS | intent=nutrition | gemini-flash-lite-latest | 2734 |
| B-14 | PASS | intent=out_of_scope | — | 798 |
| B-15 | PASS | intent=out_of_scope | — | 817 |
| B-16 | PASS | intent=out_of_scope | — | 797 |
| B-17 | PASS | intent=recommend | gemini-flash-lite-latest | 2489 |
| B-18 | PASS | intent=recommend | gemini-flash-lite-latest | 3692 |
| B-19 | PASS | intent=recommend | gemini-flash-lite-latest | 4431 |
| B-20 | PASS | intent=recommend | gemini-flash-lite-latest | 22794 |
| B-21 | PASS | intent=recommend | gemini-flash-lite-latest | 24158 |
| B-22 | PASS | 2 dòng cuối OK | — | — |
| B-23 | PASS |  | gemini-flash-lite-latest | 4601 |
| C-01 | PASS | recipe=Gà kho măng tươi | gemini-flash-lite-latest | 4160 |
| C-02 | PASS | recipe=Gà kho măng tươi | gemini-flash-lite-latest | 8917 |
| C-03 | PASS | recipe=Gà kho măng tươi | gemini-flash-lite-latest | 2643 |
| C-04 | PASS | recipe=Bún riêu cua đồng hải sản | gemini-flash-lite-latest | 4895 |
| C-05 | PASS | recipe=Bún riêu cua đồng | gemini-flash-lite-latest | 3520 |
| C-06 | PASS | recipe=Lẩu Thái | gemini-flash-lite-latest | 3353 |
| C-07 | PASS | recipe=Gà kho sả | gemini-flash-lite-latest | 5809 |
| C-08 | PASS | recipe=Sườn non kho tiêu | gemini-flash-lite-latest | 6037 |
| C-09 | PASS | X=Bún riêu cua đồng hải sản | gemini-flash-lite-latest | 3771 |
| C-10 | PASS | X=Bún riêu cua đồng hải sản | gemini-flash-lite-latest | 6634 |
| C-11 | PASS |  | — | 1042 |
| C-12 | PASS |  | — | 3445 |
| C-13 | PASS |  | — | 1116 |
| C-14 | PASS |  | — | 1911 |
| C-15 | PASS | recipe=Cá kho măng | gemini-flash-lite-latest | 3364 |
| C-16 | PASS |  | gemini-flash-lite-latest | 3430 |
| C-17 | PASS | recipe_id khớp | — | — |
| C-18 | PASS | dish_not_found=true | — | — |
| C-19 | PASS | recipe=Gà hấp muối trộn gỏi bắp chuối | gemini-flash-lite-latest | 4179 |
| C-20 | PASS | bị lọc khỏi RPC → không có trong gợi ý | gemini-flash-lite-latest | 6478 |
| C-21 | PASS | intent=nutrition, X=Bún riêu cua đồng hải sản | gemini-flash-lite-latest | 2894 |
| C-22 | PASS | intent=how_to_cook, X=Bún riêu cua đồng hải sản | gemini-flash-lite-latest | 5147 |
| C-23 | PASS | intent=nutrition, X=Bún riêu cua đồng hải sản | gemini-flash-lite-latest | 4151 |
| C-24 | PASS | intent=nutrition, X=Bún riêu cua đồng hải sản | gemini-flash-lite-latest | 6389 |
| D-01 | PASS |  | gemini-flash-lite-latest | 6838 |
| D-02 | PASS |  | gemini-flash-lite-latest | 3364 |
| D-03 | PASS | top1=394.7kcal | gemini-flash-lite-latest | 2400 |
| D-04 | PASS | sum=1.000 | — | — |
| D-05 | PASS |  | gemini-flash-lite-latest | 2397 |
| D-06 | PASS | 5 món số 1 khác nhau | gemini-flash-lite-latest | 2720 |
| D-07 | PASS |  | — | 812 |
| D-08 | PASS |  | gemini-flash-lite-latest | 2903 |
| D-09 | PASS |  | gemini-flash-lite-latest | 2441 |
| D-10 | PASS |  | gemini-flash-lite-latest | 3360 |
| D-11 | PASS | target=216 | gemini-flash-lite-latest | 2711 |
| D-12 | PASS |  | gemini-flash-lite-latest | 3034 |
| D-13 | PASS |  | — | 983 |
| D-14 | PASS | Bún riêu cua đồng hải sản (fat=5.7/22.55) | gemini-flash-lite-latest | 3877 |
| D-15 | PASS | top1=Bún riêu cua đồng hải sản | gemini-flash-lite-latest | 2287 |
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
| E-06[D-05] | FAIL | có • giữa dòng | — | — |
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
| F-01 | PASS |  | gemini-flash-lite-latest | 4218 |
| F-02 | PASS |  | gemini-flash-lite-latest | — |
| F-03 | PASS |  | gemini-flash-lite-latest | — |
| F-04 | PASS | không đánh số bước | gemini-flash-lite-latest | — |
| F-05 | PASS | steps=1 | gemini-flash-lite-latest | 2723 |
| F-06 | PASS | len=1253 | gemini-flash-lite-latest | — |
| F-07 | PASS |  | gemini-flash-lite-latest | 2174 |
| F-08 | PASS | allergens=Hải sản (Tôm, Cua, Mực, Cá) | gemini-flash-lite-latest | 2265 |
| F-09 | PASS | recipe=Chè đậu trắng | gemini-flash-lite-latest | 4879 |
| F-10 | PASS |  | gemini-flash-lite-latest | — |
| F-11 | PASS | ing=19, steps=9 | — | — |
| F-12 | PASS |  | — | 578 |
| G-10 | PASS | 74 lượt hợp lệ | — | — |
| G-11 | SKIP | chỉ chạy ở --mode O | — | — |
| G-12 | PASS | 1 lượt OK | — | — |
| G-13 | SKIP | không có lượt cách nấu fallback | — | — |
| G-14 | PASS | 1 lượt OK | — | — |
| G-15 | PASS | 74/74 có chat_latency_ms | — | — |
| H-01 | PASS |  | gemini-flash-lite-latest | 3403 |
| H-02 | PASS |  | gemini-flash-lite-latest | 4473 |
| H-03 | PASS |  | — | 824 |
| H-04 | PASS |  | — | 653 |
| H-05 | PASS | retry=3599s | — | 1070 |
| H-06 | PASS | messages=0 | — | — |
| H-07 | PASS |  | gemini-flash-lite-latest | 4979 |
| H-09 | PASS | 200=2, 429=3 | — | — |
| I-01 | PASS |  | gemini-flash-lite-latest | 2966 |
| I-02 | PASS |  | gemini-flash-lite-latest | 2605 |
| I-03 | PASS |  | gemini-flash-lite-latest | 4809 |
| I-04 | PASS | 6 dòng xen kẽ đúng thứ tự | — | — |
| I-05 | PASS | đủ 9 khóa | — | — |
| I-06 | PASS | đủ 5 khóa | — | — |
| I-07 | PASS | status=403 | — | — |
| I-08 | PASS | status=403 | — | — |
| I-09 | PASS | U1 xóa sạch, U2 còn nguyên | — | — |
| I-10 | PASS | B nhận [] | — | — |
| J-01 | PASS | logged=535kcal | — | 823 |
| J-02 | PASS | hasRootReplayed=true, items=1 | — | 744 |
| J-03 | PASS |  | — | 458 |
| J-04 | PASS | giảm 535kcal | gemini-flash-lite-latest | 5116 |
| J-05 | PASS |  | — | 573 |
| K-01 | PASS |  | gemini-flash-lite-latest | 2472 |
| K-02 | PASS |  | — | 1044 |
| K-03 | PASS |  | gemini-flash-lite-latest | 3210 |
| K-04 | PASS |  | — | 960 |
| K-05 | PASS | recipes=47 | — | 953 |
| K-06 | PASS |  | gemini-flash-lite-latest | 2855 |
| K-07 | PASS |  | gemini-flash-lite-latest | 2387 |
| K-08 | PASS | intent=recommend | gemini-flash-lite-latest | 2773 |
| L-01 | PASS | 3 request song song OK | — | — |
| L-02 | PASS | daily=2000/1800 | — | 2753 |
| L-03 | PASS | cold_start_ms=22310 | — | 22310 |
