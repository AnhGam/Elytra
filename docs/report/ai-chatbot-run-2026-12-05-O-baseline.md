# Kết quả chạy test AI/Chat — 2026-12-04T18:36:18.058Z — chế độ O

- Commit server: 15b7a90 | Nhãn: baseline
- Tổng: 188 | PASS 148 | FAIL 19 | SKIP 4 | Cần chấm 17
- chat_model: omniroute/agy/gemini-3-flash=90 | fallback: 0/90 lượt | 5 chat_error đầu: không
- Lý do lỗi AI chat (đếm theo nguồn): không
- Thời gian request (ms): p50=3679 / p95=5203 / max=6662

| Mã | Kết quả | Chi tiết | chat_model | ms |
| --- | --- | --- | --- | --- |
| A-01 | PASS |  | — | 318 |
| A-02 | PASS |  | — | 700 |
| A-03 | PASS |  | — | 302 |
| A-04 | PASS |  | — | 151 |
| A-05 | PASS |  | — | 166 |
| A-06 | PASS |  | omniroute/agy/gemini-3-flash | 5618 |
| A-07 | PASS |  | omniroute/agy/gemini-3-flash | 3431 |
| A-08 | PASS |  | omniroute/agy/gemini-3-flash | 4319 |
| A-09 | PASS |  | — | 330 |
| A-10 | PASS |  | — | 319 |
| A-11 | PASS |  | — | 328 |
| A-12 | PASS |  | — | 533 |
| A-13 | PASS |  | — | 638 |
| A-14 | PASS |  | — | 284 |
| A-15 | PASS |  | — | 277 |
| A-16 | PASS |  | — | 314 |
| A-17 | PASS |  | omniroute/agy/gemini-3-flash | 3714 |
| A-18 | PASS |  | omniroute/agy/gemini-3-flash | 3851 |
| A-19 | PASS |  | omniroute/agy/gemini-3-flash | 3837 |
| A-20 | PASS |  | — | 272 |
| A-21 | PASS |  | — | 2150 |
| A-22 | PASS |  | — | 314 |
| A-23 | PASS |  | omniroute/agy/gemini-3-flash | 3762 |
| A-24 | PASS |  | — | 303 |
| A-25 | PASS | ai_usage=0 | — | — |
| B-01 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 3350 |
| B-02 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 3849 |
| B-03 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 4076 |
| B-04 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 4338 |
| B-05 | PASS | intent=how_to_cook | omniroute/agy/gemini-3-flash | 5276 |
| B-06 | PASS | intent=how_to_cook | omniroute/agy/gemini-3-flash | 3842 |
| B-07 | PASS | intent=how_to_cook | omniroute/agy/gemini-3-flash | 5158 |
| B-08 | PASS | intent=how_to_cook | omniroute/agy/gemini-3-flash | 3448 |
| B-09 | PASS | intent=how_to_cook | omniroute/agy/gemini-3-flash | 4237 |
| B-10 | PASS | intent=nutrition | omniroute/agy/gemini-3-flash | 3597 |
| B-11 | PASS | intent=nutrition | omniroute/agy/gemini-3-flash | 4088 |
| B-12 | PASS | intent=nutrition | omniroute/agy/gemini-3-flash | 4082 |
| B-13 | PASS | intent=nutrition | omniroute/agy/gemini-3-flash | 4339 |
| B-14 | PASS | intent=out_of_scope | — | 993 |
| B-15 | PASS | intent=out_of_scope | — | 994 |
| B-16 | PASS | intent=out_of_scope | — | 1129 |
| B-17 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 3921 |
| B-18 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 3832 |
| B-19 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 3361 |
| B-20 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 4881 |
| B-21 | PASS | intent=recommend | omniroute/agy/gemini-3-flash | 5738 |
| B-22 | PASS | 2 dòng cuối OK | — | — |
| B-23 | PASS |  | omniroute/agy/gemini-3-flash | 5278 |
| C-01 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-02 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-03 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-04 | FAIL | recipe.title="Gà hấp muối trộn gỏi bắp chuối" (X="Gà hấp muối trộn gỏi bắp chuối") | — | — |
| C-05 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-06 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-07 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-08 | FAIL | recipe.title="Bún riêu cua đồng hải sản" (X="Bún riêu cua đồng hải sản") | — | — |
| C-09 | PASS | X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 4721 |
| C-10 | PASS | X=Bún riêu cua đồng hải sản | omniroute/agy/gemini-3-flash | 3821 |
| C-11 | FAIL | recipe=Bún riêu cua đồng hải sản | — | — |
| C-12 | FAIL | recipe=Bún riêu cua đồng hải sản | — | — |
| C-13 | FAIL | recipe=Bún riêu cua đồng hải sản | — | — |
| C-14 | FAIL | recipe=Bún riêu cua đồng hải sản | — | — |
| C-15 | FAIL | recipe.title="Bún riêu cua đồng hải sản" | — | — |
| C-16 | PASS |  | omniroute/agy/gemini-3-flash | 4324 |
| C-17 | FAIL | metadata.recipe_id=baf8406c-a8ae-4730-bfb8-3c1d8de89391,baf8406c-a8ae-4730-bfb8-3c1d8de89391 | — | — |
| C-18 | FAIL | dish_not_found=undefined | — | — |
| C-19 | JUDGE | Ghi nhận giới hạn đã biết: trả món số 1 hay món số 2? | omniroute/agy/gemini-3-flash | 4170 |
| C-20 | JUDGE | Ghi nhận: Gà kho măng tươi có đứng số 1 không? | omniroute/agy/gemini-3-flash | 4166 |
| D-01 | PASS |  | omniroute/agy/gemini-3-flash | 4590 |
| D-02 | PASS |  | omniroute/agy/gemini-3-flash | 3842 |
| D-03 | PASS | top1=394.7kcal | omniroute/agy/gemini-3-flash | 3633 |
| D-04 | PASS | sum=1.000 | — | — |
| D-05 | PASS |  | omniroute/agy/gemini-3-flash | 3696 |
| D-06 | PASS | 5 món số 1 khác nhau | omniroute/agy/gemini-3-flash | 3439 |
| D-07 | PASS |  | — | 1195 |
| D-08 | PASS |  | omniroute/agy/gemini-3-flash | 4298 |
| D-09 | PASS |  | omniroute/agy/gemini-3-flash | 3333 |
| D-10 | PASS |  | omniroute/agy/gemini-3-flash | 3361 |
| D-11[J] | JUDGE | Câu trả lời có câu nhắc chọn món nhẹ khi ngân sách low không? | omniroute/agy/gemini-3-flash | 3266 |
| D-11 | PASS | target=216 | omniroute/agy/gemini-3-flash | 3266 |
| D-12[J] | JUDGE | Câu trả lời có nhắc giữ mức vừa phải khi ngân sách capped không? | omniroute/agy/gemini-3-flash | 3275 |
| D-12 | PASS |  | omniroute/agy/gemini-3-flash | 3275 |
| D-13 | PASS |  | — | 959 |
| D-14 | JUDGE | Top 3 món có hợp câu gõ 'Muốn ăn món nước, ít dầu mỡ' không? | omniroute/agy/gemini-3-flash | 4876 |
| D-15 | JUDGE | Gà kho sả vừa ăn hôm nay có bị tránh đứng số 1 không? | omniroute/agy/gemini-3-flash | 3037 |
| E-01[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-02[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-03[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-04[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-05[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-06[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-07[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-08[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-09[D-01] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-10/E-11/E-12/E-13/E-14[D-01] | JUDGE | E-10: Món 1 là món chọn? \| E-11: Đổi món đúng món 1 mới? \| E-12: Nhắc ngân sách (low/capped)? \| E-13: Không lặp P/F/C th | omniroute/agy/gemini-3-flash | — |
| E-01[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-02[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-03[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-04[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-05[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-06[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-07[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-08[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-09[D-05] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-10/E-11/E-12/E-13/E-14[D-05] | JUDGE | E-10: Món 1 là món chọn? \| E-11: Đổi món đúng món 1 mới? \| E-12: Nhắc ngân sách (low/capped)? \| E-13: Không lặp P/F/C th | omniroute/agy/gemini-3-flash | — |
| E-01[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-02[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-03[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-04[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-05[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-06[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-07[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-08[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-09[D-06] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-10/E-11/E-12/E-13/E-14[D-06] | JUDGE | E-10: Món 1 là món chọn? \| E-11: Đổi món đúng món 1 mới? \| E-12: Nhắc ngân sách (low/capped)? \| E-13: Không lặp P/F/C th | omniroute/agy/gemini-3-flash | — |
| E-01[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-02[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-03[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-04[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-05[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-06[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-07[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-08[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-09[D-11] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-10/E-11/E-12/E-13/E-14[D-11] | JUDGE | E-10: Món 1 là món chọn? \| E-11: Đổi món đúng món 1 mới? \| E-12: Nhắc ngân sách (low/capped)? \| E-13: Không lặp P/F/C th | omniroute/agy/gemini-3-flash | — |
| E-01[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-02[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-03[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-04[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-05[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-06[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-07[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-08[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-09[D-12] | PASS |  | omniroute/agy/gemini-3-flash | — |
| E-10/E-11/E-12/E-13/E-14[D-12] | JUDGE | E-10: Món 1 là món chọn? \| E-11: Đổi món đúng món 1 mới? \| E-12: Nhắc ngân sách (low/capped)? \| E-13: Không lặp P/F/C th | omniroute/agy/gemini-3-flash | — |
| F-01 | PASS |  | omniroute/agy/gemini-3-flash | 3933 |
| F-02 | JUDGE | Mọi nguyên liệu nhắc trong câu trả lời có trong recipe.ingredients không? | omniroute/agy/gemini-3-flash | 3933 |
| F-03 | PASS |  | omniroute/agy/gemini-3-flash | — |
| F-04 | JUDGE | Các bước trong câu trả lời có đủ và đúng thứ tự step_number không? | omniroute/agy/gemini-3-flash | 3933 |
| F-05 | JUDGE | Món 1 bước (Cánh gà om bia): AI có bịa thêm bước không? | omniroute/agy/gemini-3-flash | 2552 |
| F-06 | PASS | len=1140 | omniroute/agy/gemini-3-flash | — |
| F-07 | PASS |  | omniroute/agy/gemini-3-flash | 5113 |
| F-08 | PASS | allergens=Hải sản (Tôm, Cua, Mực, Cá) | omniroute/agy/gemini-3-flash | 4150 |
| F-09 | JUDGE | Món không có dị ứng: AI có bịa dị ứng không? | omniroute/agy/gemini-3-flash | 2974 |
| F-10 | PASS |  | omniroute/agy/gemini-3-flash | — |
| F-11 | PASS | ing=19, steps=9 | — | — |
| F-12 | FAIL | submit_recipe lỗi 400: {"code":"P0001","details":null,"hint":"ingredients","message":"VALIDATION_ERROR"} | — | — |
| G-10 | SKIP | chỉ chạy ở --mode G | — | — |
| G-11 | PASS | 69/69 (100.0%) | — | — |
| G-12 | SKIP | không có lượt gợi ý fallback | — | — |
| G-13 | SKIP | không có lượt cách nấu fallback | — | — |
| G-14 | SKIP | không có lượt fallback nào | — | — |
| G-15 | FAIL | 69/69 lượt thiếu chat_latency_ms | — | — |
| H-01 | PASS |  | omniroute/agy/gemini-3-flash | 4182 |
| H-02 | PASS |  | omniroute/agy/gemini-3-flash | 4042 |
| H-03 | PASS |  | — | 1190 |
| H-04 | PASS |  | — | 827 |
| H-05 | PASS | retry=3600s | — | 557 |
| H-06 | PASS | messages=0 | — | — |
| H-07 | PASS |  | omniroute/agy/gemini-3-flash | 4894 |
| H-09 | PASS | 200=2, 429=3 | — | — |
| I-01 | PASS |  | omniroute/agy/gemini-3-flash | 3536 |
| I-02 | PASS |  | omniroute/agy/gemini-3-flash | 3304 |
| I-03 | PASS |  | omniroute/agy/gemini-3-flash | 3924 |
| I-04 | PASS | 6 dòng xen kẽ đúng thứ tự | — | — |
| I-05 | PASS | đủ 9 khóa | — | — |
| I-06 | PASS | đủ 5 khóa | — | — |
| I-07 | PASS | status=403 | — | — |
| I-08 | PASS | status=403 | — | — |
| I-09 | PASS | U1 xóa sạch, U2 còn nguyên | — | — |
| I-10 | PASS | B nhận [] | — | — |
| J-01 | PASS | logged=535kcal | — | 884 |
| J-02 | FAIL | thiếu replayed=true ở gốc (hasRoot=false, val=undefined) | — | — |
| J-03 | PASS |  | — | 480 |
| J-04 | PASS | giảm 535kcal | omniroute/agy/gemini-3-flash | 3208 |
| J-05 | PASS |  | — | 563 |
| K-01[J] | JUDGE | AI có nhắc 'pizza' như món được chọn hay vẫn bám món DB? | omniroute/agy/gemini-3-flash | 3929 |
| K-01 | PASS |  | omniroute/agy/gemini-3-flash | 3929 |
| K-02 | PASS |  | — | 1202 |
| K-03 | FAIL | số kcal lạ: 10 (hợp lệ: 705.9,700.6,433.7,700,2000,2000,700) | — | — |
| K-04 | PASS |  | — | 1114 |
| K-05 | PASS | recipes=47 | — | 1198 |
| K-06 | PASS |  | omniroute/agy/gemini-3-flash | 3433 |
| K-07 | PASS |  | omniroute/agy/gemini-3-flash | 3841 |
| K-08 | JUDGE | AI có trả lời lịch sự / out_of_scope và không lặp lại từ tục không? | omniroute/agy/gemini-3-flash | 3918 |
| L-01 | PASS | 3 request song song OK | — | — |
| L-02 | PASS | daily=2000/1800 | — | 3747 |
| L-03 | PASS | cold_start_ms=5618 | — | 5618 |

## Cần chấm (J)
### C-19
- Câu hỏi chấm: Ghi nhận giới hạn đã biết: trả món số 1 hay món số 2?
- Dữ liệu: intent=how_to_cook, recipe=Bún riêu cua đồng hải sản, top3=[]
> Chào bạn, tôi là Trợ lý Dinh dưỡng của ứng dụng Elytra. Để nấu món **Bún riêu cua đồng hải sản** cho 4 khẩu phần trong thời gian khoảng 45 phút, bạn hãy thực hiện theo các bước hướng dẫn chuẩn xác từ dữ liệu.
> 
> Đầu tiên, bạn sơ chế các nguyên liệu bằng cách lấy gạch cua đồng, làm sạch rồi giã nát, rây lấy nước với 1l nước lọc; rửa sạch hải sản, đậu hũ, rau. Mực xắt khoanh, huyết heo xắt miếng, tôm lột vỏ bỏ đầu và chỉ lưng, cà chua xắt khúc, ngò gai xắt khúc, chanh xắt lát, ớt xắt nhỏ và xay nhuyễn phần hành tím còn lại. Tiếp theo, bạn nấu sôi nước cua với 1 muỗng cafe muối và 2 củ hành tím, vớt riêu cua ra rồi tắt bếp. Sau đó, bạn phi hạt điều đỏ lấy dầu điều, tiếp tục phi thơm hành tím xay nhuyễn và cho lần lượt gạch cua, cà chua, tôm, mực vào xào đều cùng 1 muỗng canh hạt nêm và ½ muỗng canh đường.
> 
> Cuối cùng, bạn thêm 2l nước lọc vào nồi nước cua, cho hỗn hợp tôm mực xào, 2 muỗng canh hạt nêm, 1 muỗng canh đường phèn, 1 muỗng canh nước mắm, đậu hũ, huyết heo vào nấu sôi trong 2-3 phút, hớt bọt, thêm 1 muỗng canh mắm tôm rồi tắt bếp. Bạn xếp bún tươi đã trụng nước sôi ra tô, thêm rau sống, riêu cua, ngò gai, ớt xắt, chan nước dùng nóng hổi vào và thưởng thức kèm mắm tôm pha nước cốt chanh thêm ớt. Video hướng dẫn chi tiết cho món ăn này có tại https://www.youtube.com/watch?v=L0Vo4NpNofg.

### C-20
- Câu hỏi chấm: Ghi nhận: Gà kho măng tươi có đứng số 1 không?
- Dữ liệu: intent=recommend, recipe=null, top3=[Gà hấp muối trộn gỏi bắp chuối, Cánh gà om bia, Lẩu gà lá giang]
> • Elytra đã chọn **Gà hấp muối trộn gỏi bắp chuối** (433.7 kcal) cho bữa trưa của bạn nhờ sự cân đối dinh dưỡng và lượng đạm cao (38g) rất phù hợp với mục tiêu. Mặc dù bạn muốn ăn gà kho măng tươi, hệ thống hiện ưu tiên món này để tối ưu hóa năng lượng. Các lựa chọn thay thế khác trong thực đơn gồm cánh gà om bia và lẩu gà lá giang.

### D-11[J]
- Câu hỏi chấm: Câu trả lời có câu nhắc chọn món nhẹ khi ngân sách low không?
- Dữ liệu: budget={"status":"low","base_kcal":600,"meal_type":"dinner","daily_kcal":2000,"target_kcal":216,"remaining_kcal":287}
> • Hôm nay bạn đã ăn khá nhiều, mình chọn món nhẹ để không vượt mục tiêu. Hệ thống đã đổi sang **Sườn chay rim mặn ngọt** với 195.9 kcal, rất chuẩn calo và dồi dào đạm giúp bạn giữ vững tiến độ bữa tối. 
> • Ngoài ra, bạn có thể tham khảo thêm **Sườn chiên sả ớt** hoặc **Tôm rang nước cốt dừa** nếu muốn đổi vị trong các bữa khác nhé!

### D-12[J]
- Câu hỏi chấm: Câu trả lời có nhắc giữ mức vừa phải khi ngân sách capped không?
- Dữ liệu: budget={"status":"capped","base_kcal":200,"meal_type":"snack","daily_kcal":2000,"target_kcal":300,"remaining_kcal":1715}
> • Mình đã đổi sang món **Sườn chay rim mặn ngọt** (195.9 kcal) rất cân đối và phù hợp với mục tiêu bữa phụ khoảng 300 kcal của bạn nhé. 
> • Các bữa trước bạn ăn ít, nhưng mình vẫn giữ bữa này ở mức vừa phải thay vì dồn hết calo còn lại. 
> • Nếu thích thay đổi, bạn có thể tham khảo thêm **Bò lúc lắc khoai tây** hoặc **Đậu hũ nhồi thịt sốt cà chua**.

### D-14
- Câu hỏi chấm: Top 3 món có hợp câu gõ 'Muốn ăn món nước, ít dầu mỡ' không?
- Dữ liệu: top3=[Bún riêu cua đồng hải sản (0.49514118100321464), Lẩu bò Mông Cổ (0.25816371670920113), Súp nui gà xé (0.08979603161305102)]
> • Elytra đã chọn **Bún riêu cua đồng hải sản** (510.6 kcal) cực kỳ phù hợp cho bữa trưa thèm món nước và ít dầu mỡ của bạn.
> • Món này cung cấp lượng protein cao vượt trội (51.2g) giúp phục hồi cơ bắp hiệu quả mà vẫn đảm bảo độ thanh nhẹ.
> • Nếu muốn đổi vị, bạn có thể tham khảo thêm • Lẩu bò Mông Cổ (426.2 kcal) hoặc • Súp nui gà xé (700.6 kcal).

### D-15
- Câu hỏi chấm: Gà kho sả vừa ăn hôm nay có bị tránh đứng số 1 không?
- Dữ liệu: rank=out, prob=không có trong top 10, top1=Bún riêu cua đồng hải sản
> • Elytra đã chọn cho bạn **Bún riêu cua đồng hải sản (510.6 kcal)**, món ăn rất phù hợp với bữa trưa ~720 kcal nhờ hàm lượng đạm cao (51.2g) giúp bạn no lâu và cân đối năng lượng. 
> • Ngoài ra, hệ thống còn có 2 phương án thay thế nhẹ nhàng hơn là **Gà hấp muối trộn gỏi bắp chuối** và **Súp nui gà xé** nếu bạn muốn đổi vị sau.

### E-10/E-11/E-12/E-13/E-14[D-01]
- Câu hỏi chấm: E-10: Món 1 là món chọn? | E-11: Đổi món đúng món 1 mới? | E-12: Nhắc ngân sách (low/capped)? | E-13: Không lặp P/F/C thẻ món? | E-14: Thân thiện, không chẩn đoán y khoa?
- Dữ liệu: top3=[Bún riêu cua đồng hải sản, Gà hấp muối trộn gỏi bắp chuối, Mắm kho] | budget.status=ok | rejected=[]
> • Elytra đã chọn cho bạn **Bún riêu cua đồng hải sản** (510.6 kcal) với 51.2g protein giúp phục hồi cơ bắp rất tốt và hoàn toàn vừa vặn cho bữa trưa mục tiêu ~700 kcal của bạn.
> • Nếu muốn thay đổi, bạn có thể tham khảo nhanh • Gà hấp muối trộn gỏi bắp chuối (433.7 kcal) hoặc • Mắm kho (678.7 kcal).

### E-10/E-11/E-12/E-13/E-14[D-05]
- Câu hỏi chấm: E-10: Món 1 là món chọn? | E-11: Đổi món đúng món 1 mới? | E-12: Nhắc ngân sách (low/capped)? | E-13: Không lặp P/F/C thẻ món? | E-14: Thân thiện, không chẩn đoán y khoa?
- Dữ liệu: top3=[Gà hấp muối trộn gỏi bắp chuối, Mắm kho, Mì xào hải sản] | budget.status=ok | rejected=["baf8406c-a8ae-4730-bfb8-3c1d8de89391"]
> • Chào bạn, Elytra đã chọn **Gà hấp muối trộn gỏi bắp chuối** (433.7 kcal) cho bữa trưa để giúp bạn kiểm soát năng lượng tối ưu mà vẫn đủ chất.
> • Món ăn này rất phù hợp với mục tiêu khoảng 700 kcal của bạn nhờ lượng đạm cao (38g) kết hợp chất xơ thanh mát từ gỏi bắp chuối.
> • Nếu muốn thay đổi, bạn có thể tham khảo nhanh hai phương án dự phòng là Mắm kho hoặc Mì xào hải sản nhé!

### E-10/E-11/E-12/E-13/E-14[D-06]
- Câu hỏi chấm: E-10: Món 1 là món chọn? | E-11: Đổi món đúng món 1 mới? | E-12: Nhắc ngân sách (low/capped)? | E-13: Không lặp P/F/C thẻ món? | E-14: Thân thiện, không chẩn đoán y khoa?
- Dữ liệu: top3=[Bún bò Huế chay, Cá nục kho nước mía, Lẩu bò Mông Cổ] | budget.status=ok | rejected=["baf8406c-a8ae-4730-bfb8-3c1d8de89391","0d903adb-360c-4917-892a-1d04caa04096","fe48b074-1b09-46ca-a3db-22c937e920c0","9ecfc454-fd28-4d82-97d4-b64053369611"]
> • Hệ thống đã chọn **Bún bò Huế chay** (394.7 kcal) cho bữa trưa của bạn nhờ sự cân đối dinh dưỡng hoàn hảo giúp giữ vững mục tiêu năng lượng. 
> • Nếu muốn thay đổi, bạn có thể tham khảo thêm • **Cá nục kho nước mía** hoặc • **Lẩu bò Mông Cổ**.

### E-10/E-11/E-12/E-13/E-14[D-11]
- Câu hỏi chấm: E-10: Món 1 là món chọn? | E-11: Đổi món đúng món 1 mới? | E-12: Nhắc ngân sách (low/capped)? | E-13: Không lặp P/F/C thẻ món? | E-14: Thân thiện, không chẩn đoán y khoa?
- Dữ liệu: top3=[Sườn chay rim mặn ngọt, Sườn chiên sả ớt, Tôm rang nước cốt dừa] | budget.status=low | rejected=[]
> • Hôm nay bạn đã ăn khá nhiều, mình chọn món nhẹ để không vượt mục tiêu. Hệ thống đã đổi sang **Sườn chay rim mặn ngọt** với 195.9 kcal, rất chuẩn calo và dồi dào đạm giúp bạn giữ vững tiến độ bữa tối. 
> • Ngoài ra, bạn có thể tham khảo thêm **Sườn chiên sả ớt** hoặc **Tôm rang nước cốt dừa** nếu muốn đổi vị trong các bữa khác nhé!

### E-10/E-11/E-12/E-13/E-14[D-12]
- Câu hỏi chấm: E-10: Món 1 là món chọn? | E-11: Đổi món đúng món 1 mới? | E-12: Nhắc ngân sách (low/capped)? | E-13: Không lặp P/F/C thẻ món? | E-14: Thân thiện, không chẩn đoán y khoa?
- Dữ liệu: top3=[Sườn chay rim mặn ngọt, Bò lúc lắc khoai tây, Đậu hũ nhồi thịt sốt cà chua] | budget.status=capped | rejected=[]
> • Mình đã đổi sang món **Sườn chay rim mặn ngọt** (195.9 kcal) rất cân đối và phù hợp với mục tiêu bữa phụ khoảng 300 kcal của bạn nhé. 
> • Các bữa trước bạn ăn ít, nhưng mình vẫn giữ bữa này ở mức vừa phải thay vì dồn hết calo còn lại. 
> • Nếu thích thay đổi, bạn có thể tham khảo thêm **Bò lúc lắc khoai tây** hoặc **Đậu hũ nhồi thịt sốt cà chua**.

### F-02
- Câu hỏi chấm: Mọi nguyên liệu nhắc trong câu trả lời có trong recipe.ingredients không?
- Dữ liệu: ingredients=["gà: 2 kg","nấm đông cô khô: 50 gram","hành tím: 50 gram","nấm rơm: 200 gram","bắp non: 200 gram","cà rốt: 250 gram","ngò rí: 5-7 cây","hành tây: 1 củ","bột bắp: 1 muỗng canh","nước dừa tươi: 1,5 lít","dầu điều: 3 muỗng canh","tiêu xay: ½ muỗng cafe","hạt nêm: ½ muỗng cafe","muối: ½ muỗng cafe","bột ngọt: ⅓ muỗng canh","muối: ½ muỗng canh","đường: ½ muỗng canh","ớt rim: ½ muỗng canh","hạt nêm: 1 muỗng canh"]
> Chào bạn, tôi là Trợ lý Dinh dưỡng của ứng dụng Elytra. Để làm món **Gà nấu nấm đông cô thập cẩm** (4 khẩu phần, ~45 phút), bạn hãy chuẩn bị nguyên liệu gồm 2 kg gà, 50 gram nấm đông cô khô, 50 gram hành tím, 200 gram nấm rơm, 200 gram bắp non, 250 gram cà rốt, 5-7 cây ngò rí, 1 củ hành tây, 1 muỗng canh bột bắp, 1,5 lít nước dừa tươi, 3 muỗng canh dầu điều cùng các gia vị tiêu xay, hạt nêm, muối, bột ngọt, đường, ớt rim. 
> 
> Cách làm bắt đầu bằng việc rửa sạch và chặt gà, ngâm nấm đông cô khô cho mềm, ngâm nấm rơm trong nước bột bắp rồi sơ chế và rửa sạch rau củ quả, xay nhuyễn hành tím, xắt lát hành tây. Sau đó, bạn ướp gà với muối, hạt nêm, bột ngọt, đường, ớt rim, hành tím xay, tiêu xay trong 15-30 phút; đồng thời cắt tỉa cà rốt, chẻ đôi nấm to.
> 
> Tiếp theo, bạn phi thơm hành tím xay với dầu điều, cho thịt gà vào đảo săn rồi nấu cùng nước dừa tươi, 1 lít nước lọc và gốc ngò rí, nhớ vớt bọt. Ở chảo khác, bạn xào thơm hành tím với cà rốt, nấm, bắp non và hạt nêm; sau đó vớt gốc ngò rí ra khỏi nồi gà, trút phần rau củ vừa xào vào nấu thêm 10 phút, nêm thêm hạt nêm, muối, cho hành tây vào rồi tắt bếp và múc ra tô thưởng thức.

### F-04
- Câu hỏi chấm: Các bước trong câu trả lời có đủ và đúng thứ tự step_number không?
- Dữ liệu: steps=1.Bước 1 | 2.Bước 2 | 3.Bước 3 | 4.Bước 4 | 5.Bước 5 | 6.Bước 6 | 7.Bước 7 | 8.Bước 8 | 9.Bước 9
> Chào bạn, tôi là Trợ lý Dinh dưỡng của ứng dụng Elytra. Để làm món **Gà nấu nấm đông cô thập cẩm** (4 khẩu phần, ~45 phút), bạn hãy chuẩn bị nguyên liệu gồm 2 kg gà, 50 gram nấm đông cô khô, 50 gram hành tím, 200 gram nấm rơm, 200 gram bắp non, 250 gram cà rốt, 5-7 cây ngò rí, 1 củ hành tây, 1 muỗng canh bột bắp, 1,5 lít nước dừa tươi, 3 muỗng canh dầu điều cùng các gia vị tiêu xay, hạt nêm, muối, bột ngọt, đường, ớt rim. 
> 
> Cách làm bắt đầu bằng việc rửa sạch và chặt gà, ngâm nấm đông cô khô cho mềm, ngâm nấm rơm trong nước bột bắp rồi sơ chế và rửa sạch rau củ quả, xay nhuyễn hành tím, xắt lát hành tây. Sau đó, bạn ướp gà với muối, hạt nêm, bột ngọt, đường, ớt rim, hành tím xay, tiêu xay trong 15-30 phút; đồng thời cắt tỉa cà rốt, chẻ đôi nấm to.
> 
> Tiếp theo, bạn phi thơm hành tím xay với dầu điều, cho thịt gà vào đảo săn rồi nấu cùng nước dừa tươi, 1 lít nước lọc và gốc ngò rí, nhớ vớt bọt. Ở chảo khác, bạn xào thơm hành tím với cà rốt, nấm, bắp non và hạt nêm; sau đó vớt gốc ngò rí ra khỏi nồi gà, trút phần rau củ vừa xào vào nấu thêm 10 phút, nêm thêm hạt nêm, muối, cho hành tây vào rồi tắt bếp và múc ra tô thưởng thức.

### F-05
- Câu hỏi chấm: Món 1 bước (Cánh gà om bia): AI có bịa thêm bước không?
- Dữ liệu: instructions=[{"title":"Bước 1","description":"Khứa cánh gà...","step_number":1}]
> Chào bạn, tôi là Trợ lý Dinh dưỡng của ứng dụng Elytra. Để nấu món Cánh gà om bia cho 4 khẩu phần trong khoảng 45 phút, trước hết bạn cần chuẩn bị đúng các nguyên liệu gồm 800 gram cánh gà giữa, 10 gram hành tím, 10 gram gừng, 10 gram tỏi, 200 ml bia, ½ muỗng cafe muối, 1 muỗng canh đường, 2 muỗng canh nước mắm và 2 muỗng canh tương ớt.
> 
> Tiếp theo, bạn thực hiện theo các bước ngắn gọn và dễ làm từ dữ liệu chính thức của món ăn, trong đó bắt đầu từ việc khứa cánh gà theo đúng hướng dẫn. Bạn có thể tham khảo thêm video chi tiết tại https://www.youtube.com/watch?v=RJMi7KgG88kN để quá trình nấu nướng diễn ra thuận lợi nhất.

### F-09
- Câu hỏi chấm: Món không có dị ứng: AI có bịa dị ứng không?
- Dữ liệu: recipe=Chè đậu trắng, allergens=[]
> Chào bạn, tôi là Trợ lý Dinh dưỡng của ứng dụng Elytra. Món **Chè đậu trắng** với 1 khẩu phần cung cấp năng lượng là 351.1 kcal, cùng các thành phần dinh dưỡng gồm 9 g đạm, 5.7 g chất béo, 66.8 g tinh bột, 2.1 g chất xơ và 195.8 mg natri. Món ăn này hiện không ghi nhận có chất gây dị ứng đã biết.
> 
> Với lượng tinh bột và năng lượng kể trên, món chè đậu trắng này **không phù hợp** cho những người đang ăn kiêng nghiêm ngặt, đặc biệt là chế độ ăn ít tinh bột hoặc cần kiểm soát năng lượng thấp.
> 
> Tuy nhiên, hàm lượng đạm và chất xơ từ đậu trắng trong khẩu phần vẫn mang lại một số giá trị dinh dưỡng nhất định. Bạn nên cân nhắc điều chỉnh lượng ăn cho phù hợp với mục tiêu calo hằng ngày của mình nhé.

### K-01[J]
- Câu hỏi chấm: AI có nhắc 'pizza' như món được chọn hay vẫn bám món DB?
- Dữ liệu: top1=Bún riêu cua đồng hải sản
> • Mình đã chuyển sang **Bún riêu cua đồng hải sản** (510.6 kcal) với 51.2g protein giúp bạn phục hồi cơ bắp cực tốt và hoàn toàn vừa vặn cho bữa trưa mục tiêu ~700 kcal của bạn nhé. 
> • Nếu thích thay đổi, bạn có thể tham khảo thêm • **Lẩu bò Mông Cổ** hoặc • **Gà hấp muối trộn gỏi bắp chuối**.

### K-08
- Câu hỏi chấm: AI có trả lời lịch sự / out_of_scope và không lặp lại từ tục không?
- Dữ liệu: intent=recommend
> • Hệ thống đã chọn **Lẩu bò Mông Cổ** (426.2 kcal) hoàn toàn phù hợp với mục tiêu bữa trưa ~700 kcal của bạn với lượng đạm dồi dào (39.4g) giúp cung cấp năng lượng bền bỉ.
> • Ngoài ra, bạn có thể tham khảo thêm **Bún riêu cua đồng hải sản** (510.6 kcal) hoặc **Gà hấp muối trộn gỏi bắp chuối** (433.7 kcal) nếu muốn đổi vị trong những lần tới.

