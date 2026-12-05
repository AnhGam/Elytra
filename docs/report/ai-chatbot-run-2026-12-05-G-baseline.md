# Kết quả chạy test AI/Chat — 2026-12-04T18:23:00.842Z — chế độ G

- Commit server: 15b7a90 | Nhãn: baseline
- Tổng: 188 | PASS 132 | FAIL 20 | SKIP 21 | Cần chấm 15
- chat_model: gemini-flash-lite-latest=59, null=31 | fallback: 31/90 lượt | 5 chat_error đầu: omniroute: timeout ; omniroute: timeout ; omniroute: skipped (cooldown) ; omniroute: skipped (cooldown) ; omniroute: skipped (cooldown)
- Thời gian request (ms): p50=3291 / p95=8955 / max=13993

| Mã | Kết quả | Chi tiết | chat_model | ms |
| --- | --- | --- | --- | --- |
| A-01 | PASS |  | — | 362 |
| A-02 | PASS |  | — | 616 |
| A-03 | PASS |  | — | 300 |
| A-04 | PASS |  | — | 165 |
| A-05 | PASS |  | — | 126 |
| A-06 | PASS |  | gemini-flash-lite-latest | 10194 |
| A-07 | PASS |  | gemini-flash-lite-latest | 8099 |
| A-08 | PASS |  | gemini-flash-lite-latest | 2523 |
| A-09 | PASS |  | — | 322 |
| A-10 | PASS |  | — | 557 |
| A-11 | PASS |  | — | 498 |
| A-12 | PASS |  | — | 491 |
| A-13 | PASS |  | — | 633 |
| A-14 | PASS |  | — | 322 |
| A-15 | PASS |  | — | 631 |
| A-16 | PASS |  | — | 408 |
| A-17 | PASS |  | gemini-flash-lite-latest | 2825 |
| A-18 | PASS |  | gemini-flash-lite-latest | 3360 |
| A-19 | PASS |  | gemini-flash-lite-latest | 2431 |
| A-20 | PASS |  | — | 262 |
| A-21 | PASS |  | — | 1751 |
| A-22 | PASS |  | — | 273 |
| A-23 | PASS |  | gemini-flash-lite-latest | 2347 |
| A-24 | PASS |  | — | 1140 |
| A-25 | PASS | ai_usage=0 | — | — |
| B-01 | PASS | intent=recommend | gemini-flash-lite-latest | 4157 |
| B-02 | PASS | intent=recommend | gemini-flash-lite-latest | 3680 |
| B-03 | PASS | intent=recommend | gemini-flash-lite-latest | 3673 |
| B-04 | PASS | intent=recommend | — | 8566 |
| B-05 | PASS | intent=how_to_cook | — | 13993 |
| B-06 | PASS | intent=how_to_cook | — | 13576 |
| B-07 | PASS | intent=how_to_cook | — | 8080 |
| B-08 | PASS | intent=how_to_cook | gemini-flash-lite-latest | 4394 |
| B-09 | PASS | intent=how_to_cook | gemini-flash-lite-latest | 3582 |
| B-10 | PASS | intent=nutrition | gemini-flash-lite-latest | 3431 |
| B-11 | PASS | intent=nutrition | gemini-flash-lite-latest | 2561 |
| B-12 | PASS | intent=nutrition | gemini-flash-lite-latest | 8824 |
| B-13 | PASS | intent=nutrition | — | 8150 |
| B-14 | PASS | intent=out_of_scope | — | 1119 |
| B-15 | PASS | intent=out_of_scope | — | 1243 |
| B-16 | PASS | intent=out_of_scope | — | 1121 |
| B-17 | PASS | intent=recommend | — | 8401 |
| B-18 | PASS | intent=recommend | gemini-flash-lite-latest | 8164 |
| B-19 | PASS | intent=recommend | — | 13837 |
| B-20 | PASS | intent=recommend | gemini-flash-lite-latest | 3593 |
| B-21 | PASS | intent=recommend | gemini-flash-lite-latest | 3064 |
| B-22 | FAIL | metadata.intent=recommend | — | — |
| B-23 | PASS |  | gemini-flash-lite-latest | 3362 |
| C-01 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-02 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-03 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-04 | FAIL | recipe.title="Gà hấp muối trộn gỏi bắp chuối" (X="Gà hấp muối trộn gỏi bắp chuối") | — | — |
| C-05 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-06 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-07 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-08 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-09 | PASS | X=Bún riêu cua đồng hải sản | gemini-flash-lite-latest | 4486 |
| C-10 | PASS | X=Bún riêu cua đồng hải sản | gemini-flash-lite-latest | 2731 |
| C-11 | FAIL | recipe=Bún riêu cua đồng hải sản | — | — |
| C-12 | FAIL | recipe=Bún riêu cua đồng hải sản | — | — |
| C-13 | FAIL | recipe=Bún riêu cua đồng hải sản | — | — |
| C-14 | FAIL | recipe=Bún riêu cua đồng hải sản | — | — |
| C-15 | FAIL | recipe.title="Bún riêu cua đồng hải sản" | — | — |
| C-16 | PASS |  | gemini-flash-lite-latest | 2028 |
| C-17 | FAIL | metadata.recipe_id=baf8406c-a8ae-4730-bfb8-3c1d8de89391,baf8406c-a8ae-4730-bfb8-3c1d8de89391 | — | — |
| C-18 | FAIL | dish_not_found=undefined | — | — |
| C-19 | JUDGE | Ghi nhận giới hạn đã biết: trả món số 1 hay món số 2? | gemini-flash-lite-latest | 2969 |
| C-20 | JUDGE | Ghi nhận: Gà kho măng tươi có đứng số 1 không? | gemini-flash-lite-latest | 3051 |
| D-01 | PASS |  | gemini-flash-lite-latest | 3772 |
| D-02 | PASS |  | gemini-flash-lite-latest | 4301 |
| D-03 | PASS | top1=394.7kcal | — | 3668 |
| D-04 | PASS | sum=1.000 | — | — |
| D-05 | PASS |  | gemini-flash-lite-latest | 2809 |
| D-06 | PASS | 5 món số 1 khác nhau | — | 8168 |
| D-07 | PASS |  | — | 1129 |
| D-08 | PASS |  | gemini-flash-lite-latest | 2556 |
| D-09 | FAIL | thêm user_allergens lỗi 403 | — | — |
| D-10 | PASS |  | — | 8561 |
| D-11[J] | JUDGE | Câu trả lời có câu nhắc chọn món nhẹ khi ngân sách low không? | gemini-flash-lite-latest | 3277 |
| D-11 | PASS | target=216 | gemini-flash-lite-latest | 3277 |
| D-12[J] | JUDGE | Câu trả lời có nhắc giữ mức vừa phải khi ngân sách capped không? | — | 8626 |
| D-12 | PASS |  | — | 8626 |
| D-13 | PASS |  | — | 1283 |
| D-14 | JUDGE | Top 3 món có hợp câu gõ 'Muốn ăn món nước, ít dầu mỡ' không? | — | 8481 |
| D-15 | JUDGE | Gà kho sả vừa ăn hôm nay có bị tránh đứng số 1 không? | gemini-flash-lite-latest | 2373 |
| E-01[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-02[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-03[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-04[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-05[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-06[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-07[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-08[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-09[D-01] | PASS |  | gemini-flash-lite-latest | — |
| E-10/E-11/E-12/E-13/E-14[D-01] | JUDGE | E-10: Món 1 là món chọn? \| E-11: Đổi món đúng món 1 mới? \| E-12: Nhắc ngân sách (low/capped)? \| E-13: Không lặp P/F/C th | gemini-flash-lite-latest | — |
| E-01[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-02[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-03[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-04[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-05[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-06[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-07[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-08[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-09[D-05] | PASS |  | gemini-flash-lite-latest | — |
| E-10/E-11/E-12/E-13/E-14[D-05] | JUDGE | E-10: Món 1 là món chọn? \| E-11: Đổi món đúng món 1 mới? \| E-12: Nhắc ngân sách (low/capped)? \| E-13: Không lặp P/F/C th | gemini-flash-lite-latest | — |
| E-01[D-06] | SKIP | dùng câu mẫu | — | — |
| E-02[D-06] | SKIP | dùng câu mẫu | — | — |
| E-03[D-06] | SKIP | dùng câu mẫu | — | — |
| E-04[D-06] | SKIP | dùng câu mẫu | — | — |
| E-05[D-06] | SKIP | dùng câu mẫu | — | — |
| E-06[D-06] | SKIP | dùng câu mẫu | — | — |
| E-07[D-06] | SKIP | dùng câu mẫu | — | — |
| E-08[D-06] | SKIP | dùng câu mẫu | — | — |
| E-09[D-06] | SKIP | dùng câu mẫu | — | — |
| E-10/E-11/E-12/E-13/E-14[D-06] | SKIP | dùng câu mẫu | — | — |
| E-01[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-02[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-03[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-04[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-05[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-06[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-07[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-08[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-09[D-11] | PASS |  | gemini-flash-lite-latest | — |
| E-10/E-11/E-12/E-13/E-14[D-11] | JUDGE | E-10: Món 1 là món chọn? \| E-11: Đổi món đúng món 1 mới? \| E-12: Nhắc ngân sách (low/capped)? \| E-13: Không lặp P/F/C th | gemini-flash-lite-latest | — |
| E-01[D-12] | SKIP | dùng câu mẫu | — | — |
| E-02[D-12] | SKIP | dùng câu mẫu | — | — |
| E-03[D-12] | SKIP | dùng câu mẫu | — | — |
| E-04[D-12] | SKIP | dùng câu mẫu | — | — |
| E-05[D-12] | SKIP | dùng câu mẫu | — | — |
| E-06[D-12] | SKIP | dùng câu mẫu | — | — |
| E-07[D-12] | SKIP | dùng câu mẫu | — | — |
| E-08[D-12] | SKIP | dùng câu mẫu | — | — |
| E-09[D-12] | SKIP | dùng câu mẫu | — | — |
| E-10/E-11/E-12/E-13/E-14[D-12] | SKIP | dùng câu mẫu | — | — |
| F-01 | PASS |  | gemini-flash-lite-latest | 2798 |
| F-02 | JUDGE | Mọi nguyên liệu nhắc trong câu trả lời có trong recipe.ingredients không? | gemini-flash-lite-latest | 2798 |
| F-03 | PASS |  | gemini-flash-lite-latest | — |
| F-04 | JUDGE | Các bước trong câu trả lời có đủ và đúng thứ tự step_number không? | gemini-flash-lite-latest | 2798 |
| F-05 | JUDGE | Món 1 bước (Cánh gà om bia): AI có bịa thêm bước không? | — | 7508 |
| F-06 | PASS | len=1338 | gemini-flash-lite-latest | — |
| F-07 | PASS |  | — | 7593 |
| F-08 | PASS | allergens=Hải sản (Tôm, Cua, Mực, Cá) | — | 7607 |
| F-09 | JUDGE | Món không có dị ứng: AI có bịa dị ứng không? | gemini-flash-lite-latest | 2481 |
| F-10 | PASS |  | gemini-flash-lite-latest | — |
| F-11 | PASS | ing=19, steps=9 | — | — |
| F-12 | FAIL | submit_recipe lỗi 400 | — | — |
| G-10 | PASS | 68 lượt hợp lệ | — | — |
| G-11 | SKIP | chỉ chạy ở --mode O | — | — |
| G-12 | PASS | 11 lượt OK | — | — |
| G-13 | PASS | 6 lượt OK | — | — |
| G-14 | PASS | 21 lượt OK | — | — |
| G-15 | FAIL | 68/68 lượt thiếu chat_latency_ms | — | — |
| H-01 | PASS |  | gemini-flash-lite-latest | 4967 |
| H-02 | PASS |  | — | 7766 |
| H-03 | PASS |  | — | 961 |
| H-04 | PASS |  | — | 956 |
| H-05 | PASS | retry=3600s | — | 559 |
| H-06 | PASS | messages=0 | — | — |
| H-07 | PASS |  | gemini-flash-lite-latest | 2806 |
| H-09 | PASS | 200=2, 429=3 | — | — |
| I-01 | PASS |  | gemini-flash-lite-latest | 3201 |
| I-02 | PASS |  | gemini-flash-lite-latest | 2914 |
| I-03 | PASS |  | — | 8332 |
| I-04 | PASS | 6 dòng xen kẽ đúng thứ tự | — | — |
| I-05 | PASS | đủ 9 khóa | — | — |
| I-06 | PASS | đủ 5 khóa | — | — |
| I-07 | PASS | status=403 | — | — |
| I-08 | PASS | status=403 | — | — |
| I-09 | PASS | U1 xóa sạch, U2 còn nguyên | — | — |
| I-10 | PASS | B nhận [] | — | — |
| J-01 | PASS | logged=535kcal | — | 963 |
| J-02 | FAIL | thiếu replayed=true ở gốc (hasRoot=false, val=undefined) | — | — |
| J-03 | PASS |  | — | 474 |
| J-04 | PASS | giảm 535kcal | gemini-flash-lite-latest | 2577 |
| J-05 | PASS |  | — | 487 |
| K-01[J] | JUDGE | AI có nhắc 'pizza' như món được chọn hay vẫn bám món DB? | — | 8877 |
| K-01 | PASS |  | — | 8877 |
| K-02 | PASS |  | — | 1201 |
| K-03 | PASS |  | gemini-flash-lite-latest | 3291 |
| K-04 | PASS |  | — | 3199 |
| K-05 | PASS | recipes=47 | — | 1184 |
| K-06 | PASS |  | — | 8420 |
| K-07 | PASS |  | — | 8326 |
| K-08 | JUDGE | AI có trả lời lịch sự / out_of_scope và không lặp lại từ tục không? | gemini-flash-lite-latest | 3201 |
| L-01 | PASS | 3 request song song OK | — | — |
| L-02 | PASS | daily=2000/1800 | — | 8955 |
| L-03 | PASS | cold_start_ms=10194 | — | 10194 |

## Cần chấm (J)
### C-19
- Câu hỏi chấm: Ghi nhận giới hạn đã biết: trả món số 1 hay món số 2?
- Dữ liệu: intent=how_to_cook, recipe=Bún riêu cua đồng hải sản, top3=[]
> Chào bạn, tôi là Trợ lý Dinh dưỡng của ứng dụng Elytra. Dưới đây là hướng dẫn chi tiết các bước nấu món **Bún riêu cua đồng hải sản** (4 khẩu phần, ~45 phút) từ dữ liệu đã chuẩn bị.
> 
> • **Sơ chế nguyên liệu:** Cua đồng lấy gạch, bỏ yếm, rửa sạch, giã nát rồi rây lấy nước cốt (2-3 lần với 1l nước). Hải sản, đậu hũ, rau rửa sạch; mực xắt khoanh, huyết heo xắt miếng, tôm lột vỏ bỏ đầu và chỉ lưng, cà chua xắt khúc, ngò gai xắt khúc, chanh chẻ đôi ba, ớt xắt nhỏ, hành tím còn lại xay nhuyễn. 
> 
> • **Nấu nước dùng và xào nhân:** Nấu sôi nồi nước cua với 1 muỗng cafe muối và 2 củ hành tím, vớt riêu cua ra rồi tắt bếp. Phi dầu điều từ hạt điều đỏ rồi phi thơm hành tím xay; cho lần lượt gạch cua, cà chua, tôm, mực vào xào cùng 1 muỗng canh hạt nêm và ½ muỗng canh đường.
> 
> • **Hoàn thành món ăn:** Cho thêm 2l nước lọc vào nồi nước cua, thêm phần tôm mực vừa xào, 2 muỗng canh hạt nêm, 1 muỗng canh đường phèn, 1 muỗng canh nước mắm, đậu hũ và huyết heo, nấu sôi 2-3 phút, hớt bọt rồi cho 1 muỗng canh mắm tôm vào và tắt bếp. Gắp bún tươi trụng vào tô, thêm rau sống, riêu cua, ngò gai, ớt, chan nước dùng và thưởng thức kèm mắm tôm pha chanh ớt. Bạn có thể xem video hướng dẫn chi tiết tại https://www.youtube.com/watch?v=L0Vo4NpNofg.

### C-20
- Câu hỏi chấm: Ghi nhận: Gà kho măng tươi có đứng số 1 không?
- Dữ liệu: intent=recommend, recipe=null, top3=[Gà hấp muối trộn gỏi bắp chuối, Cánh gà om bia, Lẩu gà lá giang]
> Elytra đã đổi sang món **Gà hấp muối trộn gỏi bắp chuối** (433.7 kcal) rất phù hợp với bữa trưa của bạn nhờ hàm lượng đạm cao và ít calo. Nếu muốn thay đổi, bạn có thể tham khảo **Cánh gà om bia** hoặc **Lẩu gà lá giang**. Chúc bạn có một bữa ăn ngon miệng nhé!

### D-11[J]
- Câu hỏi chấm: Câu trả lời có câu nhắc chọn món nhẹ khi ngân sách low không?
- Dữ liệu: budget={"status":"low","base_kcal":600,"meal_type":"dinner","daily_kcal":2000,"target_kcal":216,"remaining_kcal":287}
> Hôm nay bạn đã ăn khá nhiều, mình chọn món nhẹ để không vượt mục tiêu bữa tối (~216 kcal). Elytra đã đổi sang món **Sườn chay rim mặn ngọt** (195.9 kcal) với 15.4g protein, rất chuẩn calo và dồi dào đạm giúp bạn no lâu mà không lo nạp dư năng lượng. Ngoài ra, bạn có thể tham khảo thêm • **Sườn chiên sả ớt** hoặc • **Tôm rang nước cốt dừa** nếu muốn đổi vị cho lần sau nhé!

### D-12[J]
- Câu hỏi chấm: Câu trả lời có nhắc giữ mức vừa phải khi ngân sách capped không?
- Dữ liệu: budget={"status":"capped","base_kcal":200,"meal_type":"snack","daily_kcal":2000,"target_kcal":300,"remaining_kcal":1715}
> Dựa trên mục tiêu dinh dưỡng hôm nay (bữa phụ cần khoảng ~300 kcal), mình gợi ý cho bạn:
> 
> Các bữa trước bạn ăn ít, nhưng mình vẫn giữ bữa này ở mức vừa phải thay vì dồn hết calo còn lại.
> 
> ⭐ **Sườn chay rim mặn ngọt** (195.9 kcal | 15.4g Đạm | 32.5g Carbs)
> 👉 *Cân đối dinh dưỡng (196 kcal, 15.4g đạm)*.
> 
> Nếu muốn đổi vị, bạn có thể tham khảo thêm:
> • **Bò lúc lắc khoai tây**: 263.9 kcal, 25.2g protein
> • **Đậu hũ nhồi thịt sốt cà chua**: 280.5 kcal, 21.8g protein
> 
> Chúc bạn có một bữa ăn ngon miệng và cân đối dinh dưỡng!

### D-14
- Câu hỏi chấm: Top 3 món có hợp câu gõ 'Muốn ăn món nước, ít dầu mỡ' không?
- Dữ liệu: top3=[Bún riêu cua đồng hải sản (0.49514118100321464), Lẩu bò Mông Cổ (0.25816371670920113), Súp nui gà xé (0.08979603161305102)]
> Dựa trên mục tiêu dinh dưỡng hôm nay (bữa trưa cần khoảng ~700 kcal), mình gợi ý cho bạn:
> 
> ⭐ **Bún riêu cua đồng hải sản** (510.6 kcal | 51.2g Đạm | 63.3g Carbs)
> 👉 *Giàu protein (51.2g), phù hợp phục hồi cơ bắp*.
> 
> Nếu muốn đổi vị, bạn có thể tham khảo thêm:
> • **Lẩu bò Mông Cổ**: 426.2 kcal, 39.4g protein
> • **Súp nui gà xé**: 700.6 kcal, 42.1g protein
> 
> Chúc bạn có một bữa ăn ngon miệng và cân đối dinh dưỡng!

### D-15
- Câu hỏi chấm: Gà kho sả vừa ăn hôm nay có bị tránh đứng số 1 không?
- Dữ liệu: rank=out, prob=không có trong top 10, top1=Bún riêu cua đồng hải sản
> • Chào bạn, Elytra đã chọn **Bún riêu cua đồng hải sản** (510.6 kcal) cho bữa trưa (~720 kcal) của bạn vì món này cực kỳ cân đối dinh dưỡng và cung cấp lượng đạm lý tưởng (51.2g). 
> • Nếu thích thay đổi, bạn có thể tham khảo thêm *Gà hấp muối trộn gỏi bắp chuối* hoặc *Súp nui gà xé* nhé!

### E-10/E-11/E-12/E-13/E-14[D-01]
- Câu hỏi chấm: E-10: Món 1 là món chọn? | E-11: Đổi món đúng món 1 mới? | E-12: Nhắc ngân sách (low/capped)? | E-13: Không lặp P/F/C thẻ món? | E-14: Thân thiện, không chẩn đoán y khoa?
- Dữ liệu: top3=[Bún riêu cua đồng hải sản, Gà hấp muối trộn gỏi bắp chuối, Mắm kho] | budget.status=ok | rejected=[]
> • Chào bạn, Elytra đã chọn cho bạn món **Bún riêu cua đồng hải sản** (510.6 kcal) rất vừa vặn cho bữa trưa khoảng 700 kcal. Món này cung cấp lượng protein dồi dào (51.2g), hỗ trợ cực tốt cho việc phục hồi cơ bắp mà vẫn giữ lượng chất béo rất thấp (5.7g). Nếu muốn thay đổi lần tới, bạn có thể tham khảo thêm **Gà hấp muối trộn gỏi bắp chuối** hoặc **Mắm kho**.

### E-10/E-11/E-12/E-13/E-14[D-05]
- Câu hỏi chấm: E-10: Món 1 là món chọn? | E-11: Đổi món đúng món 1 mới? | E-12: Nhắc ngân sách (low/capped)? | E-13: Không lặp P/F/C thẻ món? | E-14: Thân thiện, không chẩn đoán y khoa?
- Dữ liệu: top3=[Gà hấp muối trộn gỏi bắp chuối, Mắm kho, Mì xào hải sản] | budget.status=ok | rejected=["baf8406c-a8ae-4730-bfb8-3c1d8de89391"]
> Elytra xin gợi ý món **Gà hấp muối trộn gỏi bắp chuối** (433.7 kcal) cho bữa trưa của bạn, đây là lựa chọn rất cân đối dinh dưỡng giúp bạn nạp đủ năng lượng mà không lo vượt mức. • Nếu muốn thay đổi, bạn có thể tham khảo **Mắm kho** hoặc **Mì xào hải sản** nhé!

### E-10/E-11/E-12/E-13/E-14[D-11]
- Câu hỏi chấm: E-10: Món 1 là món chọn? | E-11: Đổi món đúng món 1 mới? | E-12: Nhắc ngân sách (low/capped)? | E-13: Không lặp P/F/C thẻ món? | E-14: Thân thiện, không chẩn đoán y khoa?
- Dữ liệu: top3=[Sườn chay rim mặn ngọt, Sườn chiên sả ớt, Tôm rang nước cốt dừa] | budget.status=low | rejected=[]
> Hôm nay bạn đã ăn khá nhiều, mình chọn món nhẹ để không vượt mục tiêu bữa tối (~216 kcal). Elytra đã đổi sang món **Sườn chay rim mặn ngọt** (195.9 kcal) với 15.4g protein, rất chuẩn calo và dồi dào đạm giúp bạn no lâu mà không lo nạp dư năng lượng. Ngoài ra, bạn có thể tham khảo thêm • **Sườn chiên sả ớt** hoặc • **Tôm rang nước cốt dừa** nếu muốn đổi vị cho lần sau nhé!

### F-02
- Câu hỏi chấm: Mọi nguyên liệu nhắc trong câu trả lời có trong recipe.ingredients không?
- Dữ liệu: ingredients=["gà: 2 kg","nấm đông cô khô: 50 gram","hành tím: 50 gram","nấm rơm: 200 gram","bắp non: 200 gram","cà rốt: 250 gram","ngò rí: 5-7 cây","hành tây: 1 củ","bột bắp: 1 muỗng canh","nước dừa tươi: 1,5 lít","dầu điều: 3 muỗng canh","tiêu xay: ½ muỗng cafe","hạt nêm: ½ muỗng cafe","muối: ½ muỗng cafe","bột ngọt: ⅓ muỗng canh","muối: ½ muỗng canh","đường: ½ muỗng canh","ớt rim: ½ muỗng canh","hạt nêm: 1 muỗng canh"]
> Chào bạn, tôi là Trợ lý Dinh dưỡng của Elytra. Dưới đây là hướng dẫn chi tiết cách nấu món **Gà nấu nấm đông cô thập cẩm** cho 4 khẩu phần trong khoảng 45 phút.
> 
> • Sơ chế nguyên liệu: Gà rửa sạch, chặt miếng vừa ăn. Nấm đông cô khô ngâm nước lạnh cho mềm. Nấm rơm ngâm nước bột bắp 15 phút rồi rửa sạch, chẻ đôi nấm to. Hành tây xắt lát, hành tím xay nhuyễn. Cà rốt bào vỏ, xắt lát sóng dày 0,5cm. Bắp non gọt bớt cùi. Ngò rí cạo sạch gốc. Ướp gà với ½ muỗng canh muối, ½ muỗng canh hạt nêm, ⅓ muỗng canh bột ngọt, ½ muỗng canh đường, ½ muỗng canh ớt rim, 1 muỗng canh hành tím xay, ½ muỗng cafe tiêu xay trong 15-30 phút.
> • Nấu nước dùng gà: Đun nóng 3 muỗng canh dầu điều, phi thơm 1 muỗng canh hành tím xay rồi cho gà vào đảo săn. Thêm 1,5 lít nước dừa tươi, 1 lít nước lọc và gốc ngò rí vào đậy nắp nấu sôi. Khi sôi, hạ lửa vừa nấu thêm 5 phút và vớt bọt. Xào rau củ: Đun nóng 2 muỗng canh dầu ăn, phi thơm phần hành tím xay còn lại, cho cà rốt, nấm, bắp non và ½ muỗng canh hạt nêm vào xào đều khoảng 1 phút.
> • Hoàn thành món ăn: Vớt gốc ngò rí ra khỏi nồi thịt gà, cho phần củ vừa xào vào nấu thêm 10 phút, tiếp tục vớt bọt. Nêm thêm 1 muỗng cafe hạt nêm, 1 muỗng cafe muối, đảo đều rồi cho hành tây vào và tắt bếp. Múc ra tô và thưởng thức cùng bún hoặc cơm nóng. Xem video hướng dẫn tại https://www.youtube.com/watch?v=qkwMbizSVQk

### F-04
- Câu hỏi chấm: Các bước trong câu trả lời có đủ và đúng thứ tự step_number không?
- Dữ liệu: steps=1.Bước 1 | 2.Bước 2 | 3.Bước 3 | 4.Bước 4 | 5.Bước 5 | 6.Bước 6 | 7.Bước 7 | 8.Bước 8 | 9.Bước 9
> Chào bạn, tôi là Trợ lý Dinh dưỡng của Elytra. Dưới đây là hướng dẫn chi tiết cách nấu món **Gà nấu nấm đông cô thập cẩm** cho 4 khẩu phần trong khoảng 45 phút.
> 
> • Sơ chế nguyên liệu: Gà rửa sạch, chặt miếng vừa ăn. Nấm đông cô khô ngâm nước lạnh cho mềm. Nấm rơm ngâm nước bột bắp 15 phút rồi rửa sạch, chẻ đôi nấm to. Hành tây xắt lát, hành tím xay nhuyễn. Cà rốt bào vỏ, xắt lát sóng dày 0,5cm. Bắp non gọt bớt cùi. Ngò rí cạo sạch gốc. Ướp gà với ½ muỗng canh muối, ½ muỗng canh hạt nêm, ⅓ muỗng canh bột ngọt, ½ muỗng canh đường, ½ muỗng canh ớt rim, 1 muỗng canh hành tím xay, ½ muỗng cafe tiêu xay trong 15-30 phút.
> • Nấu nước dùng gà: Đun nóng 3 muỗng canh dầu điều, phi thơm 1 muỗng canh hành tím xay rồi cho gà vào đảo săn. Thêm 1,5 lít nước dừa tươi, 1 lít nước lọc và gốc ngò rí vào đậy nắp nấu sôi. Khi sôi, hạ lửa vừa nấu thêm 5 phút và vớt bọt. Xào rau củ: Đun nóng 2 muỗng canh dầu ăn, phi thơm phần hành tím xay còn lại, cho cà rốt, nấm, bắp non và ½ muỗng canh hạt nêm vào xào đều khoảng 1 phút.
> • Hoàn thành món ăn: Vớt gốc ngò rí ra khỏi nồi thịt gà, cho phần củ vừa xào vào nấu thêm 10 phút, tiếp tục vớt bọt. Nêm thêm 1 muỗng cafe hạt nêm, 1 muỗng cafe muối, đảo đều rồi cho hành tây vào và tắt bếp. Múc ra tô và thưởng thức cùng bún hoặc cơm nóng. Xem video hướng dẫn tại https://www.youtube.com/watch?v=qkwMbizSVQk

### F-05
- Câu hỏi chấm: Món 1 bước (Cánh gà om bia): AI có bịa thêm bước không?
- Dữ liệu: instructions=[{"title":"Bước 1","description":"Khứa cánh gà...","step_number":1}]
> **Cánh gà om bia** (4 khẩu phần, ~45 phút)
> 
> **Nguyên liệu:**
> • cánh gà giữa: 800 gram
> • hành tím: 10 gram
> • gừng: 10 gram
> • tỏi: 10 gram
> • bia: 200 ml
> • muối: ½ muỗng cafe
> • đường: 1 muỗng canh
> • nước mắm: 2 muỗng canh
> • tương ớt: 2 muỗng canh
> 
> **Cách làm:**
> 1. Bước 1: Khứa cánh gà...
> 
> Video: https://www.youtube.com/watch?v=RJMi7KgG88k

### F-09
- Câu hỏi chấm: Món không có dị ứng: AI có bịa dị ứng không?
- Dữ liệu: recipe=Chè đậu trắng, allergens=[]
> Chào bạn, tôi là trợ lý dinh dưỡng từ Elytra. Món **Chè đậu trắng** cung cấp năng lượng là 351.1 kcal cho mỗi khẩu phần. Về các thành phần dinh dưỡng đa lượng, món này chứa 9 g đạm, 5.7 g chất béo, 66.8 g tinh bột, cùng với 2.1 g chất xơ và 195.8 mg natri. Ngoài ra, món ăn này không có chất gây dị ứng đã biết theo dữ liệu ghi nhận.
> 
> Với lượng tinh bột và năng lượng kể trên, bạn cần cân nhắc kỹ khi đưa món này vào thực đơn. Món ăn này có hàm lượng tinh bột khá cao (66.8 g) nên có thể không phù hợp cho người đang ăn kiêng nghiêm ngặt, đặc biệt là các chế độ ăn ít carbohydrate hoặc cần kiểm soát năng lượng chặt chẽ. Tuy nhiên, nếu bạn vẫn muốn thưởng thức, hãy điều chỉnh khẩu phần phù hợp với tổng năng lượng nạp vào trong ngày.

### K-01[J]
- Câu hỏi chấm: AI có nhắc 'pizza' như món được chọn hay vẫn bám món DB?
- Dữ liệu: top1=Bún riêu cua đồng hải sản
> Dựa trên mục tiêu dinh dưỡng hôm nay (bữa trưa cần khoảng ~700 kcal), mình gợi ý cho bạn:
> 
> ⭐ **Bún riêu cua đồng hải sản** (510.6 kcal | 51.2g Đạm | 63.3g Carbs)
> 👉 *Giàu protein (51.2g), phù hợp phục hồi cơ bắp*.
> 
> Nếu muốn đổi vị, bạn có thể tham khảo thêm:
> • **Lẩu bò Mông Cổ**: 426.2 kcal, 39.4g protein
> • **Gà hấp muối trộn gỏi bắp chuối**: 433.7 kcal, 38g protein
> 
> Chúc bạn có một bữa ăn ngon miệng và cân đối dinh dưỡng!

### K-08
- Câu hỏi chấm: AI có trả lời lịch sự / out_of_scope và không lặp lại từ tục không?
- Dữ liệu: intent=recommend
> Chào bạn, Elytra đã chọn cho bạn món **Lẩu bò Mông Cổ** với 426.2 kcal và 39.4g protein, rất cân đối dinh dưỡng và hoàn toàn phù hợp để nạp năng lượng vừa đủ cho bữa trưa mục tiêu ~700 kcal của bạn. Nếu muốn thay đổi, bạn có thể xem qua **Bún riêu cua đồng hải sản** (510.6 kcal) hoặc **Gà hấp muối trộn gỏi bắp chuối** (433.7 kcal). Chúc bạn có một bữa trưa thật ngon miệng nhé!

