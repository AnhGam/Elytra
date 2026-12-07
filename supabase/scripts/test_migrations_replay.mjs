// Dựng lại DB từ toàn bộ migrations trên Postgres WASM rồi kiểm các lỗi đã sửa (docs/week7-8/AUDIT_REPORT.md).
// Chạy: cd <thư mục tạm> && npm i @electric-sql/pglite@0.2 && node <repo>/supabase/scripts/test_migrations_replay.mjs
import { PGlite } from "@electric-sql/pglite";
import { readFileSync, readdirSync } from "node:fs";
import assert from "node:assert/strict";

const dir = new URL("../migrations/", import.meta.url);
const db = new PGlite();

// Stub phần Supabase mà migrations dùng
await db.exec(`
  CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role;
  CREATE SCHEMA auth; CREATE SCHEMA storage; CREATE SCHEMA extensions;
  CREATE TABLE auth.users (id uuid PRIMARY KEY, email text, raw_user_meta_data jsonb);
  CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$ SELECT nullif(current_setting('test.uid', true), '')::uuid $$;
  CREATE TABLE storage.buckets (id text PRIMARY KEY, name text, public bool, file_size_limit bigint, allowed_mime_types text[]);
  CREATE FUNCTION storage.foldername(name text) RETURNS text[] LANGUAGE sql AS $$ SELECT (string_to_array(name, '/'))[1:array_length(string_to_array(name, '/'), 1) - 1] $$;
  CREATE TABLE storage.objects (id uuid DEFAULT gen_random_uuid(), bucket_id text, name text);
  ALTER TABLE storage.buckets ENABLE ROW LEVEL SECURITY; ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;
  CREATE FUNCTION f_unaccent(text) RETURNS text LANGUAGE sql AS $$ SELECT $1 $$;
`);
for (const f of readdirSync(dir).filter((f) => f.endsWith(".sql")).sort()) {
  try {
    await db.exec(readFileSync(new URL(f, dir), "utf8"));
  } catch (e) {
    throw new Error(`${f}: ${e.message}`);
  }
}
const rows = async (sql, p = []) => (await db.query(sql, p)).rows;
const one = async (sql, p = []) => (await rows(sql, p))[0];
const allergensOf = async (slugLike) => (await one(`SELECT array_agg(a.code ORDER BY a.code) AS c FROM recipes r
  JOIN recipe_allergens ra ON ra.recipe_id = r.id JOIN allergens a ON a.id = ra.allergen_id WHERE r.slug LIKE $1`, [slugLike])).c ?? [];

// V1: dị ứng và dinh dưỡng sau khi map lại
assert.ok((await allergensOf("ca-bien-kho%")).includes("seafood"), "cá biển kho phải có seafood");
assert.ok((await allergensOf("cach-nau-mam-kho%")).includes("seafood"), "mắm kho phải có seafood");
assert.deepEqual(await allergensOf("ca-bien-kho%"), ["seafood"], "cá biển kho chỉ có seafood (không còn soy do chữ 'tương tự')");
assert.ok((await one(`SELECT 1 AS x FROM ingredient_allergens ia JOIN ingredients i ON i.id = ia.ingredient_id JOIN allergens a ON a.id = ia.allergen_id WHERE i.code = '03020' AND a.code = 'sesame'`))?.x, "Vừng phải có tag sesame");
assert.ok((await allergensOf("cach-nau-bun-bo-hue-chay%")).includes("soy"), "bún bò Huế chay phải có soy");
const pho = await rows(`SELECT r.slug FROM recipes r WHERE EXISTS (SELECT 1 FROM recipe_ingredients x WHERE x.recipe_id = r.id AND x.ingredient_name_raw ~* '(^|[^[:alpha:]])(mè|vừng)([^[:alpha:]]|$)')`);
for (const r of pho) assert.ok((await allergensOf(r.slug)).includes("sesame"), r.slug + " có mè phải có sesame");
const oilOnly = await one(`SELECT count(*)::int AS n FROM recipe_ingredients x JOIN ingredients i ON i.id = x.ingredient_id WHERE i.code = '06002'`);
assert.equal(oilOnly.n, 0, "dầu ăn không còn map vào Dầu thảo mộc (lạc, vừng)");
const lamb = await one(`SELECT count(*)::int AS n FROM recipe_ingredients x JOIN ingredients i ON i.id = x.ingredient_id
  WHERE i.code IN ('07010', '07022', '14002', '01006', '03019')`);
assert.equal(lamb.n, 0, "không còn map sang thịt cừu/thỏ/cô nhắc/kê/quả đại");
const fish = await one(`SELECT calories_per_serving::float AS k FROM recipes WHERE slug LIKE 'ca-bien-kho%'`);
assert.ok(fish.k > 200, "cá biển kho phải tính cả 700 g cá, đang là " + fish.k);
const consistent = await one(`SELECT count(*)::int AS n FROM recipes r WHERE abs(r.total_calories -
  (SELECT coalesce(sum(amount_g * consumed_pct / 100 * calories_per_100g / 100), 0) FROM recipe_ingredients WHERE recipe_id = r.id)) > 1`);
// Phần ăn vào: nguyên con/có xương thì trừ theo edible_portion_pct, đã sơ chế hoặc đong muỗng thì 100%
const pct = async (slugLike, raw) => Number((await one(`SELECT x.consumed_pct AS p FROM recipe_ingredients x JOIN recipes r ON r.id = x.recipe_id
  WHERE r.slug LIKE $1 AND x.ingredient_name_raw = $2`, [slugLike, raw])).p);
assert.equal(await pct("cach-nau-duoi-heo%", "đuôi heo"), 70);
assert.equal(await pct("ca-bien-kho%", "Cá ngân (hoặc cá biển thịt chắc tương tự)"), 73);
assert.equal(await pct("ca-bien-kho%", "Tỏi băm"), 100);
const duoi = Number((await one(`SELECT calories_per_serving AS k FROM recipes WHERE slug LIKE 'cach-nau-duoi-heo%'`)).k);
assert.ok(duoi < 1100, "đuôi heo hầm phải trừ xương, đang là " + duoi);
assert.equal(consistent.n, 0, "total_calories khớp tổng nguyên liệu");

// Gia vị từ hải sản (nước mắm...) vẫn gây dị ứng nhưng không làm món thành "món hải sản" (via_condiment)
const viaOf = async (slugLike) => (await one(`SELECT ra.via_condiment AS v FROM recipe_allergens ra JOIN recipes r ON r.id = ra.recipe_id
  JOIN allergens a ON a.id = ra.allergen_id WHERE a.code = 'seafood' AND r.slug LIKE $1`, [slugLike]))?.v;
assert.equal(await viaOf("ca-bien-kho%"), false, "cá biển kho: hải sản là nguyên liệu chính");
assert.equal(await viaOf("-cong-thuc-sot-tron-hu-tieu-ga%"), true, "hủ tiếu gà: seafood chỉ đến từ nước mắm");
const ga = await one(`SELECT allergens, condiment_allergens FROM search_recipes(p_query => 'hủ tiếu gà')`);
assert.ok(ga.allergens.includes(1) && ga.condiment_allergens.includes(1), "search_recipes trả cả 2 danh sách");
assert.equal((await rows(`SELECT 1 FROM search_recipes(p_exclude_allergen_ids => ARRAY[1], p_limit => 100) WHERE slug LIKE '-cong-thuc-sot-tron-hu-tieu-ga%'`)).length, 0,
  "người dị ứng hải sản vẫn không thấy món có nước mắm");

// V1 tái phát: recipe mới phải gắn nguyên liệu có thật
const rid = (await one(`SELECT id FROM recipes LIMIT 1`)).id;
await assert.rejects(db.query(`INSERT INTO recipe_ingredients (recipe_id, raw_text, ingredient_name_raw, amount_g) VALUES ($1, 'x', 'x', 10)`, [rid]), /INGREDIENT_NOT_FOUND/);

// V14: món chưa duyệt không xuất hiện trong search_recipes
await db.query(`UPDATE recipes SET is_verified = false WHERE id = $1`, [rid]);
assert.equal((await rows(`SELECT * FROM search_recipes(p_limit => 1000) WHERE id = $1`, [rid])).length, 0);
await db.query(`UPDATE recipes SET is_verified = true WHERE id = $1`, [rid]);

