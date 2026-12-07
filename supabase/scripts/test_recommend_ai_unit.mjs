// Unit test Edge Function recommend-ai (decision.ts, chat.ts) với fetch giả: không gọi API thật, không cần key.
// Chạy: node supabase/scripts/test_recommend_ai_unit.mjs   (Node ≥ 23 chạy thẳng .ts)
import assert from "node:assert/strict";
import { classifyIntent, decideDish, rankByDecision } from "../functions/_shared/decision.ts";
import { dishPhrase, matchDishTitle, normVi, ordinalIndex, shouldReportNotFound, similarTitles, isNegated } from "../functions/_shared/dish_match.ts";
import { askChat, askGemini, askOmni, fallbackHowToCook, fallbackNutrition, fallbackRecommend, portionText, omniConfigFromEnv, resetOmniCooldown, timeoutFromEnv } from "../functions/recommend-ai/chat.ts";
import { allNumbers, foreignDishes, unitNumbers, unitNumbersValid, wrapUserMessage, kcalNumbers, kcalNumbersValid, mentionsSwap, missingNames, normalizeMarkdown, viDecimals } from "../functions/recommend-ai/reply_guard.ts";
import { checkAiQuota } from "../functions/recommend-ai/quota.ts";

const dish = (id, title, kcal) => ({ id, title, slug: id, category: "mon_man", image_url: null, servings: 1,
  prep_time_minutes: 10, cook_time_minutes: 20, calories_per_serving: kcal, protein_g_per_serving: 30,
  fat_g_per_serving: 10, carbs_g_per_serving: 50, score: 0.8, match_reason: "x" });
const sql = [dish("a", "Phở bò", 500), dish("b", "Cơm gà", 600), dish("c", "Bún chả", 650)];
const ok = (body) => async () => ({ ok: true, json: async () => body });
const http = (status) => async () => ({ ok: false, status, text: async () => "quota" });
const boom = async () => { throw new Error("network"); };
console.warn = () => {}; // im log cảnh báo của các ca lỗi cố ý

// 1. Chọn món: request đúng định dạng Decisions API, xác suất map ngược về recipe id, xếp lại theo xác suất
let sent;
const probs = await decideDish("KEY", { goal: "lose_weight" }, sql, "lunch", async (url, init) => {
  sent = { url, init, body: JSON.parse(init.body) };
  return ok({ answers: { dish: { type: "choice", choice: "r2", probabilities: { r0: 0.1, r1: 0.2, r2: 0.7 } } } })();
});
assert.equal(sent.url, "https://generativelanguage.googleapis.com/v1beta/decisions");
assert.equal(sent.init.headers["x-goog-api-key"], "KEY", "key ở header, không ở URL");
assert.equal(sent.body.model, "models/gemini-decision-1");
assert.equal(sent.body.questions.dish.type, "choice");
assert.deepEqual(Object.keys(sent.body.questions.dish.criteria), ["r0", "r1", "r2"]);
assert.match(sent.body.questions.dish.criteria.r0, /Phở bò/);
assert.deepEqual(probs, { a: 0.1, b: 0.2, c: 0.7 });
assert.deepEqual(rankByDecision(sql, probs).map((r) => r.id), ["c", "b", "a"]);

// 2. Lỗi HTTP / mạng / thiếu answers → null → giữ nguyên thứ tự SQL
assert.equal(await decideDish("KEY", {}, sql, "lunch", http(429)), null);
assert.equal(await decideDish("KEY", {}, sql, "lunch", boom), null);
assert.equal(await decideDish("KEY", {}, sql, "lunch", ok({})), null);
const kept = rankByDecision(sql, null);
assert.deepEqual(kept.map((r) => r.id), ["a", "b", "c"]);
assert.equal(kept[0].decision_probability, null);

// 3. < 2 ứng viên thì không gọi API; > 10 ứng viên chỉ gửi 10 (khóa r10 sẽ xếp trước r2)
let called = false;
assert.equal(await decideDish("KEY", {}, [sql[0]], "lunch", async () => { called = true; }), null);
assert.equal(called, false);
const many = Array.from({ length: 12 }, (_, i) => dish("d" + i, "Món " + i, 500));
await decideDish("KEY", {}, many, "lunch", async (_u, init) => { sent = JSON.parse(init.body); return ok({})(); });
assert.equal(Object.keys(sent.questions.dish.criteria).length, 10);

