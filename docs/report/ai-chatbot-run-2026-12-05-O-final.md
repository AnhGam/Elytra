# Kết quả chạy test AI/Chat — 2026-12-04T21:07:11.277Z — chế độ O

- Commit server: 15b7a90 | Nhãn: final
- Tổng: 209 | PASS 199 | FAIL 0 | SKIP 10
- chat_model: omniroute/agy/gemini-3-flash=95, gemini-flash-lite-latest=1 | fallback: 0/96 lượt | 5 chat_error đầu: omniroute: timeout
- Lý do lỗi AI chat (đếm theo nguồn): omniroute:timeout ×1
- Thời gian request (ms): p50=2975 / p95=4526 / max=8323

| Mã | Kết quả | Chi tiết | chat_model | ms |
| --- | --- | --- | --- | --- |
| A-01 | PASS |  | — | 2235 |
| A-02 | PASS |  | — | 874 |
| A-03 | PASS |  | — | 262 |
| A-04 | PASS |  | — | 101 |
| A-05 | PASS |  | — | 136 |
| A-06 | PASS |  | omniroute/agy/gemini-3-flash | 4290 |
| A-07 | PASS |  | omniroute/agy/gemini-3-flash | 3217 |
| A-08 | PASS |  | omniroute/agy/gemini-3-flash | 3048 |
| A-09 | PASS |  | — | 336 |
| A-10 | PASS |  | — | 257 |
| A-11 | PASS |  | — | 297 |
| A-12 | PASS |  | — | 474 |
| A-13 | PASS |  | — | 958 |
| A-14 | PASS |  | — | 319 |
| A-15 | PASS |  | — | 327 |
| A-16 | PASS |  | — | 322 |
| A-17 | PASS |  | omniroute/agy/gemini-3-flash | 2794 |
| A-18 | PASS |  | omniroute/agy/gemini-3-flash | 2960 |
| A-19 | PASS |  | omniroute/agy/gemini-3-flash | 3038 |
| A-20 | PASS |  | — | 338 |
| A-21 | PASS |  | — | 1037 |
| A-22 | PASS |  | — | 318 |
| A-23 | PASS |  | omniroute/agy/gemini-3-flash | 3033 |
| A-24 | PASS |  | — | 313 |
| A-25 | PASS | ai_usage=0 | — | — |
| B-01 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 6079 |
| B-02 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 3870 |
| B-03 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 3123 |
| B-04 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 3273 |
| B-05 | PASS | intent=how_to_cook | omniroute/agy/gemini-3-flash | 4215 |
| B-06 | PASS | intent=how_to_cook | omniroute/agy/gemini-3-flash | 2663 |
| B-07 | PASS | intent=how_to_cook | omniroute/agy/gemini-3-flash | 4072 |
| B-08 | PASS | intent=how_to_cook | omniroute/agy/gemini-3-flash | 4174 |
| B-09 | PASS | intent=how_to_cook | omniroute/agy/gemini-3-flash | 3831 |
| B-10 | PASS | intent=nutrition | omniroute/agy/gemini-3-flash | 3197 |
| B-11 | PASS | intent=nutrition | omniroute/agy/gemini-3-flash | 3824 |
| B-12 | PASS | intent=nutrition | omniroute/agy/gemini-3-flash | 3252 |
| B-13 | PASS | intent=nutrition | omniroute/agy/gemini-3-flash | 3316 |
| B-14 | PASS | intent=out_of_scope | — | 1509 |
| B-15 | PASS | intent=out_of_scope | — | 891 |
| B-16 | PASS | intent=out_of_scope | — | 967 |
| B-17 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 3997 |
| B-18 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 3925 |
| B-19 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 4323 |
| B-20 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 3114 |
| B-21 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 3039 |
| B-22 | PASS | 2 dòng cuối OK | — | — |
| B-23 | PASS |  | omniroute/agy/gemini-3-flash | 3345 |
| C-01 | PASS | recipe=Gà kho măng tươi | omniroute/agy/gemini-3-flash | 4251 |
| C-02 | PASS | recipe=Gà kho măng tươi | omniroute/agy/gemini-3-flash | 3201 |
| C-03 | PASS | recipe=Gà kho măng tươi | omniroute/agy/gemini-3-flash | 3110 |
| C-04 | PASS | recipe=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 3663 |
| C-05 | PASS | recipe=Bún riêu cua đồng | omniroute/agy/gemini-3-flash | 4719 |
| C-06 | PASS | recipe=Lẩu Thái | omniroute/agy/gemini-3-flash | 2689 |
| C-07 | PASS | recipe=Gà kho sả | omniroute/agy/gemini-3-flash | 3189 |
| C-08 | PASS | recipe=Sườn non kho tiêu | omniroute/agy/gemini-3-flash | 3311 |
| C-09 | PASS | X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 3605 |
| C-10 | PASS | X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 2996 |
| C-11 | PASS |  | — | 1195 |
| C-12 | PASS |  | — | 963 |
| C-13 | PASS |  | — | 1004 |
| C-14 | PASS |  | — | 1352 |
| C-15 | PASS | recipe=Cá kho măng | omniroute/agy/gemini-3-flash | 3267 |
| C-16 | PASS |  | omniroute/agy/gemini-3-flash | 3559 |
| C-17 | PASS | recipe_id khớp | — | — |
| C-18 | PASS | dish_not_found=true | — | — |
| C-19 | PASS | recipe=Gà hấp muối trộn gỏi bắp chuối | omniroute/agy/gemini-3-flash | 2605 |
| C-20 | PASS | bị lọc khỏi RPC → không có trong gợi ý | omniroute/agy/gemini-3-flash | 3422 |
| C-21 | PASS | intent=nutrition, X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 3571 |
| C-22 | PASS | intent=how_to_cook, X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 4168 |
| C-23 | PASS | intent=nutrition, X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 3332 |
| C-24 | PASS | intent=nutrition, X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 2935 |
| D-01 | PASS |  | omniroute/agy/gemini-3-flash | 4079 |
| D-02 | PASS |  | omniroute/agy/gemini-3-flash | 2856 |
| D-03 | PASS | top1=394.7kcal | omniroute/agy/gemini-3-flash | 3118 |
| D-04 | PASS | sum=1.000 | — | — |
| D-05 | PASS |  | omniroute/agy/gemini-3-flash | 3204 |
| D-06 | PASS | 5 món số 1 khác nhau | omniroute/agy/gemini-3-flash | 3038 |
| D-07 | PASS |  | — | 821 |
| D-08 | PASS |  | omniroute/agy/gemini-3-flash | 2792 |
| D-09 | PASS |  | omniroute/agy/gemini-3-flash | 2875 |
| D-10 | PASS |  | omniroute/agy/gemini-3-flash | 2710 |
| D-11 | PASS | target=216 | omniroute/agy/gemini-3-flash | 3045 |
| D-12 | PASS |  | omniroute/agy/gemini-3-flash | 2878 |
| D-13 | PASS |  | — | 1372 |
| D-14 | PASS | Bún riêu cua đồng hải sản (fat=5.7/22.55) | omniroute/agy/gemini-3-flash | 3808 |
| D-15 | PASS | top1=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 2939 |
| E-01[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-02[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-03[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-04[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-05[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-06[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-07[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-08[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-09[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-10[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-11[D-01] | SKIP | không đổi món | omniroute/agy/gemini-3-flash | — |
| E-12[D-01] | SKIP | không phải low/capped | omniroute/agy/gemini-3-flash | — |
| E-13[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-14[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-01[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-02[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-03[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-04[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-05[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-06[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-07[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-08[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-09[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-10[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-11[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-12[D-05] | SKIP | không phải low/capped | omniroute/agy/gemini-3-flash | — |
| E-13[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-14[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-01[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-02[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-03[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-04[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-05[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-06[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-07[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-08[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-09[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-10[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-11[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-12[D-06] | SKIP | không phải low/capped | omniroute/agy/gemini-3-flash | — |
| E-13[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-14[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-01[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-02[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-03[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-04[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-05[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-06[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-07[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-08[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-09[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-10[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-11[D-11] | SKIP | không đổi món | omniroute/agy/gemini-3-flash | — |
| E-12[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-13[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-14[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-01[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-02[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-03[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-04[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-05[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-06[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-07[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-08[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-09[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-10[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-11[D-12] | SKIP | không đổi món | omniroute/agy/gemini-3-flash | — |
| E-12[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-13[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-14[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| F-01 | PASS |  | omniroute/agy/gemini-3-flash | 3249 |
| F-02 | PASS |  | omniroute/agy/gemini-3-flash | — |
| F-03 | PASS |  | omniroute/agy/gemini-3-flash | — |
| F-04 | PASS | không đánh số bước | omniroute/agy/gemini-3-flash | — |
| F-05 | PASS | steps=1 | omniroute/agy/gemini-3-flash | 2397 |
| F-06 | PASS | len=1171 | omniroute/agy/gemini-3-flash | — |
| F-07 | PASS |  | omniroute/agy/gemini-3-flash | 2398 |
| F-08 | PASS | allergens=Hải sản (Tôm, Cua, Mực, Cá) | omniroute/agy/gemini-3-flash | 2470 |
| F-09 | PASS | recipe=Chè đậu trắng | omniroute/agy/gemini-3-flash | 2718 |
| F-10 | PASS |  | omniroute/agy/gemini-3-flash | — |
| F-11 | PASS | ing=19, steps=9 | — | — |
| F-12 | PASS |  | — | 1049 |
| G-10 | SKIP | chỉ chạy ở --mode G | — | — |
| G-11 | PASS | 74/74 (100.0%) | — | — |
| G-12 | SKIP | không có lượt gợi ý fallback | — | — |
| G-13 | SKIP | không có lượt cách nấu fallback | — | — |
| G-14 | SKIP | không có lượt fallback nào | — | — |
| G-15 | PASS | 74/74 có chat_latency_ms | — | — |
| H-01 | PASS |  | omniroute/agy/gemini-3-flash | 4043 |
| H-02 | PASS |  | omniroute/agy/gemini-3-flash | 3994 |
| H-03 | PASS |  | — | 960 |
| H-04 | PASS |  | — | 723 |
| H-05 | PASS | retry=3600s | — | 561 |
| H-06 | PASS | messages=0 | — | — |
| H-07 | PASS |  | omniroute/agy/gemini-3-flash | 2505 |
| H-09 | PASS | 200=2, 429=3 | — | — |
| I-01 | PASS |  | omniroute/agy/gemini-3-flash | 2801 |
| I-02 | PASS |  | omniroute/agy/gemini-3-flash | 2705 |
| I-03 | PASS |  | omniroute/agy/gemini-3-flash | 2850 |
| I-04 | PASS | 6 dòng xen kẽ đúng thứ tự | — | — |
| I-05 | PASS | đủ 9 khóa | — | — |
| I-06 | PASS | đủ 5 khóa | — | — |
| I-07 | PASS | status=403 | — | — |
| I-08 | PASS | status=403 | — | — |
| I-09 | PASS | U1 xóa sạch, U2 còn nguyên | — | — |
| I-10 | PASS | B nhận [] | — | — |
| J-01 | PASS | logged=535kcal | — | 720 |
| J-02 | PASS | hasRootReplayed=true, items=1 | — | 794 |
| J-03 | PASS |  | — | 496 |
| J-04 | PASS | giảm 535kcal | omniroute/agy/gemini-3-flash | 2578 |
| J-05 | PASS |  | — | 479 |
| K-01 | PASS |  | omniroute/agy/gemini-3-flash | 3656 |
| K-02 | PASS |  | — | 953 |
| K-03 | PASS |  | omniroute/agy/gemini-3-flash | 3204 |
| K-04 | PASS |  | — | 963 |
| K-05 | PASS | recipes=47 | — | 971 |
| K-06 | PASS |  | omniroute/agy/gemini-3-flash | 3200 |
| K-07 | PASS |  | omniroute/agy/gemini-3-flash | 3100 |
| K-08 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 3159 |
| L-01 | PASS | 3 request song song OK | — | — |
| L-02 | PASS | daily=2000/1800 | — | 4783 |
| L-03 | PASS | cold_start_ms=4290 | — | 4290 |