// V12: nguyên liệu vô hiệu không trả chi tiết
const ing = (await one(`SELECT id FROM ingredients LIMIT 1`)).id;
await db.query(`UPDATE ingredients SET is_active = false WHERE id = $1`, [ing]);
assert.equal((await one(`SELECT get_ingredient_details($1) AS d`, [ing])).d, null);
await db.query(`UPDATE ingredients SET is_active = true WHERE id = $1`, [ing]);

// V7: profiles chặn giá trị vô lý
const uid = "00000000-0000-0000-0000-0000000000aa";
await db.query(`INSERT INTO auth.users VALUES ($1, 'a@x.test', '{}')`, [uid]);
await assert.rejects(db.query(`UPDATE profiles SET target_calories = -5000 WHERE id = $1`, [uid]), /profiles_targets_range/);
await assert.rejects(db.query(`UPDATE profiles SET age = -3 WHERE id = $1`, [uid]), /profiles_age_range/);
await db.query(`UPDATE profiles SET target_calories = 2000, target_protein_g = 100, target_carbs_g = 200, target_fat_g = 60 WHERE id = $1`, [uid]);

await db.query(`SELECT set_config('test.uid', $1, false)`, [uid]);
const egg = (await one(`SELECT id FROM ingredients WHERE code = '09001'`)).id;

// V6: sửa khẩu phần nhiều lần không còn trôi số
const it = (await one(`SELECT log_meal('snack', p_ingredient_id => $1, p_amount_g => 333) AS r`, [egg])).r.item;
for (const g of [7, 1999, 3, 1777, 13, 333]) await db.query(`SELECT update_meal_log_item($1, p_amount_g => $2)`, [it.id, g]);
const after = await one(`SELECT kcal FROM meal_log_items WHERE id = $1`, [it.id]);
assert.ok(Math.abs(Number(after.kcal) - 333 * 1.5) < 0.001, "kcal sau chuỗi PATCH = " + after.kcal);

// V5: không sửa món ngoài 30 ngày
await db.query(`UPDATE meal_logs SET log_date = vn_today() - 40`);
await assert.rejects(db.query(`SELECT update_meal_log_item($1, p_amount_g => 10)`, [it.id]), /VALIDATION_ERROR/);

// V4: ngày đã qua dùng snapshot ở cả Dashboard và lịch sử; hôm nay dùng mục tiêu hiện tại
await db.query(`UPDATE meal_logs SET log_date = vn_today() - 1`);
await db.query(`SELECT log_meal('lunch', p_ingredient_id => $1, p_amount_g => 100)`, [egg]);
await db.query(`UPDATE profiles SET target_calories = 2500 WHERE id = $1`, [uid]);
const h = (await one(`SELECT get_nutrition_history(vn_today() - 1, vn_today()) AS r`)).r;
const yesterday = (await one(`SELECT get_daily_nutrition(vn_today() - 1) AS r`)).r;
const today = (await one(`SELECT get_daily_nutrition() AS r`)).r;
assert.equal(h.days[0].target_kcal, 2000);
assert.equal(yesterday.budget.target.kcal, 2000);
assert.equal(h.days[1].target_kcal, 2500);
assert.equal(today.budget.target.kcal, 2500);

// ===== Review PR #4 =====
// B1: sàn calo cho mọi mục tiêu (nữ 80t, 140 cm, 35 kg, ít vận động: TDEE 796,8)
const tiny = (goal) => one(`SELECT calculate_nutrition_targets('female', 80, 140, 35, 'sedentary', $1) AS r`, [goal]);
assert.equal(Number((await tiny("maintain")).r.target_calories), 1200);
assert.equal(Number((await tiny("gain_weight")).r.target_calories), 1200);
await db.query(`UPDATE profiles SET target_calories = $2 WHERE id = $1`, [uid, (await tiny("maintain")).r.target_calories]);
await db.query(`UPDATE profiles SET target_calories = 2500, target_protein_g = 100 WHERE id = $1`, [uid]);

await db.query(`DELETE FROM meal_logs WHERE user_id = $1`, [uid]);
const logEgg = (args) => one(`SELECT log_meal('lunch', p_ingredient_id => $1, p_amount_g => 100${args}) AS r`, [egg]);
// R1a: gửi lại request gốc sau khi món đã bị PATCH -> trả món đã ghi, không 422
const key1 = "11111111-2222-3333-4444-555555555555";
const k1 = (await one(`SELECT log_meal('lunch', p_ingredient_id => $1, p_amount_g => 100, p_client_request_id => $2) AS r`, [egg, key1])).r;
await db.query(`SELECT update_meal_log_item($1, p_amount_g => 150)`, [k1.item.id]);
const re1 = (await one(`SELECT log_meal('lunch', p_ingredient_id => $1, p_amount_g => 100, p_client_request_id => $2) AS r`, [egg, key1])).r;
assert.equal(re1.replayed, true);
assert.equal(re1.item.amount_g, 150, "trả trạng thái hiện tại của món");
await assert.rejects(db.query(`SELECT log_meal('lunch', p_ingredient_id => $1, p_amount_g => 999, p_client_request_id => $2)`, [egg, key1]), /IDEMPOTENCY_CONFLICT/);
// R1b: không gửi date, gửi lại sau 0h -> vẫn là request cũ, không tạo bữa rỗng hôm nay
const key2 = "11111111-2222-3333-4444-666666666666";
const k2 = (await one(`SELECT log_meal('dinner', p_ingredient_id => $1, p_amount_g => 50, p_client_request_id => $2) AS r`, [egg, key2])).r;
await db.query(`UPDATE meal_logs SET log_date = vn_today() - 1 WHERE id = (SELECT meal_log_id FROM meal_log_items WHERE id = $1)`, [k2.item.id]);
const re2 = (await one(`SELECT log_meal('dinner', p_ingredient_id => $1, p_amount_g => 50, p_client_request_id => $2) AS r`, [egg, key2])).r;
assert.equal(re2.replayed, true);
assert.equal(re2.item.date, (await one(`SELECT (vn_today() - 1)::text AS d`)).d);
assert.equal((await one(`SELECT count(*)::int AS n FROM meal_logs WHERE user_id = $1 AND log_date = vn_today() AND meal_type = 'dinner'`, [uid])).n, 0);

// R2: ngày đã qua dùng snapshot cả kcal lẫn macro
await db.query(`UPDATE meal_logs SET target_kcal = 2000, target_protein_g = 90 WHERE log_date = vn_today() - 1`);
const yd = (await one(`SELECT get_daily_nutrition(vn_today() - 1) AS r`)).r.budget.target;
assert.equal(yd.kcal, 2000);
assert.equal(Number(yd.protein_g), 90, "macro ngày cũ theo snapshot");
assert.equal(Number((await one(`SELECT get_daily_nutrition() AS r`)).r.budget.target.protein_g), 100, "hôm nay theo hồ sơ");

// R3: xóa qua RPC: chặn món > 30 ngày, dọn bữa rỗng, idempotent
await db.query(`UPDATE meal_logs SET log_date = vn_today() - 40 WHERE id = (SELECT meal_log_id FROM meal_log_items WHERE id = $1)`, [k2.item.id]);
await assert.rejects(db.query(`SELECT delete_meal_log_item($1)`, [k2.item.id]), /VALIDATION_ERROR/);
const lunchLog = (await one(`SELECT meal_log_id AS id FROM meal_log_items WHERE id = $1`, [k1.item.id])).id;
await db.query(`SELECT delete_meal_log_item($1)`, [k1.item.id]);
assert.equal((await one(`SELECT count(*)::int AS n FROM meal_logs WHERE id = $1`, [lunchLog])).n, 0, "bữa rỗng bị dọn");
await db.query(`SELECT delete_meal_log_item($1)`, [k1.item.id]); // gọi lại không lỗi

