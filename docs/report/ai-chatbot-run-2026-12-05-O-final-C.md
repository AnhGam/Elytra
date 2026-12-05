# Kết quả chạy test AI/Chat — 2026-12-04T21:18:49.178Z — chế độ O

- Commit server: 15b7a90 | Nhãn: final-C
- Tổng: 25 | PASS 25 | FAIL 0 | SKIP 0
- chat_model: omniroute/agy/gemini-3-flash=23 | fallback: 0/23 lượt | 5 chat_error đầu: không
- Lý do lỗi AI chat (đếm theo nguồn): không
- Thời gian request (ms): p50=3282 / p95=4559 / max=7664

| Mã | Kết quả | Chi tiết | chat_model | ms |
| --- | --- | --- | --- | --- |
| C-01 | PASS | recipe=Gà kho măng tươi | omniroute/agy/gemini-3-flash | 3761 |
| C-02 | PASS | recipe=Gà kho măng tươi | omniroute/agy/gemini-3-flash | 3953 |
| C-03 | PASS | recipe=Gà kho măng tươi | omniroute/agy/gemini-3-flash | 4162 |
| C-04 | PASS | recipe=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 3600 |
| C-05 | PASS | recipe=Bún riêu cua đồng | omniroute/agy/gemini-3-flash | 3520 |
| C-06 | PASS | recipe=Lẩu Thái | omniroute/agy/gemini-3-flash | 2725 |
| C-07 | PASS | recipe=Gà kho sả | omniroute/agy/gemini-3-flash | 3202 |
| C-08 | PASS | recipe=Sườn non kho tiêu | omniroute/agy/gemini-3-flash | 3207 |
| C-09 | PASS | X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 4239 |
| C-10 | PASS | X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 2626 |
| C-11 | PASS |  | — | 1112 |
| C-12 | PASS |  | — | 1120 |
| C-13 | PASS |  | — | 1840 |
| C-14 | PASS |  | — | 1095 |
| C-15 | PASS | recipe=Cá kho măng | omniroute/agy/gemini-3-flash | 2887 |
| C-16 | PASS |  | omniroute/agy/gemini-3-flash | 3601 |
| C-17 | PASS | recipe_id khớp | — | — |
| C-18 | PASS | dish_not_found=true | — | — |
| C-19 | PASS | recipe=Gà hấp muối trộn gỏi bắp chuối | omniroute/agy/gemini-3-flash | 3841 |
| C-20 | PASS | bị lọc khỏi RPC → không có trong gợi ý | omniroute/agy/gemini-3-flash | 4044 |
| C-25 | PASS | top1=Lẩu bò Mông Cổ | omniroute/agy/gemini-3-flash | 4389 |
| C-21 | PASS | intent=nutrition, X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 4559 |
| C-22 | PASS | intent=how_to_cook, X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 3282 |
| C-23 | PASS | intent=nutrition, X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 3196 |
| C-24 | PASS | intent=nutrition, X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 3689 |