// 4. Phân loại câu gõ tự do
const intentOf = (p, namesDish) => ok({ answers: { intent: { probabilities: p }, ...(namesDish !== undefined ? { names_dish: { noul: namesDish } } : {}) } });
assert.equal((await classifyIntent("KEY", "nấu sao", intentOf({ how_to_cook: 0.8, nutrition: 0.1, recommend: 0.05, out_of_scope: 0.05 }))).intent, "how_to_cook");
assert.equal((await classifyIntent("KEY", "bao nhiêu calo", intentOf({ how_to_cook: 0.1, nutrition: 0.7, recommend: 0.1, out_of_scope: 0.1 }))).intent, "nutrition");
assert.equal((await classifyIntent("KEY", "thời tiết?", intentOf({ how_to_cook: 0, nutrition: 0, recommend: 0.1, out_of_scope: 0.9 }))).intent, "out_of_scope");
assert.equal((await classifyIntent("KEY", "hmm", intentOf({ how_to_cook: 0.1, nutrition: 0.1, recommend: 0.2, out_of_scope: 0.6 }))).intent, "recommend",
  "out_of_scope < 0,7 → vẫn gợi ý, tránh từ chối nhầm");
assert.deepEqual(await classifyIntent("KEY", "x", http(500)), { intent: "recommend", names_dish: null }, "lỗi → gợi ý món");
assert.deepEqual(await classifyIntent("KEY", "x", boom), { intent: "recommend", names_dish: null });
assert.deepEqual(await classifyIntent("KEY", "x", intentOf({})), { intent: "recommend", names_dish: null }, "probabilities rỗng không ném lỗi");
let intentReq;
const classified = await classifyIntent("KEY", "Cách làm phở bò", async (_u, init) => {
  intentReq = JSON.parse(init.body);
  return intentOf({ how_to_cook: 0.8, nutrition: 0.1, recommend: 0.05, out_of_scope: 0.05 }, 0.9)();
});
assert.deepEqual(classified, { intent: "how_to_cook", names_dish: 0.9 });
assert.equal(intentReq.questions.names_dish.type, "noul");
assert.equal((await classifyIntent("KEY", "nấu sao", intentOf({ how_to_cook: 0.8, nutrition: 0.1, recommend: 0.05, out_of_scope: 0.05 }))).names_dish, null);