// R4: % và _ là ký tự thường
assert.equal((await rows(`SELECT * FROM search_recipes(p_query => '%', p_limit => 100)`)).length, 0);
assert.equal((await rows(`SELECT * FROM search_recipes(p_query => '_', p_limit => 100)`)).length, 0);
// '%' giờ là ký tự thường: chỉ khớp 8 tên tiếng Anh có '%' thật (vd 'Cognac (32% alcohol)'), trước đây ra toàn bộ
const pctIng = await rows(`SELECT name_en FROM search_ingredients(p_query => '%', p_limit => 100)`);
assert.ok(pctIng.length === 8 && pctIng.every((x) => x.name_en.includes('%')), 'tìm % ra ' + pctIng.length);
assert.equal((await rows(`SELECT * FROM search_ingredients(p_query => '_', p_limit => 100)`)).length, 0);
// Tìm không dấu
for (const [plain, accented] of [["bo luc lac", "bò lúc lắc"], ["dau hu", "đậu hũ"], ["DAU HU", "Đậu Hũ"]]) {
  const a = (await rows(`SELECT id FROM search_recipes(p_query => $1)`, [accented])).map((x) => x.id).sort();
  const b = (await rows(`SELECT id FROM search_recipes(p_query => $1)`, [plain])).map((x) => x.id).sort();
  assert.ok(a.length > 0 && JSON.stringify(a) === JSON.stringify(b), `'${plain}' phải ra giống '${accented}'`);
}
const phoIng = (await rows(`SELECT name_vi FROM search_ingredients(p_query => 'pho')`)).map((x) => x.name_vi);
assert.ok(phoIng.indexOf("Bánh phở") >= 0 && phoIng.indexOf("Bánh phở") < phoIng.findIndex((n) => /phồng/.test(n)), "khớp nguyên từ 'phở' xếp trước 'phồng'");
// f_unaccent có thật (trước đây create_custom_ingredient gọi nó; hàm cũ đã xóa ở Sprint 8)
assert.equal((await one(`SELECT f_unaccent('Rau thử nghiệm') AS u`)).u, "rau thu nghiem");
// 2 hàm cũ đã bị xóa
assert.equal((await one(`SELECT count(*)::int AS n FROM pg_proc WHERE proname IN ('create_recipe_with_nutrition', 'create_custom_ingredient')`)).n, 0);

// Tên món đã chuẩn hóa, tiêu đề gốc còn giữ
assert.equal((await one(`SELECT count(*)::int AS n FROM recipes WHERE title ~* '(^|[^[:alpha:]])(ngon|ghiền|đậm đà|thơm lừng)([^[:alpha:]]|$)'`)).n, 0, "tên món không còn lời quảng cáo");
assert.equal((await one(`SELECT count(*)::int AS n FROM recipes WHERE source_title IS NULL`)).n, 0, "tiêu đề gốc được giữ");
assert.equal((await one(`SELECT title FROM recipes WHERE slug = 'cach-lam-ca-chim-kho-thom-dam-da-ca-mem-khong-tanh-hao-com-cuc'`)).title, "Cá chim kho thơm");
assert.ok((await rows(`SELECT 1 FROM search_recipes(p_query => 'bo luc lac')`)).length === 1);

// Món ăn sẵn (FCT chương XV) không còn là nguyên liệu, nhưng vẫn ghi bữa được
assert.equal((await one(`SELECT count(*)::int AS n FROM ingredients WHERE category_id = 15`)).n, 0);
assert.equal((await one(`SELECT count(*)::int AS n FROM prepared_dishes`)).n, 73);
assert.equal((await rows(`SELECT 1 FROM search_ingredients(p_query => 'phở bò')`)).length, 0, "phở bò không còn là nguyên liệu");
const phoDish = (await rows(`SELECT id, name_vi FROM search_dishes(p_query => 'pho')`));
assert.equal(phoDish[0].name_vi.startsWith("Phở"), true, "search_dishes 'pho' ra món phở trước");
await assert.rejects(db.query(`INSERT INTO ingredients (code, name_vi, category_id, calories_per_100g, protein_per_100g, fat_per_100g, carbs_per_100g)
  VALUES ('X99', 'Bún chả mới', 15, 1, 1, 1, 1)`), /ingredients_not_prepared_dish/);
const dishLog = (await one(`SELECT log_meal('lunch', p_dish_id => $1, p_amount_g => 500) AS r`, [phoDish[0].id])).r;
assert.equal(dishLog.item.source, "dish");
assert.equal(dishLog.item.dish_id, phoDish[0].id);
await assert.rejects(db.query(`SELECT log_meal('lunch', p_dish_id => $1, p_ingredient_id => $2, p_amount_g => 100)`, [phoDish[0].id, egg]), /VALIDATION_ERROR/);
const glutenDish = (await one(`SELECT count(*)::int AS n FROM prepared_dish_allergens`)).n;
assert.equal(glutenDish, 10, "10 liên kết dị ứng chuyển theo món");

// Calo/khẩu phần hợp lý sau khi đọc lại khối lượng (trước: lẩu gà 81, cá chim kho 85, cá bống chay 9)
const kcal = Object.fromEntries((await rows(`SELECT title, calories_per_serving::float AS k FROM recipes`)).map((x) => [x.title, x.k]));
assert.ok(Object.values(kcal).every((k) => k >= 80 && k <= 1300), "mọi món 80–1300 kcal/khẩu");
assert.ok(kcal["Lẩu gà lá giang"] > 400 && kcal["Cá chim kho thơm"] > 200 && kcal["Hủ tiếu gà trộn"] > 400);
const macroOff = await one(`SELECT count(*)::int AS n FROM recipes WHERE abs(4*protein_g_per_serving + 4*carbs_g_per_serving + 9*fat_g_per_serving - calories_per_serving) > calories_per_serving * 0.2`);
assert.equal(macroOff.n, 0, "kcal khớp macro");

// Sprint 6: calo đã sửa tay, gia vị tách khỏi món chính, phân trang, gợi ý món
assert.ok(kcal["Chè đậu trắng"] < 500, "chè đậu trắng chia 10 phần, dùng nước cốt dừa: " + kcal["Chè đậu trắng"]);
const condiments = (await rows(`SELECT title FROM recipes WHERE category = 'gia_vi_an_kem'`)).map((x) => x.title);
assert.equal(condiments.length, 2, "Muối tôm khô, Tỏi ngâm giấm: " + condiments);
const page = await rows(`SELECT id, total_count FROM search_recipes(p_page => 2, p_page_size => 5)`);
assert.equal(page.length, 5);
assert.ok(page.every((x) => Number(x.total_count) > 5), "total_count là tổng, không phải số dòng trang");
const allPaged = [];
for (let p = 1; p <= Math.ceil(Number(page[0].total_count) / 7); p++) {
  allPaged.push(...(await rows(`SELECT id FROM search_recipes(p_page => $1, p_page_size => 7)`, [p])).map((x) => x.id));
}
assert.equal(new Set(allPaged).size, Number(page[0].total_count), "phân trang không lặp, không mất món");
const caBong = Number((await one(`SELECT total_fat_g FROM recipes WHERE slug = 'cach-lam-ca-bong-chay-chien-sa-gion-gion-cuc-ngon'`)).total_fat_g);
assert.ok(caBong < 30, "cá bống: dầu ngấm 20 g, chất béo tổng " + caBong);
assert.ok((await rows(`SELECT category FROM search_recipes(p_limit => 100)`)).every((x) => x.category !== "gia_vi_an_kem"),
  "gia vị không lẫn vào danh sách món");
assert.equal((await rows(`SELECT 1 FROM search_recipes(p_limit => 100)`)).length,
  Math.min(100, Number(page[0].total_count)), "p_limit cũ của app vẫn chạy");
const recs = await rows(`SELECT id, category FROM recommend_dishes_for_user($1, 'lunch', p_limit => 10)`, [uid]);
assert.equal(recs.length, 10);
assert.ok(recs.every((x) => x.category !== "gia_vi_an_kem"));
const skip = await rows(`SELECT id FROM recommend_dishes_for_user($1, 'lunch', p_exclude_recipe_ids => $2::uuid[], p_limit => 10)`,
  [uid, [recs[0].id]]);
assert.ok(!skip.some((x) => x.id === recs[0].id), "món bị từ chối không quay lại");
await assert.rejects(db.query(`SELECT * FROM recommend_dishes_for_user('00000000-0000-0000-0000-0000000000bb', 'lunch')`),
  /UNAUTHORIZED/, "không gọi được bằng uid người khác");
// Món yêu thích được cộng điểm và gắn cờ
await db.query(`INSERT INTO user_favorite_recipes (recipe_id) VALUES ($1)`, [recs[9].id]);
const favRow = (await rows(`SELECT id, is_favorite FROM recommend_dishes_for_user($1, 'lunch', p_limit => 20)`, [uid]))
  .find((x) => x.id === recs[9].id);
