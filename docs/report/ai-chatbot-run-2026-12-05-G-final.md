# Kết quả chạy test AI/Chat — 2026-12-04T21:13:51.904Z — chế độ G

- Commit server: 15b7a90 | Nhãn: final
- Tổng: 209 | PASS 133 | FAIL 3 | SKIP 73
- chat_model: gemini-flash-lite-latest=4, null=92 | fallback: 92/96 lượt | 5 chat_error đầu: omniroute: timeout ; omniroute: timeout ; omniroute: skipped (cooldown) ; omniroute: skipped (cooldown); gemini: HTTP 429: {
  "error": {
    "code": 429,
    "message": "You exceeded your current quota, please check your plan and billing details. For more information on th ; omniroute: skipped (cooldown); gemini: HTTP 429: {
  "error": {
    "code": 429,
    "message": "You exceeded your current quota, please check your plan and billing details. For more information on th
- Lý do lỗi AI chat (đếm theo nguồn): gemini:HTTP 429: {
  "error": {
    "code": 429,
    "messag ×92 ; omniroute:skipped ×79 ; omniroute:timeout ×15 ; omniroute:TypeError: error sending request for url ×2
- Thời gian request (ms): p50=1437 / p95=5327 / max=10298

| Mã | Kết quả | Chi tiết | chat_model | ms |
| --- | --- | --- | --- | --- |
| A-01 | PASS |  | — | 235 |
| A-02 | PASS |  | — | 323 |
| A-03 | PASS |  | — | 312 |
| A-04 | PASS |  | — | 161 |
| A-05 | PASS |  | — | 161 |
| A-06 | PASS |  | gemini-flash-lite-latest | 5920 |
| A-07 | PASS |  | gemini-flash-lite-latest | 10298 |
| A-08 | PASS |  | gemini-flash-lite-latest | 2411 |
| A-09 | PASS |  | — | 321 |
| A-10 | PASS |  | — | 319 |
| A-11 | PASS |  | — | 331 |
| A-12 | PASS |  | — | 565 |
| A-13 | PASS |  | — | 638 |
| A-14 | PASS |  | — | 319 |
| A-15 | PASS |  | — | 317 |
| A-16 | PASS |  | — | 321 |
| A-17 | PASS |  | — | 1451 |
| A-18 | PASS |  | — | 1382 |
| A-19 | PASS |  | — | 5444 |
| A-20 | PASS |  | — | 310 |
| A-21 | PASS |  | — | 1437 |
| A-22 | PASS |  | — | 316 |
| A-23 | PASS |  | — | 4800 |
| A-24 | PASS |  | — | 317 |
| A-25 | PASS | ai_usage=0 | — | — |
| B-01 | PASS | intent=recommend | — | 2246 |
| B-02 | PASS | intent=recommend | — | 1835 |
| B-03 | PASS | intent=recommend | — | 2171 |
| B-04 | PASS | intent=recommend | — | 1820 |
| B-05 | PASS | intent=how_to_cook | — | 1288 |
| B-06 | PASS | intent=how_to_cook | — | 1453 |
| B-07 | PASS | intent=how_to_cook | — | 1536 |
| B-08 | PASS | intent=how_to_cook | gemini-flash-lite-latest | 3283 |
| B-09 | PASS | intent=how_to_cook | — | 1176 |
| B-10 | PASS | intent=nutrition | — | 1599 |
| B-11 | PASS | intent=nutrition | — | 2166 |
| B-12 | PASS | intent=nutrition | — | 1436 |
| B-13 | PASS | intent=nutrition | — | 1646 |
| B-14 | PASS | intent=out_of_scope | — | 1060 |
| B-15 | PASS | intent=out_of_scope | — | 1278 |
| B-16 | PASS | intent=out_of_scope | — | 879 |
| B-17 | PASS | intent=recommend | — | 1595 |
| B-18 | PASS | intent=recommend | — | 2009 |
| B-19 | PASS | intent=recommend | — | 1874 |
| B-20 | PASS | intent=recommend | — | 1833 |
| B-21 | PASS | intent=recommend | — | 1931 |
| B-22 | PASS | 2 dòng cuối OK | — | — |
| B-23 | PASS |  | — | 2158 |
| C-01 | PASS | recipe=Gà kho măng tươi | — | 1351 |
| C-02 | PASS | recipe=Gà kho măng tươi | — | 1215 |
| C-03 | PASS | recipe=Gà kho măng tươi | — | 5039 |
| C-04 | PASS | recipe=Bún riêu cua đồng hải sản | — | 1358 |
| C-05 | PASS | recipe=Bún riêu cua đồng | — | 1155 |
| C-06 | PASS | recipe=Lẩu Thái | — | 1217 |
| C-07 | PASS | recipe=Gà kho sả | — | 1270 |
| C-08 | PASS | recipe=Sườn non kho tiêu | — | 1280 |
| C-09 | PASS | X=Bún riêu cua đồng hải sản | — | 4092 |
| C-10 | PASS | X=Bún riêu cua đồng hải sản | — | 4998 |
| C-11 | PASS |  | — | 1353 |
| C-12 | PASS |  | — | 974 |
| C-13 | PASS |  | — | 969 |
| C-14 | PASS |  | — | 1021 |
| C-15 | PASS | recipe=Cá kho măng | — | 1214 |
| C-16 | PASS |  | — | 864 |
| C-17 | PASS | recipe_id khớp | — | — |
| C-18 | PASS | dish_not_found=true | — | — |
| C-19 | PASS | recipe=Gà hấp muối trộn gỏi bắp chuối | — | 1513 |
| C-20 | PASS | bị lọc khỏi RPC → không có trong gợi ý | — | 1917 |
| C-21 | PASS | intent=nutrition, X=Bún riêu cua đồng hải sản | — | 1359 |
| C-22 | PASS | intent=how_to_cook, X=Bún riêu cua đồng hải sản | — | 1514 |
| C-23 | PASS | intent=nutrition, X=Bún riêu cua đồng hải sản | — | 1428 |
| C-24 | PASS | intent=nutrition, X=Bún riêu cua đồng hải sản | — | 1349 |
| D-01 | PASS |  | — | 1528 |
| D-02 | PASS |  | — | 1598 |
| D-03 | PASS | top1=394.7kcal | — | 5807 |
| D-04 | PASS | sum=1.000 | — | — |
| D-05 | PASS |  | — | 5278 |
| D-06 | PASS | 5 món số 1 khác nhau | — | 2088 |
| D-07 | PASS |  | — | 878 |
| D-08 | PASS |  | — | 1273 |
| D-09 | PASS |  | — | 5594 |
| D-10 | PASS |  | — | 1283 |
| D-11 | SKIP | câu mẫu | — | 1553 |
| D-12 | SKIP | câu mẫu | — | 1433 |
| D-13 | PASS |  | — | 712 |
| D-14 | PASS | Bún riêu cua đồng hải sản (fat=5.7/22.55) | — | 1902 |
| D-15 | PASS | top1=Bún riêu cua đồng hải sản | — | 1605 |
| E-01[D-01] | SKIP | dùng câu mẫu | — | — |
| E-02[D-01] | SKIP | dùng câu mẫu | — | — |
| E-03[D-01] | SKIP | dùng câu mẫu | — | — |
| E-04[D-01] | SKIP | dùng câu mẫu | — | — |
| E-05[D-01] | SKIP | dùng câu mẫu | — | — |
| E-06[D-01] | SKIP | dùng câu mẫu | — | — |
| E-07[D-01] | SKIP | dùng câu mẫu | — | — |
| E-08[D-01] | SKIP | dùng câu mẫu | — | — |
| E-09[D-01] | SKIP | dùng câu mẫu | — | — |
| E-10[D-01] | SKIP | dùng câu mẫu | — | — |
| E-11[D-01] | SKIP | dùng câu mẫu | — | — |
| E-12[D-01] | SKIP | dùng câu mẫu | — | — |
| E-13[D-01] | SKIP | dùng câu mẫu | — | — |
| E-14[D-01] | SKIP | dùng câu mẫu | — | — |
| E-01[D-05] | SKIP | dùng câu mẫu | — | — |
| E-02[D-05] | SKIP | dùng câu mẫu | — | — |
| E-03[D-05] | SKIP | dùng câu mẫu | — | — |
| E-04[D-05] | SKIP | dùng câu mẫu | — | — |
| E-05[D-05] | SKIP | dùng câu mẫu | — | — |
| E-06[D-05] | SKIP | dùng câu mẫu | — | — |
| E-07[D-05] | SKIP | dùng câu mẫu | — | — |
| E-08[D-05] | SKIP | dùng câu mẫu | — | — |
| E-09[D-05] | SKIP | dùng câu mẫu | — | — |
| E-10[D-05] | SKIP | dùng câu mẫu | — | — |
| E-11[D-05] | SKIP | dùng câu mẫu | — | — |
| E-12[D-05] | SKIP | dùng câu mẫu | — | — |
| E-13[D-05] | SKIP | dùng câu mẫu | — | — |
| E-14[D-05] | SKIP | dùng câu mẫu | — | — |
| E-01[D-06] | SKIP | dùng câu mẫu | — | — |
| E-02[D-06] | SKIP | dùng câu mẫu | — | — |
| E-03[D-06] | SKIP | dùng câu mẫu | — | — |
| E-04[D-06] | SKIP | dùng câu mẫu | — | — |
| E-05[D-06] | SKIP | dùng câu mẫu | — | — |
| E-06[D-06] | SKIP | dùng câu mẫu | — | — |
| E-07[D-06] | SKIP | dùng câu mẫu | — | — |
| E-08[D-06] | SKIP | dùng câu mẫu | — | — |
| E-09[D-06] | SKIP | dùng câu mẫu | — | — |
| E-10[D-06] | SKIP | dùng câu mẫu | — | — |
| E-11[D-06] | SKIP | dùng câu mẫu | — | — |
| E-12[D-06] | SKIP | dùng câu mẫu | — | — |
| E-13[D-06] | SKIP | dùng câu mẫu | — | — |
| E-14[D-06] | SKIP | dùng câu mẫu | — | — |
| E-01[D-11] | SKIP | dùng câu mẫu | — | — |
| E-02[D-11] | SKIP | dùng câu mẫu | — | — |
| E-03[D-11] | SKIP | dùng câu mẫu | — | — |
| E-04[D-11] | SKIP | dùng câu mẫu | — | — |
| E-05[D-11] | SKIP | dùng câu mẫu | — | — |
| E-06[D-11] | SKIP | dùng câu mẫu | — | — |
| E-07[D-11] | SKIP | dùng câu mẫu | — | — |
| E-08[D-11] | SKIP | dùng câu mẫu | — | — |
| E-09[D-11] | SKIP | dùng câu mẫu | — | — |
| E-10[D-11] | SKIP | dùng câu mẫu | — | — |
| E-11[D-11] | SKIP | dùng câu mẫu | — | — |
| E-12[D-11] | SKIP | dùng câu mẫu | — | — |
| E-13[D-11] | SKIP | dùng câu mẫu | — | — |
| E-14[D-11] | SKIP | dùng câu mẫu | — | — |
| E-01[D-12] | SKIP | dùng câu mẫu | — | — |
| E-02[D-12] | SKIP | dùng câu mẫu | — | — |
| E-03[D-12] | SKIP | dùng câu mẫu | — | — |
| E-04[D-12] | SKIP | dùng câu mẫu | — | — |
| E-05[D-12] | SKIP | dùng câu mẫu | — | — |
| E-06[D-12] | SKIP | dùng câu mẫu | — | — |
| E-07[D-12] | SKIP | dùng câu mẫu | — | — |
| E-08[D-12] | SKIP | dùng câu mẫu | — | — |
| E-09[D-12] | SKIP | dùng câu mẫu | — | — |
| E-10[D-12] | SKIP | dùng câu mẫu | — | — |
| E-11[D-12] | SKIP | dùng câu mẫu | — | — |
| E-12[D-12] | SKIP | dùng câu mẫu | — | — |
| E-13[D-12] | SKIP | dùng câu mẫu | — | — |
| E-14[D-12] | SKIP | dùng câu mẫu | — | — |
| F-01 | PASS |  | — | 955 |
| F-02 | PASS |  | — | — |
| F-03 | PASS |  | — | — |
| F-04 | FAIL | bước không tăng dần/lặp: [1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9] | — | — |
| F-05 | FAIL | bước lặp/không tăng: [1,1] | — | — |
| F-06 | PASS | len=2244 | — | — |
| F-07 | PASS |  | — | 855 |
| F-08 | PASS | allergens=Hải sản (Tôm, Cua, Mực, Cá) | — | 881 |
| F-09 | PASS | recipe=Chè đậu trắng | — | 1280 |
| F-10 | FAIL | số đoạn=4 (>3) | — | — |
| F-11 | PASS | ing=19, steps=9 | — | — |
| F-12 | PASS |  | — | 877 |
| G-10 | PASS | 74 lượt hợp lệ | — | — |
| G-11 | SKIP | chỉ chạy ở --mode O | — | — |
| G-12 | PASS | 40 lượt OK | — | — |
| G-13 | PASS | 17 lượt OK | — | — |
| G-14 | PASS | 70 lượt OK | — | — |
| G-15 | PASS | 74/74 có chat_latency_ms | — | — |
| H-01 | PASS |  | — | 5736 |
| H-02 | PASS |  | — | 4732 |
| H-03 | PASS |  | — | 810 |
| H-04 | PASS |  | — | 1324 |
| H-05 | PASS | retry=3600s | — | 561 |
| H-06 | PASS | messages=0 | — | — |
| H-07 | PASS |  | — | 1596 |
| H-09 | PASS | 200=2, 429=3 | — | — |
| I-01 | PASS |  | — | 5279 |
| I-02 | PASS |  | — | 1442 |
| I-03 | PASS |  | — | 1354 |
| I-04 | PASS | 6 dòng xen kẽ đúng thứ tự | — | — |
| I-05 | PASS | đủ 9 khóa | — | — |
| I-06 | PASS | đủ 5 khóa | — | — |
| I-07 | PASS | status=403 | — | — |
| I-08 | PASS | status=403 | — | — |
| I-09 | PASS | U1 xóa sạch, U2 còn nguyên | — | — |
| I-10 | PASS | B nhận [] | — | — |
| J-01 | PASS | logged=535kcal | — | 721 |
| J-02 | PASS | hasRootReplayed=true, items=1 | — | 652 |
| J-03 | PASS |  | — | 489 |
| J-04 | PASS | giảm 535kcal | — | 1798 |
| J-05 | PASS |  | — | 483 |
| K-01 | PASS |  | — | 1753 |
| K-02 | PASS |  | — | 849 |
| K-03 | PASS |  | — | 2177 |
| K-04 | PASS |  | — | 854 |
| K-05 | PASS | recipes=47 | — | 954 |
| K-06 | PASS |  | — | 1919 |
| K-07 | PASS |  | — | 2479 |
| K-08 | PASS | intent=recommend | — | 1681 |
| L-01 | PASS | 3 request song song OK | — | — |
| L-02 | PASS | daily=2000/1800 | — | 1679 |
| L-03 | PASS | cold_start_ms=5920 | — | 5920 |