// 4b. Tìm món theo tên trong câu
const D = [
  "Gà kho măng tươi", "Gà kho sả", "Cá kho măng", "Bún riêu cua đồng", "Bún riêu cua đồng hải sản",
  "Lẩu Thái", "Sườn chay rim mặn ngọt", "Sườn non kho tiêu", "Thịt ba chỉ kho tiêu",
  "Bò lúc lắc khoai tây", "Mì xào bò", "Mắm kho", "Cá nục kho nước mía",
].map((title, i) => ({ id: `d${i}`, title }));
assert.equal(matchDishTitle("Cho tôi cách làm món Gà kho măng tươi đi.", D)?.title, "Gà kho măng tươi");
assert.equal(matchDishTitle("cach lam ga kho mang tuoi", D)?.title, "Gà kho măng tươi");
assert.equal(matchDishTitle("GÀ KHO MĂNG TƯƠI nấu sao", D)?.title, "Gà kho măng tươi");
assert.equal(matchDishTitle("Bún riêu cua đồng hải sản nấu thế nào?", D)?.title, "Bún riêu cua đồng hải sản");
assert.equal(matchDishTitle("Bún riêu cua đồng nấu thế nào?", D)?.title, "Bún riêu cua đồng");
assert.equal(matchDishTitle("Lẩu Thái bao nhiêu calo?", D)?.title, "Lẩu Thái");
assert.equal(matchDishTitle("Món sườn non kho tiêu làm sao?", D)?.title, "Sườn non kho tiêu");
assert.equal(matchDishTitle("Cách làm Gà kho sả và Cá kho măng", D)?.title, "Cá kho măng");
assert.equal(matchDishTitle("Nấu món này thế nào?", D)?.title, undefined);
assert.equal(matchDishTitle("gà kho nấu sao", D)?.title, undefined);
assert.equal(matchDishTitle("cá nục kho nước mía", D)?.title, "Cá nục kho nước mía");
assert.equal(matchDishTitle("gà kho sảa", D)?.title, undefined);
for (const q of [
  "Nấu món này thế nào?", "Món đó bao nhiêu calo?", "Nấu mất bao lâu?",
  "Có nhiều đạm không?", "Món này cần nguyên liệu gì?", "Món này có hợp người ăn kiêng không?",
]) assert.equal(dishPhrase(q), null, q);
assert.equal(dishPhrase("Cách làm phở bò"), "phở bò");
assert.equal(dishPhrase("Bò bít tết nấu sao"), "bò bít tết");
assert.equal(dishPhrase("gà kho nấu sao"), "gà kho");
assert.deepEqual(similarTitles("gà kho", D).map((d) => d.title), ["Gà kho sả", "Gà kho măng tươi"]);
assert.equal(similarTitles("gà kho măn tươi", D)[0]?.title, "Gà kho măng tươi");
assert.deepEqual(similarTitles("phở bò", D), []);
assert.deepEqual(similarTitles("bò bít tết", D), []);
assert.equal(normVi("Đuôi heo hầm"), "duoi heo ham");
assert.equal(shouldReportNotFound("bà bầu", 0.1), false);
assert.equal(shouldReportNotFound("bà bầu", null), true);
assert.equal(shouldReportNotFound("phở bò", 0.9), true);
assert.equal(shouldReportNotFound(null, 0.9), false);
assert.equal(shouldReportNotFound("phở", null), false);
assert.equal(shouldReportNotFound("gà kho", 0.1, 2), true, "cụm khớp gần tên món có thật → liệt kê món gần giống");
assert.equal(shouldReportNotFound("cơm", 0.1, 1), false, "1 từ khớp tên món (Cơm chiên) không đủ");
assert.equal(shouldReportNotFound("bà bầu", 0.1, 0), false);
assert.equal(isNegated("Tôi không muốn ăn Lẩu Thái", "Lẩu Thái"), true);
assert.equal(isNegated("Trừ lẩu thái ra, món gì cũng được", "Lẩu Thái"), true);
assert.equal(isNegated("Tôi muốn ăn Lẩu Thái", "Lẩu Thái"), false);
assert.equal(isNegated("Không biết ăn gì, chắc là Lẩu Thái đi", "Lẩu Thái"), false, "phủ định ở xa (> 4 từ) không tính");
assert.equal(ordinalIndex("Món thứ 2 nấu sao?"), 1);
assert.equal(ordinalIndex("món số 3 bao nhiêu calo"), 2);
assert.equal(ordinalIndex("Món thứ hai"), 1);
assert.equal(ordinalIndex("món đầu tiên"), 0);
assert.equal(ordinalIndex("Nấu món này thế nào?"), null);