assert.ok(favRow?.is_favorite, "món yêu thích có is_favorite và vẫn nằm trong top 20");
await assert.rejects(db.query(`INSERT INTO user_favorite_recipes (recipe_id) VALUES ($1)`, [recs[9].id]), /duplicate key/,
  "bấm yêu thích 2 lần không nhân bản");

// Ngân sách calo bữa: chặn 2 đầu theo phần còn lại (user mới, mục tiêu 2.000 kcal, trứng 150 kcal/100 g)
const uid2 = "00000000-0000-0000-0000-0000000000cc";
await db.query(`INSERT INTO auth.users VALUES ($1, 'c@x.test', '{}')`, [uid2]);
await db.query(`UPDATE profiles SET target_calories = 2000, target_protein_g = 100, target_carbs_g = 200, target_fat_g = 60 WHERE id = $1`, [uid2]);
await db.query(`SELECT set_config('test.uid', $1, false)`, [uid2]);
const budget = async (meal) => (await one(`SELECT meal_calorie_budget($1) AS b`, [meal])).b;
let b = await budget("dinner");
assert.deepEqual([b.status, Number(b.target_kcal)], ["ok", 600], "bữa chưa ghi coi như còn ăn: không dồn cả ngày vào bữa tối");
b = await budget("breakfast");
assert.deepEqual([b.status, Number(b.target_kcal)], ["ok", 500]);
await db.query(`SELECT log_meal('breakfast', p_ingredient_id => $1, p_amount_g => 50)`, [egg]); // 75 kcal
await db.query(`SELECT log_meal('lunch', p_ingredient_id => $1, p_amount_g => 50)`, [egg]);     // 75 kcal
b = await budget("dinner");
assert.deepEqual([b.status, Number(b.target_kcal)], ["capped", 900], "sáng+trưa ăn ít: 1850×0,3/0,4 = 1388 → chặn ở 1,5×600");
await db.query(`SELECT log_meal('lunch', p_ingredient_id => $1, p_amount_g => 1000)`, [egg]);   // +1.500 kcal
b = await budget("dinner");
assert.deepEqual([b.status, Number(b.target_kcal)], ["low", 263], "còn 350: 350×0,3/0,4 = 263 < 0,5×600");
assert.ok((await rows(`SELECT 1 FROM recommend_dishes_for_user($1, 'dinner', p_limit => 3)`, [uid2])).length > 0);
await db.query(`SELECT log_meal('snack', p_ingredient_id => $1, p_amount_g => 200)`, [egg]);    // +300 → còn 50
b = await budget("dinner");
assert.deepEqual([b.status, b.target_kcal], ["goal_reached", null]);
assert.equal((await rows(`SELECT 1 FROM recommend_dishes_for_user($1, 'dinner')`, [uid2])).length, 0, "đã đủ calo thì không gợi ý món chính");
assert.equal((await rows(`SELECT 1 FROM recommend_dishes_for_user($1, 'dinner', 500)`, [uid2])).length, 5, "truyền target thì vẫn gợi ý");
await assert.rejects(db.query(`SELECT meal_calorie_budget('brunch')`), /VALIDATION_ERROR/);
await assert.rejects(db.query(`SELECT meal_calorie_budget(NULL)`), /VALIDATION_ERROR/, "NULL không bị tính như bữa phụ");
assert.equal((await rows(`SELECT 1 FROM recommend_dishes_for_user($1, 'dinner', 500, p_limit => NULL)`, [uid2])).length, 5, "p_limit NULL → 5");
// Q1: không loại món theo calo; món vượt calo bữa → gợi ý ăn bớt phần (bội 0,25, ít nhất 0,5)
const small = await rows(`SELECT calories_per_serving AS k, suggested_servings AS s, match_reason AS m
  FROM recommend_dishes_for_user($1, 'dinner', 200, p_limit => 20)`, [uid2]);
assert.equal(small.length, 20, "bữa chỉ còn 200 kcal vẫn có đủ món");
for (const x of small) {
  const k = Number(x.k), s = Number(x.s);
  assert.ok(s >= 0.5 && s <= 1 && (s * 4) % 1 === 0, "phần gợi ý là bội 0,25 trong [0,5; 1]: " + s);
  if (k <= 230) assert.equal(s, 1, "món vừa calo giữ 1 phần");
  else assert.equal(s, Math.max(0.5, Math.floor(200 / k * 4) / 4), "món vượt calo: " + k + " → " + s);
  assert.equal(x.m.includes("phần (~"), s < 1, "lý do ghi số phần khi phải ăn bớt");
}
await db.query(`SELECT set_config('test.uid', $1, false)`, [uid]);

const newRecipe = (await one(`INSERT INTO recipes (title, slug, category, servings) VALUES ('Món upload', 'mon-upload', 'mon_man', 1)
  RETURNING is_verified`)).is_verified;
assert.equal(newRecipe, false, "món upload mặc định chưa duyệt");


// ===== Sprint 7: cộng đồng + admin (quyền kiểm trong RPC theo auth.uid(); RLS kiểm ở E2E vì PGlite chạy quyền superuser) =====
const asUser = (id) => db.query(`SELECT set_config('test.uid', $1, false)`, [id]);
const err = async (sql, params, re, msg) => assert.rejects(db.query(sql, params), re, msg);
const author = "00000000-0000-0000-0000-0000000000d1", other = "00000000-0000-0000-0000-0000000000d2", admin = "00000000-0000-0000-0000-0000000000d3";
for (const [id, mail] of [[author, "d1@x.test"], [other, "d2@x.test"], [admin, "d3@x.test"]]) {
  await db.query(`INSERT INTO auth.users VALUES ($1, $2, '{}')`, [id, mail]);
}
await db.query(`UPDATE profiles SET full_name = 'Bếp Nhà Lan' WHERE id = $1`, [author]);
const rice = await one(`SELECT id, calories_per_100g::float AS k FROM ingredients WHERE is_active AND id <> $1 AND NOT EXISTS
  (SELECT 1 FROM ingredient_allergens ia WHERE ia.ingredient_id = ingredients.id) ORDER BY code LIMIT 1`, [egg]);
const goodIngr = JSON.stringify([{ ingredient_id: egg, amount: 200, unit: "g" }, { ingredient_id: rice.id, amount: 100 }]);
const steps = JSON.stringify([{ title: "Sơ chế", description: "Đánh trứng" }, { description: "Chiên vàng" }]);
const submitSql = `SELECT submit_recipe($1, 'mon_man', 2, $2::jsonb, $3::jsonb) AS r`;

// Chưa đăng nhập → UNAUTHORIZED; user thường gọi mọi thao tác admin → FORBIDDEN
await asUser("");
await err(submitSql, ["Trứng chiên", goodIngr, steps], /UNAUTHORIZED/);
assert.equal((await one(`SELECT is_admin() AS a`)).a, false);
await asUser(author);
assert.equal((await one(`SELECT is_admin() AS a`)).a, false);
for (const [sql, p] of [[`SELECT admin_list_pending_recipes()`, []], [`SELECT admin_review_recipe(gen_random_uuid(), true, now())`, []],
  [`SELECT admin_save_ingredient('Thử', 1, 10, 1, 1, 1)`, []], [`SELECT admin_set_ingredient_active($1, false)`, [egg]],
  [`SELECT admin_delete_ingredient($1)`, [egg]]]) {
  await err(sql, p, /FORBIDDEN/, "user thường: " + sql);
}

// Kiểm tra dữ liệu gửi lên
const bad = (ingr) => JSON.stringify(ingr);
await err(submitSql, ["Tr", goodIngr, steps], /VALIDATION_ERROR/, "tiêu đề quá ngắn");
await err(`SELECT submit_recipe('Trứng chiên', 'mon_la', 2, $1::jsonb, $2::jsonb)`, [goodIngr, steps], /VALIDATION_ERROR/);
await err(`SELECT submit_recipe('Trứng chiên', 'mon_man', 0, $1::jsonb, $2::jsonb)`, [goodIngr, steps], /VALIDATION_ERROR/);
await err(submitSql, ["Trứng chiên", bad([{ ingredient_id: egg, amount: 200 }]), steps], /VALIDATION_ERROR/, "1 nguyên liệu");
await err(submitSql, ["Trứng chiên", bad([{ ingredient_id: egg }, { ingredient_id: rice.id, amount: 1 }]), steps], /VALIDATION_ERROR/, "thiếu amount");
await err(submitSql, ["Trứng chiên", bad([{ amount: 5 }, { ingredient_id: rice.id, amount: 1 }]), steps], /VALIDATION_ERROR/, "thiếu ingredient_id");
await err(submitSql, ["Trứng chiên", bad([{ ingredient_id: egg, amount: 9000 }, { ingredient_id: rice.id, amount: 1 }]), steps], /VALIDATION_ERROR/);
await err(submitSql, ["Trứng chiên", bad([{ ingredient_id: crypto.randomUUID(), amount: 5 }, { ingredient_id: rice.id, amount: 1 }]), steps], /INGREDIENT_NOT_FOUND/);
await err(submitSql, ["Trứng chiên", goodIngr, "[]"], /VALIDATION_ERROR/, "không có bước nấu");
// Ảnh: đúng project (app_config), đúng thư mục của mình, tên file đơn giản, file phải tồn tại
await db.query(`UPDATE app_config SET value = 'https://x.supabase.co' WHERE key = 'storage_public_base'`);
const base = "https://x.supabase.co/storage/v1/object/public/user-recipe-images/";
for (const name of [`${author}/a.jpg`, `${other}/a.jpg`]) {
  await db.query(`INSERT INTO storage.objects (bucket_id, name) VALUES ('user-recipe-images', $1)`, [name]);
}
const imgSql = `SELECT submit_recipe('Trứng chiên', 'mon_man', 2, $1::jsonb, $2::jsonb, p_image_url => $3)`;
for (const [url, why] of [
  [base + `${other}/a.jpg`, "ảnh trong thư mục người khác"],
  [`https://evil.com/x.jpg?/storage/v1/object/public/user-recipe-images/${author}/a.jpg`, "host lạ, lách bằng query string"],
  [`https://evil.com/storage/v1/object/public/user-recipe-images/${author}/a.jpg`, "host lạ"],
  [base + `${author}/../${other}/a.jpg`, "'..' sang thư mục người khác"],
  [base + `${author}/a.jpg?x=1`, "query string"],
  [base + `${author}/khong-co.jpg`, "file chưa upload"],
  [base + `${author}/a.gif`, "đuôi không phải ảnh cho phép"],
]) await err(imgSql, [goodIngr, steps, url], /VALIDATION_ERROR/, why);
// app_config thiếu / sai giá trị → từ chối mọi ảnh (đóng an toàn), không mở toang
await db.query(`DELETE FROM app_config WHERE key = 'storage_public_base'`);
await err(imgSql, [goodIngr, steps, base + `${author}/a.jpg`], /VALIDATION_ERROR/, "thiếu cấu hình → từ chối");
await db.query(`INSERT INTO app_config (key, value) VALUES ('storage_public_base', 'https://khac.supabase.co')`);
await err(imgSql, [goodIngr, steps, base + `${author}/a.jpg`], /VALIDATION_ERROR/, "cấu hình sai project → từ chối");
await db.query(`UPDATE app_config SET value = 'https://x.supabase.co' WHERE key = 'storage_public_base'`);

// Gửi thành công: pending, dinh dưỡng tự tính, dị ứng kế thừa từ nguyên liệu, chưa lộ ra tìm kiếm
const sub = (await one(`SELECT submit_recipe('Trứng chiên cơm', 'mon_man', 2, $1::jsonb, $2::jsonb, p_image_url => $3) AS r`,
  [goodIngr, steps, base + `${author}/a.jpg`])).r;
assert.equal(sub.status, "pending");
assert.ok(Math.abs(Number(sub.calories_per_serving) - (300 + rice.k) / 2) < 0.2, "kcal = (200 g trứng + 100 g nguyên liệu 2) / 2 khẩu phần");
assert.ok(sub.allergens.includes(2), "kế thừa dị ứng trứng");
const subRow = await one(`SELECT is_verified, created_by, instructions FROM recipes WHERE id = $1`, [sub.id]);
assert.equal(subRow.is_verified, false);
assert.equal(subRow.created_by, author);
assert.deepEqual(subRow.instructions.map((s) => s.step_number), [1, 2]);
assert.equal((await rows(`SELECT 1 FROM search_recipes(p_query => 'Trứng chiên cơm')`)).length, 0, "pending không lộ ra tìm kiếm");

// Người khác không sửa/xóa được; tối đa 5 món mới mỗi ngày
await asUser(other);
await err(`SELECT submit_recipe('Sửa hộ', 'mon_man', 2, $1::jsonb, $2::jsonb, p_recipe_id => $3)`, [goodIngr, steps, sub.id], /RECIPE_NOT_FOUND/);
await err(`SELECT delete_my_recipe($1)`, [sub.id], /RECIPE_NOT_FOUND/);
await asUser(author);
for (let i = 2; i <= 5; i++) await db.query(submitSql, ["Món thử " + i, goodIngr, steps]);
await err(submitSql, ["Món thứ sáu", goodIngr, steps], /RATE_LIMITED/);
// Xóa món không trả lại lượt gửi trong ngày
const spare = (await one(`SELECT id FROM recipes WHERE created_by = $1 AND title = 'Món thử 5'`, [author])).id;
await db.query(`SELECT delete_my_recipe($1)`, [spare]);
await err(submitSql, ["Món thứ sáu", goodIngr, steps], /RATE_LIMITED/, "xóa rồi tạo lại vẫn bị giới hạn");

// Admin: hàng chờ, từ chối phải có lý do, nhật ký
await db.query(`INSERT INTO admins (user_id, note) VALUES ($1, 'test')`, [admin]);
await asUser(admin);
assert.equal((await one(`SELECT is_admin() AS a`)).a, true);
const queue = await rows(`SELECT * FROM admin_list_pending_recipes()`);
assert.equal(queue[0].id, sub.id, "cũ nhất trước");
assert.equal(queue[0].author_name, "Bếp Nhà Lan");
const seen = queue[0].submitted_at;
await err(`SELECT admin_review_recipe($1, false, $2)`, [sub.id, seen], /VALIDATION_ERROR/, "từ chối phải có lý do");
await err(`SELECT admin_review_recipe($1, true, NULL)`, [sub.id], /RECIPE_CHANGED/, "phải gửi submitted_at đã xem");
await db.query(`SELECT admin_review_recipe($1, false, $2, 'Thiếu lượng dầu chiên')`, [sub.id, seen]);
await err(`SELECT admin_review_recipe($1, true, $2)`, [sub.id, seen], /RECIPE_NOT_PENDING/, "đã xử lý thì không duyệt lại");
assert.equal((await one(`SELECT count(*)::int AS n FROM admin_audit_log WHERE admin_id = $1 AND action = 'recipe.reject'`, [admin])).n, 1);

// Tác giả sửa + gửi lại → pending, giữ lý do cũ; admin duyệt → hiện ra tìm kiếm + cộng đồng
await asUser(author);
const re = (await one(`SELECT submit_recipe('Trứng chiên cơm', 'mon_man', 2, $1::jsonb, $2::jsonb, p_recipe_id => $3) AS r`,
  [bad([{ ingredient_id: egg, amount: 200 }, { ingredient_id: rice.id, amount: 100 }, { ingredient_id: rice.id, amount: 10, unit: "ml" }]), steps, sub.id])).r;