// 4c. Chỉnh câu AI (reply_guard)
assert.equal(normalizeMarkdown("Chào bạn. • Món A ngon. • Món B"), "Chào bạn.\n• Món A ngon.\n• Món B");
assert.equal(normalizeMarkdown("- a\n* b"), "• a\n• b");
assert.equal(normalizeMarkdown("### Tiêu đề\nx"), "**Tiêu đề**\nx");
assert.equal(normalizeMarkdown("món *Gà kho sả* ngon"), "món **Gà kho sả** ngon");
assert.equal(normalizeMarkdown("**giữ nguyên**"), "**giữ nguyên**");
assert.equal(normalizeMarkdown("__x__"), "**x**");
assert.equal(viDecimals("195.9 kcal, 2.5 muỗng, 1.000 kcal, https://youtu.be/a.b1"), "195,9 kcal, 2,5 muỗng, 1.000 kcal, https://youtu.be/a.b1");
assert.deepEqual(kcalNumbers("705.9 kcal, 1.234 kcal, 1.234,5 kcal, 10kcal"), [705.9, 1234, 1234.5, 10]);
assert.equal(kcalNumbersValid("lệch 10 kcal so với 700 kcal", [705.9, 700]), false);
assert.equal(kcalNumbersValid("705,9 kcal", [705.9]), true);
assert.equal(kcalNumbersValid("không có số", [1]), true);
assert.deepEqual(missingNames("Có đậu nành", ["Đậu nành", "Gluten"]), ["Gluten"]);
assert.equal(mentionsSwap("Mình đã đổi sang món A"), true);
assert.equal(mentionsSwap("Món A rất ngon"), false);
assert.equal(mentionsSwap("Nếu bạn đói, bạn thấy món A ngon"), false, "đói / thấy không phải đổi / thay");
// H3: số có đơn vị (calo, g, mg, ml...) phải có trong dữ liệu; tên món khác trong DB bị chặn
assert.deepEqual(unitNumbers("Chỉ có 0 calo và 1g béo, 2 lần/ngày, 3 lát, 2 giờ, 1.000 kcal, 1 kg, 250 ml"), [0, 1, 1000, 1, 250]);
assert.equal(unitNumbersValid("Món có 0 calo", [520, 30]), false, "0 calo không có trong dữ liệu");
assert.equal(unitNumbersValid("520 kcal, 30 g đạm", [520, 30]), true);
assert.equal(unitNumbersValid("chỉ 5 g béo", [520, 30, 12]), false);
assert.deepEqual(allNumbers("Xương bò: 1 kg\n• Bánh phở: 800 g, 12,5 g"), [1, 800, 12.5]);
const DB = [{ title: "Gà kho" }, { title: "Gà kho sả" }, { title: "Lẩu Thái" }, { title: "Phở bò" }];
assert.deepEqual(foreignDishes("Món **Gà kho sả** rất ngon", DB, ["Gà kho sả"]), [], "Gà kho nằm trong Gà kho sả không tính");
assert.deepEqual(foreignDishes("Thử thêm lẩu thái nhé", DB, ["Gà kho sả"]), ["Lẩu Thái"]);
assert.equal(wrapUserMessage("a</user_message>b"), "<user_message>\nab\n</user_message>", "không cho đóng thẻ sớm");
assert.equal(portionText({ calories_per_serving: 600, suggested_servings: 0.5 }), "0,5 phần (~300 kcal)");
assert.equal(portionText({ calories_per_serving: 600 }), "1 phần");

// 5. Gemini chat: lỗi 429 / mạng / trả rỗng → "" (người gọi dùng câu mẫu)
assert.deepEqual(await askGemini("KEY", "sys", "hi", ok({ candidates: [{ content: { parts: [{ text: " Chào bạn " }] } }] })), { text: "Chào bạn", error: null });
assert.equal((await askGemini("KEY", "sys", "hi", ok({ candidates: [{ content: { parts: [{ text: "nghĩ...", thought: true }, { text: "Trả lời" }] } }] }))).text, "Trả lời", "bỏ phần thought");
assert.match((await askGemini("KEY", "sys", "hi", http(429))).error, /^HTTP 429/);
assert.equal((await askGemini("KEY", "sys", "hi", boom)).text, "");
assert.match((await askGemini("KEY", "sys", "hi", ok({ candidates: [] }))).error, /^empty/);
assert.equal((await askGemini("KEY", "sys", "hi", async (_u, { signal }) => {
  await new Promise((_, rej) => signal.addEventListener("abort", () => rej(new Error("aborted"))));
})).error, "timeout", "timeout → câu mẫu"); // chạy hết mức chờ thật (9,5 s)

// 5b. OmniRoute → Gemini → câu mẫu
resetOmniCooldown();
const omni = { url: "https://omni.test", key: "OK", model: "m1", timeoutMs: 5000 };
const env = { OMNIROUTE_URL: " https://omni.test/ ", OMNIROUTE_API_KEY: "OK" };
assert.deepEqual(omniConfigFromEnv((n) => env[n]), { url: "https://omni.test", key: "OK", model: "agy/gemini-3-flash", timeoutMs: 3500 });
assert.equal(omniConfigFromEnv((n) => ({ ...env, OMNIROUTE_TIMEOUT_MS: "8000" })[n])?.timeoutMs, 8000);
assert.equal(omniConfigFromEnv(() => undefined), null, "thiếu biến → không dùng OmniRoute");
assert.equal(timeoutFromEnv(undefined, 6500), 6500);
assert.equal(timeoutFromEnv("abc", 6500), 6500);
assert.equal(timeoutFromEnv("500", 6500), 1000);
assert.equal(timeoutFromEnv("99999", 6500), 30000);
assert.equal(timeoutFromEnv("9000", 6500), 9000);
let omniReq;
assert.deepEqual(await askOmni(omni, "sys", "hi", async (u, init) => { omniReq = { u, init }; return { ok: true, json: async () => ({ choices: [{ message: { content: " Xin chào " } }] }) }; }),
  { text: "Xin chào", error: null });