assert.equal(re.status, "pending");
assert.equal((await one(`SELECT reject_reason FROM recipes WHERE id = $1`, [sub.id])).reject_reason, "Thiếu lượng dầu chiên");
assert.equal((await one(`SELECT count(*)::int AS n FROM recipe_ingredients WHERE recipe_id = $1`, [sub.id])).n, 3, "nguyên liệu thay mới, không cộng dồn");
await asUser(admin);
// Duyệt bằng submitted_at cũ (bản trước khi user gửi lại) → RECIPE_CHANGED, không duyệt nhầm bản admin chưa xem
await err(`SELECT admin_review_recipe($1, true, $2)`, [sub.id, seen], /RECIPE_CHANGED/, "user đổi nội dung lúc admin đang xem");
const seen2 = (await rows(`SELECT id, submitted_at FROM admin_list_pending_recipes()`)).find((x) => x.id === sub.id).submitted_at;
await db.query(`SELECT admin_review_recipe($1, true, $2)`, [sub.id, seen2]);
const appr = await one(`SELECT is_verified, reject_reason, reviewed_by FROM recipes WHERE id = $1`, [sub.id]);
assert.deepEqual([appr.is_verified, appr.reject_reason, appr.reviewed_by], [true, null, admin]);
assert.equal((await rows(`SELECT 1 FROM search_recipes(p_query => 'Trứng chiên cơm')`)).length, 1);
const comm = await rows(`SELECT id, author_name FROM list_community_recipes()`);
assert.deepEqual(comm.map((x) => [x.id, x.author_name]), [[sub.id, "Bếp Nhà Lan"]], "chỉ món cộng đồng đã duyệt, có tên tác giả");
// Audit H1: không bao giờ trả email làm tên tác giả (kể cả khi user tự sửa full_name thành email)
await db.query(`UPDATE profiles SET full_name = 'lan@bep.vn' WHERE id = $1`, [author]);
assert.equal((await one(`SELECT author_name FROM list_community_recipes()`)).author_name, "Người dùng Elytra", "tên dạng email bị ẩn");
await db.query(`UPDATE profiles SET full_name = '  ' WHERE id = $1`, [author]);
assert.equal((await one(`SELECT author_name FROM list_community_recipes()`)).author_name, "Người dùng Elytra", "tên trống");
await db.query(`UPDATE profiles SET full_name = 'Bếp Nhà Lan' WHERE id = $1`, [author]);
for (const [id, meta, want] of [
  ["00000000-0000-0000-0000-0000000000c1", {}, null],
  ["00000000-0000-0000-0000-0000000000c2", { full_name: "c2@x.test" }, null],
  ["00000000-0000-0000-0000-0000000000c3", { full_name: "  Lan  " }, "Lan"],
]) {
  await db.query(`INSERT INTO auth.users VALUES ($1, $2, $3)`, [id, `${id.slice(-2)}@x.test`, meta]);
  assert.equal((await one(`SELECT full_name FROM profiles WHERE id = $1`, [id])).full_name, want, `trigger không lấy email làm tên (${id.slice(-2)})`);
}
for (const role of ["anon", "authenticated"]) {
  assert.equal((await one(`SELECT has_function_privilege('${role}', 'public.safe_author_name(text)', 'EXECUTE') AS ok`)).ok, false);
}
await asUser(author);
await err(`SELECT submit_recipe('Đổi tên', 'mon_man', 2, $1::jsonb, $2::jsonb, p_recipe_id => $3)`, [goodIngr, steps, sub.id], /RECIPE_LOCKED/, "món đã duyệt không sửa");
await err(`SELECT delete_my_recipe($1)`, [sub.id], /RECIPE_LOCKED/);
const draft = (await rows(`SELECT id FROM recipes WHERE created_by = $1 AND status = 'pending'`, [author]))[0].id;
await db.query(`SELECT delete_my_recipe($1)`, [draft]);
assert.equal((await rows(`SELECT 1 FROM recipes WHERE id = $1`, [draft])).length, 0);

// Admin quản lý nguyên liệu
await asUser(admin);
await err(`SELECT admin_save_ingredient('Bột thử', 1, 300, 60, 30, 20)`, [], /VALIDATION_ERROR/, "đạm+béo+bột > 100 g");
await err(`SELECT admin_save_ingredient('Phở thử', 15, 100, 5, 1, 10)`, [], /VALIDATION_ERROR/, "nhóm 15 là món ăn sẵn");
await err(`SELECT admin_save_ingredient('Hạt thử', 1, 500, 20, 40, 20, p_allergen_ids => ARRAY[99])`, [], /VALIDATION_ERROR/);
const newIng = (await one(`SELECT admin_save_ingredient('Hạt chia', 1, 486, 16.5, 30.7, 7.7, 34.4, p_allergen_ids => ARRAY[5]) AS r`)).r;
assert.match(newIng.code, /^A\d{5}$/);
assert.equal((await one(`SELECT count(*)::int AS n FROM ingredient_allergens WHERE ingredient_id = $1`, [newIng.id])).n, 1);
await db.query(`SELECT admin_save_ingredient('Hạt chia đen', 1, 486, 16.5, 30.7, 7.7, 34.4, p_id => $1)`, [newIng.id]);
assert.equal((await one(`SELECT name_vi FROM ingredients WHERE id = $1`, [newIng.id])).name_vi, "Hạt chia đen");
assert.equal((await one(`SELECT admin_delete_ingredient($1) AS r`, [egg])).r.action, "deactivated", "trứng đã có công thức dùng → vô hiệu hóa");
assert.equal((await one(`SELECT is_active FROM ingredients WHERE id = $1`, [egg])).is_active, false);
assert.equal((await one(`SELECT admin_delete_ingredient($1) AS r`, [newIng.id])).r.action, "deleted");
await db.query(`SELECT admin_set_ingredient_active($1, true)`, [egg]);
assert.ok((await one(`SELECT count(*)::int AS n FROM admin_audit_log WHERE admin_id = $1`, [admin])).n >= 6, "mọi thao tác admin có nhật ký");

// ===== Sprint 8: giới hạn 30 lượt gọi AI/giờ =====
await err("SELECT consume_ai_quota(NULL)", [], /UNAUTHORIZED/, "thiếu user_id");
// Audit M1: chỉ service_role gọi được (Edge Function truyền user.id sau getUser())
for (const role of ["anon", "authenticated", "public"]) {
  assert.equal((await one(`SELECT has_function_privilege('${role}', 'public.consume_ai_quota(uuid)', 'EXECUTE') AS ok`)).ok, false, `${role} không gọi được`);
}
assert.equal((await one(`SELECT has_function_privilege('service_role', 'public.consume_ai_quota(uuid)', 'EXECUTE') AS ok`)).ok, true);
assert.equal((await one(`SELECT count(*)::int AS n FROM pg_proc WHERE proname = 'consume_ai_quota'`)).n, 1, "bản không tham số đã bị xóa");

for (let i = 1; i <= 30; i++) {
  const q = (await one(`SELECT consume_ai_quota($1) AS q`, [other])).q;
  assert.equal(q.allowed, true);
  if (i === 1) assert.equal(q.remaining, 29);
  if (i === 30) assert.equal(q.remaining, 0);
}
const blocked = (await one(`SELECT consume_ai_quota($1) AS q`, [other])).q;
assert.equal(blocked.allowed, false);
assert.equal(blocked.remaining, 0);
assert.ok(blocked.retry_after_seconds >= 1 && blocked.retry_after_seconds <= 3600);
assert.equal((await one(`SELECT count(*)::int AS n FROM ai_usage WHERE user_id = $1`, [other])).n, 30, "lần bị chặn không ghi thêm");

assert.equal((await one(`SELECT consume_ai_quota($1) AS q`, [author])).q.allowed, true, "user khác độc lập");

await db.query(`UPDATE ai_usage SET created_at = now() - interval '2 hours' WHERE user_id = $1`, [other]);
await db.query(`UPDATE ai_usage SET created_at = now() - interval '2 days' WHERE user_id = $1 AND created_at < now() - interval '1 hour'`, [other]);
assert.equal((await one(`SELECT consume_ai_quota($1) AS q`, [other])).q.allowed, true, "hết cửa sổ thì được lại");
assert.equal((await one(`SELECT count(*)::int AS n FROM ai_usage WHERE user_id = $1`, [other])).n, 1, "dòng cũ > 1 ngày bị dọn");

// ===== Sprint 8: sở thích ăn chay + điểm chất béo =====
const veg = "00000000-0000-0000-0000-0000000000e1";
await db.query(`INSERT INTO auth.users VALUES ($1, 'veg@x.test', '{}')`, [veg]);
await db.query(`UPDATE profiles SET target_calories = 2000, target_protein_g = 100, target_carbs_g = 250, target_fat_g = 60 WHERE id = $1`, [veg]);
await asUser(veg);

// 1. Giá trị lạ bị chặn
await err(`UPDATE profiles SET dietary_preference = 'keto' WHERE id = $1`, [veg], /profiles_dietary_preference_check/);

// 2. 'none': có món không phải món chay
const noneRecs = await rows(`SELECT * FROM recommend_dishes_for_user($1, 'lunch', 600, p_limit => 20)`, [veg]);
assert.ok(noneRecs.length > 0 && noneRecs.some((r) => r.category !== "mon_chay"), "none phải gợi ý cả món mặn");

// 3. 'vegetarian': chỉ món chay
await db.query(`UPDATE profiles SET dietary_preference = 'vegetarian' WHERE id = $1`, [veg]);
const vegRecs = await rows(`SELECT * FROM recommend_dishes_for_user($1, 'lunch', 600, p_limit => 20)`, [veg]);
assert.ok(vegRecs.length > 0 && vegRecs.every((r) => r.category === "mon_chay"), "vegetarian chỉ gợi ý mon_chay");

// 4. Điểm khớp công thức mới (40% calo + 30% đạm + 15% béo + 15% thời gian, +0.1 yêu thích)
await db.query(`UPDATE profiles SET dietary_preference = 'none' WHERE id = $1`, [veg]);
const scoredRecs = await rows(`SELECT * FROM recommend_dishes_for_user($1, 'lunch', 700, p_limit => 20)`, [veg]);
const tProt = Math.round(100 * 700 / 2000);
const tFat = Math.round(60 * 700 / 2000);
const parts = (row) => {
  const s = Number(row.suggested_servings); // Q1: điểm tính theo lượng ăn thật
  const kcal = Number(row.calories_per_serving) * s;
  const p = Number(row.protein_g_per_serving) * s;
  const f = Number(row.fat_g_per_serving) * s;
  const prep = Number(row.prep_time_minutes);
  const cook = Number(row.cook_time_minutes);
  const cal = Math.max(0, 1 - Math.abs(kcal - 700) / Math.max(700, 100));
  const prot = Math.max(0, 1 - Math.abs(p - tProt) / Math.max(tProt, 10));
  const fat = f <= tFat ? 1 : Math.max(0, 1 - (f - tFat) / Math.max(tFat, 10));
  const t = (prep + cook) <= 30 ? 1 : (prep + cook) <= 45 ? 0.8 : 0.6;
  return { cal, prot, fat, t };
};
for (const row of scoredRecs) {
  const { cal, prot, fat, t } = parts(row);
  const expected = Math.min(1, Math.round((0.40 * cal + 0.30 * prot + 0.15 * fat + 0.15 * t + (row.is_favorite ? 0.1 : 0)) * 100) / 100);
  assert.ok(Math.abs(Number(row.score) - expected) <= 0.011, `score không khớp công thức cho món ${row.title}: got ${row.score}, expected ${expected}`);
}

// Bước 5: phải có món vượt mức béo, và điểm SQL của nó khớp công thức có phạt béo (không im lặng bỏ qua)
const all20 = await rows(`SELECT * FROM recommend_dishes_for_user($1, 'lunch', 700, p_limit => 20)`, [veg]);
const fatty = all20.filter((r) => Number(r.fat_g_per_serving) * Number(r.suggested_servings) > tFat);
assert.ok(fatty.length > 0, "cần ít nhất 1 món vượt " + tFat + " g béo để kiểm phạt béo (dữ liệu hiện có không đủ)");
const r = fatty[0];
const { cal, prot, fat, t } = parts(r);
const oldScore = Math.min(1, Math.round((0.45 * cal + 0.35 * prot + 0.20 * t + (r.is_favorite ? 0.1 : 0)) * 100) / 100);
const newScore = Math.min(1, Math.round((0.40 * cal + 0.30 * prot + 0.15 * fat + 0.15 * t + (r.is_favorite ? 0.1 : 0)) * 100) / 100);
assert.ok(Math.abs(Number(r.score) - newScore) <= 0.011, `score món béo ${r.title}: got ${r.score}, expected ${newScore} (oldScore=${oldScore})`);
assert.ok(fat < 1, `món nhiều béo (${r.title}: ${r.fat_g_per_serving}g > ${tFat}g) phải có fat_score < 1`);

// Sprint 9: bucket sao lưu riêng tư, không policy nào cho app
const bk = await one(`SELECT public, file_size_limit::bigint AS lim FROM storage.buckets WHERE id = 'db-backups'`);
assert.equal(bk.public, false, "bucket sao lưu phải riêng tư");
assert.equal(Number(bk.lim), 52428800);
assert.equal((await one(`SELECT count(*)::int AS n FROM pg_policies WHERE schemaname = 'storage' AND (qual ILIKE '%db-backups%' OR with_check ILIKE '%db-backups%')`)).n, 0, "không policy nào mở bucket sao lưu");

// ===== Sprint 9: trần chung AI 600 lượt/giờ =====
const g1 = "00000000-0000-0000-0000-0000000000f1", g2 = "00000000-0000-0000-0000-0000000000f2";
for (const [id, m] of [[g1, "g1@x.test"], [g2, "g2@x.test"]]) await db.query(`INSERT INTO auth.users VALUES ($1, $2, '{}')`, [id, m]);
await db.query(`DELETE FROM ai_usage`);
await db.query(`INSERT INTO ai_usage (user_id) SELECT $1 FROM generate_series(1, 600)`, [g1]);
let gq = (await one(`SELECT consume_ai_quota($1) AS q`, [g2])).q;
assert.deepEqual([gq.allowed, gq.ai_enabled, gq.remaining], [true, false, 30], "vượt trần chung: vẫn cho qua nhưng tắt AI");
assert.equal((await one(`SELECT count(*)::int AS n FROM ai_usage WHERE user_id = $1`, [g2])).n, 0, "tắt AI thì không trừ lượt");
await db.query(`DELETE FROM ai_usage WHERE user_id = $1`, [g1]);
gq = (await one(`SELECT consume_ai_quota($1) AS q`, [g2])).q;
assert.deepEqual([gq.allowed, gq.ai_enabled, gq.remaining], [true, true, 29], "dưới trần chung: bật AI");

// ===== Audit H2: mã FCT dầu ăn / bột năng + hàm tính lại dinh dưỡng =====
assert.equal((await one(`SELECT count(*)::int AS n FROM recipe_ingredients ri JOIN ingredients i ON i.id = ri.ingredient_id
  WHERE i.code IN ('12001', '02022')`)).n, 0,
  "không còn dòng nào trỏ Bánh bích cốt / Khoai lang khô");
const oil = await rows(`SELECT r.slug, ri.calories_per_100g::float AS kcal, ri.fat_per_100g::float AS fat FROM recipe_ingredients ri
  JOIN ingredients i ON i.id = ri.ingredient_id JOIN recipes r ON r.id = ri.recipe_id WHERE ri.ingredient_name_raw ILIKE '%dầu ăn%' AND i.code = '06008'
  AND r.slug IN ('cach-lam-ca-bong-chay-chien-sa-gion-gion-cuc-ngon', 'cach-lam-suon-chien-sa-ot-ngon-het-y', 'ga-rang-muoi-gion-rum-thom-lung-cong-thuc-don-gian-ai-cung-lam-duoc')`);
assert.equal(oil.length, 3, "3 dòng dầu ăn ngấm khi chiên trỏ Dầu cọ 06008");
assert.ok(oil.every((o) => o.kcal === 900 && o.fat === 100), "số liệu chép từ bảng ingredients");
for (const role of ["anon", "authenticated"]) {
  assert.equal((await one(`SELECT has_function_privilege('${role}', 'public.recompute_recipe_nutrition(uuid)', 'EXECUTE') AS ok`)).ok, false, `${role} không gọi được`);
}
const nutBefore = await rows(`SELECT id, calories_per_serving, protein_g_per_serving, fat_g_per_serving, carbs_g_per_serving, total_sodium_mg FROM recipes ORDER BY id`);
await db.exec(`SELECT recompute_recipe_nutrition(id) FROM recipes`);
const nutAfter = await rows(`SELECT id, calories_per_serving, protein_g_per_serving, fat_g_per_serving, carbs_g_per_serving, total_sodium_mg FROM recipes ORDER BY id`);
assert.deepEqual(nutAfter, nutBefore, "tính lại toàn bộ món không đổi số nào (số liệu đã nhất quán)");

// Các test dưới chạy bằng role authenticated để RLS / trigger theo role có hiệu lực (superuser bỏ qua RLS)
await db.exec(`GRANT USAGE ON SCHEMA public, auth, storage TO authenticated;
  GRANT SELECT, INSERT, UPDATE ON public.profiles TO authenticated;
  GRANT SELECT ON public.recipes TO authenticated;
  GRANT SELECT, DELETE ON storage.objects TO authenticated;`);