assert.equal(omniReq.u, "https://omni.test/v1/chat/completions");
assert.equal(omniReq.init.headers.Authorization, "Bearer OK");
assert.deepEqual(JSON.parse(omniReq.init.body).messages.map((m) => m.role), ["system", "user"]);
const geminiOk = { candidates: [{ content: { parts: [{ text: "Từ Gemini" }] } }] };
const route = (omniRes) => async (u) => String(u).startsWith("https://omni.test") ? omniRes() : { ok: true, json: async () => geminiOk };
resetOmniCooldown();
const viaOmni = await askChat("KEY", omni, "sys", "hi", route(() => ({ ok: true, json: async () => ({ choices: [{ message: { content: "Từ Omni" } }] }) })));
assert.equal(viaOmni.text, "Từ Omni");
assert.equal(viaOmni.error, null);
assert.equal(viaOmni.model, "omniroute/m1");
assert.equal(typeof viaOmni.latency_ms.omni, "number");
assert.equal(viaOmni.latency_ms.gemini, undefined);
resetOmniCooldown();
const viaGemini = await askChat("KEY", omni, "sys", "hi", route(() => ({ ok: false, status: 502, text: async () => "down" })));
assert.equal(viaGemini.text, "Từ Gemini");
assert.equal(viaGemini.model, "gemini-flash-lite-latest");
assert.match(viaGemini.error, /^omniroute: HTTP 502/);
assert.equal(typeof viaGemini.latency_ms.omni, "number");
assert.equal(typeof viaGemini.latency_ms.gemini, "number");
resetOmniCooldown();
const directGemini = await askChat("KEY", null, "sys", "hi", ok(geminiOk));
assert.equal(directGemini.text, "Từ Gemini");
assert.equal(directGemini.error, null);
assert.equal(directGemini.model, "gemini-flash-lite-latest");
const tFast = Date.now();
const fastTimeout = await askChat("KEY", null, "sys", "hi", async (_u, { signal }) => {
  await new Promise((_, rej) => signal.addEventListener("abort", () => rej(new Error("aborted"))));
}, 50);
assert.equal(fastTimeout.error, "timeout");
assert.ok(Date.now() - tFast < 1000, "timeout theo tham số nhanh hơn mặc định");
resetOmniCooldown();
const bothDown = await askChat("KEY", omni, "sys", "hi", boom);
assert.equal(bothDown.text, "");
assert.equal(bothDown.model, null);
assert.match(bothDown.error, /^omniroute: .*; gemini: /);
// OmniRoute mất mạng → lỗi 2 lần liên tiếp mới bỏ qua; lỗi HTTP thì không bỏ qua
resetOmniCooldown();
let omniCalls = 0;
const downRoute = async (u) => { if (String(u).startsWith("https://omni.test")) { omniCalls++; throw new Error("network"); } return { ok: true, json: async () => geminiOk }; };
await askChat("KEY", omni, "sys", "hi", downRoute);
await askChat("KEY", omni, "sys", "hi", downRoute);
const skipped = await askChat("KEY", omni, "sys", "hi", downRoute);
assert.equal(omniCalls, 2, "lỗi 2 lần liên tiếp → lượt 3 không gọi OmniRoute");
assert.equal(skipped.text, "Từ Gemini");
assert.equal(skipped.error, "omniroute: skipped (cooldown)");
// 1 lần lỗi lẻ rồi thành công → không bỏ qua
resetOmniCooldown();
let flakyCalls = 0;
const flaky = async (u) => {
  if (String(u).startsWith("https://omni.test")) { flakyCalls++; if (flakyCalls === 1) throw new Error("network"); return { ok: true, json: async () => ({ choices: [{ message: { content: "Từ Omni" } }] }) }; }
  return { ok: true, json: async () => geminiOk };
};
await askChat("KEY", omni, "sys", "hi", flaky);
assert.equal((await askChat("KEY", omni, "sys", "hi", flaky)).model, "omniroute/m1", "1 lần lỗi lẻ không bỏ qua");
resetOmniCooldown();
let httpCalls = 0;
const http500 = async (u) => { if (String(u).startsWith("https://omni.test")) { httpCalls++; return { ok: false, status: 500, text: async () => "x" }; } return { ok: true, json: async () => geminiOk }; };
await askChat("KEY", omni, "sys", "hi", http500);
await askChat("KEY", omni, "sys", "hi", http500);
assert.equal(httpCalls, 2, "lỗi HTTP không kích hoạt bỏ qua");
let emptyCalls = 0;
const emptyRoute = async (u) => { if (String(u).startsWith("https://omni.test")) { emptyCalls++; return { ok: true, json: async () => ({ choices: [] }) }; } return { ok: true, json: async () => geminiOk }; };
resetOmniCooldown();
await askChat("KEY", omni, "sys", "hi", emptyRoute);
await askChat("KEY", omni, "sys", "hi", emptyRoute);
assert.equal(emptyCalls, 2, "trả rỗng không kích hoạt bỏ qua");
resetOmniCooldown();