const asRole = async (uid, fn) => {
  await db.exec("BEGIN");
  try {
    await db.query(`SELECT set_config('test.uid', $1, true)`, [uid]);
    await db.exec("SET LOCAL ROLE authenticated");
    return await fn();
  } finally {
    await db.exec("ROLLBACK");
  }
};

// ===== Audit M5: app ghi profiles → server tự tính mục tiêu, bỏ số app gửi =====
const m5 = "00000000-0000-0000-0000-0000000000e5";
await db.query(`INSERT INTO auth.users VALUES ($1, 'm5@x.test', '{}')`, [m5]);
assert.equal((await one(`SELECT target_calories FROM profiles WHERE id = $1`, [m5])).target_calories, null, "hồ sơ mới chưa có mục tiêu");
const m5Row = await asRole(m5, async () => {
  await db.query(`UPDATE profiles SET gender = 'male', age = 22, height_cm = 170, weight_kg = 65, activity_level = 'moderate',
    goal = 'lose_weight', bmr = 1, target_calories = 9999, target_protein_g = 999 WHERE id = $1`, [m5]);
  const row = await one(`SELECT bmi, bmr, tdee, target_calories, target_protein_g, target_fat_g, target_carbs_g, target_fiber_g, target_water_ml
    FROM profiles WHERE id = $1`, [m5]);
  await db.query(`UPDATE profiles SET goal = NULL, target_calories = 2000 WHERE id = $1`, [m5]);
  row.cleared = (await one(`SELECT target_calories, bmr FROM profiles WHERE id = $1`, [m5]));
  return row;
});
const m5Exp = (await one(`SELECT calculate_nutrition_targets('male', 22, 170, 65, 'moderate', 'lose_weight') AS r`)).r;
assert.deepEqual(
  [m5Row.bmi, m5Row.bmr, m5Row.tdee, m5Row.target_calories, m5Row.target_protein_g, m5Row.target_fat_g, m5Row.target_carbs_g, m5Row.target_fiber_g, m5Row.target_water_ml].map(Number),
  [m5Exp.bmi, m5Exp.bmr, m5Exp.tdee, m5Exp.target_calories, m5Exp.protein_g, m5Exp.fat_g, m5Exp.carbs_g, m5Exp.fiber_g, m5Exp.water_ml].map(Number),
  "số app gửi (9999 kcal) bị thay bằng số server tính");
assert.deepEqual([m5Row.cleared.target_calories, m5Row.cleared.bmr], [null, null], "thiếu trường thể trạng → xóa mục tiêu");
await assert.rejects(asRole(m5, () => db.query(`UPDATE profiles SET gender = 'male', age = 22, height_cm = 170, weight_kg = 65,
  activity_level = 'moderate', goal = 'bulk' WHERE id = $1`, [m5])), /goal|VALIDATION_ERROR|profiles_goal/, "goal lạ bị chặn");
await err(`UPDATE profiles SET age = 17 WHERE id = $1`, [m5], /profiles_age_range/, "tuổi 17 bị chặn như app (18–100)");
assert.equal((await one(`SELECT has_function_privilege('authenticated', 'public.profiles_compute_targets()', 'EXECUTE') AS ok`)).ok, false);

// ===== Audit M2: admin sửa dị ứng của nguyên liệu → recipe_allergens của món đang dùng nó đổi theo =====
const peanut = (await one(`SELECT id FROM allergens WHERE code = 'peanut'`)).id;
const hasAllergen = async (recipeId, allergenId) => (await one(`SELECT count(*)::int AS n FROM recipe_allergens WHERE recipe_id = $1 AND allergen_id = $2`, [recipeId, allergenId])).n === 1;
const seedWithRice = (await one(`SELECT r.id FROM recipes r JOIN recipe_ingredients x ON x.recipe_id = r.id
  WHERE r.created_by IS NULL AND x.ingredient_id = $1 AND NOT EXISTS (SELECT 1 FROM recipe_allergens ra WHERE ra.recipe_id = r.id AND ra.allergen_id = $2) LIMIT 1`, [rice.id, peanut]))?.id;
assert.ok(seedWithRice, "cần 1 món seed dùng nguyên liệu này");
assert.equal(await hasAllergen(sub.id, peanut), false, "món cộng đồng ban đầu không có đậu phộng");
await asUser(admin);
const riceRow = await one(`SELECT * FROM ingredients WHERE id = $1`, [rice.id]);
const saveRice = (allergenIds) => db.query(`SELECT admin_save_ingredient($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, p_allergen_ids => $11::int[], p_id => $12)`,
  [riceRow.name_vi, riceRow.category_id, riceRow.calories_per_100g, riceRow.protein_per_100g, riceRow.fat_per_100g, riceRow.carbs_per_100g,
   riceRow.fiber_per_100g ?? 0, riceRow.sodium_mg, riceRow.edible_portion_pct ?? 100, riceRow.density_g_per_ml ?? 1, allergenIds, rice.id]);
await saveRice([peanut]);
assert.equal(await hasAllergen(sub.id, peanut), true, "thêm dị ứng cho nguyên liệu → món cộng đồng dùng nó có dị ứng");
assert.equal((await one(`SELECT via_condiment FROM recipe_allergens WHERE recipe_id = $1 AND allergen_id = $2`, [sub.id, peanut])).via_condiment, false);
assert.equal(await hasAllergen(seedWithRice, peanut), true, "món seed dùng nguyên liệu cũng có dị ứng");
const eggAllergenBefore = (await rows(`SELECT allergen_id, via_condiment FROM recipe_allergens WHERE recipe_id = $1 AND allergen_id <> $2 ORDER BY allergen_id`, [sub.id, peanut]));
await saveRice([]);
assert.equal(await hasAllergen(sub.id, peanut), false, "bỏ dị ứng → món cộng đồng bỏ theo");
assert.deepEqual(await rows(`SELECT allergen_id, via_condiment FROM recipe_allergens WHERE recipe_id = $1 ORDER BY allergen_id`, [sub.id]), eggAllergenBefore,
  "dị ứng đến từ nguyên liệu khác (trứng) giữ nguyên");
assert.equal(await hasAllergen(seedWithRice, peanut), true, "món seed giữ lại (shortcut: không phân biệt nguồn từ khóa)");
await db.query(`DELETE FROM recipe_allergens WHERE recipe_id = $1 AND allergen_id = $2`, [seedWithRice, peanut]);
assert.equal((await one(`SELECT has_function_privilege('authenticated', 'public.sync_recipe_allergens_from_ingredient()', 'EXECUTE') AS ok`)).ok, false);

// ===== Audit M3: không ghi đè / xóa được ảnh của món đã duyệt =====
assert.equal((await one(`SELECT count(*)::int AS n FROM pg_policies WHERE schemaname = 'storage' AND tablename = 'objects' AND cmd = 'UPDATE'`)).n, 0,
  "không còn policy UPDATE trên storage.objects");
await db.query(`UPDATE recipes SET image_url = $2 WHERE id = $1`, [sub.id, base + `${author}/a.jpg`]);
const subImg = (await one(`SELECT image_url, status FROM recipes WHERE id = $1`, [sub.id]));
assert.equal(subImg.status, "approved");
const subImgName = subImg.image_url.split("/user-recipe-images/")[1];
await db.query(`INSERT INTO storage.objects (bucket_id, name) VALUES ('user-recipe-images', $1)`, [`${author}/rac.jpg`]);
const delImg = (uid, name) => asRole(uid, async () => (await db.query(`DELETE FROM storage.objects WHERE bucket_id = 'user-recipe-images' AND name = $1`, [name])).affectedRows);
assert.equal(await delImg(author, subImgName), 0, "ảnh món đã duyệt: tác giả không xóa được");
assert.equal(await delImg(author, `${author}/rac.jpg`), 1, "ảnh không món đã duyệt nào dùng: xóa được");
assert.equal(await delImg(other, `${author}/rac.jpg`), 0, "ảnh của người khác: không xóa được");

// Q1: hàm tính dinh dưỡng chỉ cho người đã đăng nhập
const calcSig = "public.calculate_nutrition_targets(varchar, int, numeric, numeric, varchar, varchar)";
assert.equal((await one(`SELECT has_function_privilege('anon', '${calcSig}', 'EXECUTE') AS ok`)).ok, false, "anon không gọi được");
assert.equal((await one(`SELECT has_function_privilege('authenticated', '${calcSig}', 'EXECUTE') AS ok`)).ok, true);

console.log("migrations replay + audit fixes: all checks passed");