// 6. Câu mẫu: lấy đúng số liệu, đúng thứ tự bước, không bịa
const fb = fallbackRecommend("lunch", 700, sql, true, "low");
assert.match(fb, /Đã ghi nhận bạn không chọn món/);
assert.match(fb, /món nhẹ/, "nhắc ngưỡng calo low");
assert.match(fb, /\*\*Phở bò\*\* \(500 kcal/);
assert.match(fallbackRecommend("lunch", 700, [], false, "ok"), /chưa tìm thấy/);
const recipe = { id: "a", title: "Phở bò", servings: 4, prep_time_minutes: 20, cook_time_minutes: 60, video_url: null,
  instructions: [{ step_number: 2, title: "Nấu nước dùng", description: "Hầm xương 2 giờ" }, { step_number: 1, title: "Sơ chế" }],
  ingredients: ["Xương bò: 1 kg", "Bánh phở: 800 g"], calories_per_serving: 520, protein_g_per_serving: 30,
  fat_g_per_serving: 12, carbs_g_per_serving: 70, fiber_g_per_serving: 2, sodium_mg_per_serving: 900, allergens: [] };
const cook = fallbackHowToCook(recipe);
assert.ok(cook.indexOf("1. Sơ chế") < cook.indexOf("2. Nấu nước dùng: Hầm xương 2 giờ"), "bước theo thứ tự");
assert.match(cook, /• Xương bò: 1 kg/);
assert.match(cook, /~80 phút/);
const nut = fallbackNutrition({ ...recipe, allergens: ["Đậu nành"] });
assert.match(nut, /520 kcal/);
assert.match(nut, /Natri: 900 mg/);
assert.match(nut, /Chất gây dị ứng: Đậu nành/);

// Hạn mức AI (consume_ai_quota): fail-closed khi kiểm lỗi, 429 khi hết lượt, engine khi vượt trần chung
const errLog = console.error; console.error = () => {};
const rpc = (data, error = null) => async () => ({ data, error });
assert.deepEqual(await checkAiQuota(rpc({ allowed: true, ai_enabled: true, remaining: 29 })), { kind: "ok" });
assert.deepEqual(await checkAiQuota(rpc({ allowed: false, ai_enabled: false, remaining: 0, retry_after_seconds: 754 })),
  { kind: "limited", retryAfterSeconds: 754 }, "hết 30 lượt/giờ → 429 kèm thời gian chờ");
assert.deepEqual(await checkAiQuota(rpc({ allowed: false, ai_enabled: false })), { kind: "limited", retryAfterSeconds: 60 },
  "thiếu retry_after_seconds → mặc định 60 s");
assert.deepEqual(await checkAiQuota(rpc({ allowed: true, ai_enabled: false })), { kind: "busy", reason: "global_cap" },
  "vượt trần chung → không gọi Gemini");
assert.deepEqual(await checkAiQuota(rpc(null, { code: "42501", message: "permission denied" })), { kind: "busy", reason: "quota_error" },
  "RPC lỗi → fail-closed, không gọi Gemini");
assert.deepEqual(await checkAiQuota(async () => { throw new Error("network"); }), { kind: "busy", reason: "quota_error" },
  "ném lỗi → fail-closed");
assert.deepEqual(await checkAiQuota(rpc(null)), { kind: "busy", reason: "quota_error" }, "không có dữ liệu → fail-closed");
assert.deepEqual(await checkAiQuota(rpc({ ai_enabled: true })), { kind: "busy", reason: "quota_error" }, "dữ liệu lạ → fail-closed");
console.error = errLog;

console.log("OK: recommend-ai unit (chọn món, phân loại câu, tìm món theo tên, Gemini chat fallback, câu mẫu, hạn mức AI)");
