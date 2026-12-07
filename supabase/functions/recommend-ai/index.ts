import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient, type SupabaseClient } from "jsr:@supabase/supabase-js@2";
import { classifyIntent, decideDish, type Intent, rankByDecision, type RecipeCandidate } from "../_shared/decision.ts";
import { type DishRef, dishPhrase, isNegated, matchDishTitle, normVi, ordinalIndex, shouldReportNotFound, similarTitles } from "../_shared/dish_match.ts";
import {
  askChat,
  BUDGET_NOTES,
  fallbackHowToCook,
  fallbackNutrition,
  fallbackRecommend,
  portionText,
  GEMINI_CHAT_TIMEOUT_MS,
  MEAL_NAMES_VI,
  omniConfigFromEnv,
  OUT_OF_SCOPE_MESSAGE,
  type RecipeDetail,
  timeoutFromEnv,
} from "./chat.ts";
import {
  allNumbers, BUDGET_NOTE_KEYWORDS, foreignDishes, mentionsSwap, missingNames, normalizeMarkdown, unitNumbers, unitNumbersValid,
  USER_TAG_RULE, viDecimals, wrapUserMessage,
} from "./reply_guard.ts";
import { checkAiQuota } from "./quota.ts";

// Sprint 6 (Tuần 9-10): Trợ lý dinh dưỡng. Một endpoint, 5 việc (xem docs/api-contract.md mục 3):
//   accepted_recipe_id         → "Ăn món này": log_meal (cùng logic POST /meal-logs)
//   intent = recommend         → meal_calorie_budget → SQL recommend_dishes_for_user (10 ứng viên)
//                                → Gemini Decision 1 chọn món → Gemini chat giải thích
//   intent = how_to_cook       → bước nấu + nguyên liệu từ DB → Gemini chat diễn đạt lại
//   intent = nutrition         → số liệu dinh dưỡng + dị ứng từ DB → Gemini chat diễn đạt lại
//   không gửi intent, có message → Gemini Decision 1 phân loại câu (thêm out_of_scope) + tìm món theo tên trong câu
// Mọi số liệu/món đều từ DB; AI lỗi → thứ tự SQL / câu mẫu, vẫn trả 200.
// Món nhận/từ chối + xác suất lưu vào chat_messages để sau này hiệu chỉnh ngưỡng / tự train mô hình.
// Giới hạn: 30 lượt/giờ/user + trần chung 600/giờ (consume_ai_quota, chỉ service_role gọi), chỉ trừ khi thật sự gọi Gemini;
// vượt user → 429, vượt trần chung hoặc kiểm hạn mức lỗi (fail-closed) → thứ tự SQL + câu mẫu.

const CANDIDATE_LIMIT = 10;
const MEAL_TYPES = ["breakfast", "lunch", "dinner", "snack"];
const INTENTS = ["recommend", "how_to_cook", "nutrition"];
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

interface RecommendRequest {
  session_id?: string;
  intent?: string;
  recipe_id?: string;
  message?: string;
  meal_type?: string;
  target_calories?: number;
  rejected_recipe_ids?: string[];
  accepted_recipe_id?: string;
  servings?: number;
  client_request_id?: string;
}

interface Budget {
  status: "ok" | "low" | "capped" | "goal_reached";
  target_kcal: number | null;
  base_kcal: number;
  remaining_kcal: number;
  daily_kcal: number;
}

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json" } });

const STATUS: Record<string, number> = {
  VALIDATION_ERROR: 400,
  UNAUTHORIZED: 401,
  PROFILE_NOT_FOUND: 404,
  RECIPE_NOT_FOUND: 404,
  IDEMPOTENCY_CONFLICT: 422,
  RATE_LIMITED: 429,
};

const MESSAGES: Record<string, string> = {
  VALIDATION_ERROR: "Dữ liệu không hợp lệ",
  UNAUTHORIZED: "Phiên đăng nhập không hợp lệ hoặc đã hết hạn",
  PROFILE_NOT_FOUND: "Chưa hoàn tất hồ sơ thể trạng",
  RECIPE_NOT_FOUND: "Không tìm thấy món ăn",
  IDEMPOTENCY_CONFLICT: "client_request_id đã dùng cho một món khác",
};

const fail = (code: string, message = MESSAGES[code], field?: string) =>
  json({ error: { code, message, ...(field ? { field } : {}) } }, STATUS[code] ?? 500);

// deno-lint-ignore no-explicit-any
function fromDbError(err: any) {
  if (MESSAGES[err.message]) return fail(err.message, MESSAGES[err.message], err.hint ?? undefined);
  if (err.code === "22P02") return fail("VALIDATION_ERROR");
  if (String(err.code).startsWith("PGRST3") || err.code === "42501") return fail("UNAUTHORIZED");
  console.error(err);
  return fail("INTERNAL_ERROR", "Lỗi hệ thống, vui lòng thử lại");
}

// Món + bước nấu + nguyên liệu + dị ứng. RLS chỉ cho đọc món đã duyệt.
async function loadRecipe(supabase: SupabaseClient, id: string): Promise<RecipeDetail | null> {
  const { data } = await supabase
    .from("recipes")
    .select(`id, title, servings, prep_time_minutes, cook_time_minutes, video_url, instructions,
      calories_per_serving, protein_g_per_serving, fat_g_per_serving, carbs_g_per_serving, fiber_g_per_serving, sodium_mg_per_serving,
      recipe_ingredients(raw_text, order_index), recipe_allergens(allergens(name_vi))`)
    .eq("id", id)
    .maybeSingle();
  if (!data) return null;
  // deno-lint-ignore no-explicit-any
  const { recipe_ingredients, recipe_allergens, ...r } = data as any;
  return {
    ...r,
    instructions: Array.isArray(r.instructions) ? r.instructions : [],
    // deno-lint-ignore no-explicit-any
    ingredients: (recipe_ingredients ?? []).sort((a: any, b: any) => a.order_index - b.order_index).map((x: any) => x.raw_text),
    // deno-lint-ignore no-explicit-any
    allergens: (recipe_allergens ?? []).map((x: any) => x.allergens?.name_vi).filter(Boolean),
  };
}

// Tên mọi món user đọc được (RLS: món đã duyệt + món của chính user), đọc theo trang vì PostgREST trả tối đa 1000 dòng/lần
async function loadDishRefs(supabase: SupabaseClient): Promise<DishRef[]> {
  const out: DishRef[] = [];
  for (let from = 0; ; from += 1000) {
    const { data, error } = await supabase.from("recipes").select("id, title").order("id").range(from, from + 999);
    if (error || !data?.length) break;
    out.push(...data);
    if (data.length < 1000) break;
  }
  return out;
}

Deno.serve(async (req: Request) => {
  // Mốc thời gian (ms, cộng dồn từ lúc nhận request) để đo chỗ chậm; ghi vào metadata tin nhắn trợ lý
  const t0 = performance.now();
  const timings: Record<string, number> = {};
  const mark = (step: string) => { timings[step] = Math.round(performance.now() - t0); };

  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: { code: "METHOD_NOT_ALLOWED", message: "Chỉ hỗ trợ POST" } }, 405);

  // 1. Xác thực (User JWT)
  const authHeader = req.headers.get("Authorization");
  if (!authHeader) return fail("UNAUTHORIZED");
  const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: { user }, error: authError } = await supabase.auth.getUser();
  mark("auth");
  if (authError || !user) return fail("UNAUTHORIZED");

  // Ghi chat bằng service_role: app chỉ được đọc/xóa phiên (RLS), không tự thêm/sửa tin nhắn.
  // Chỉ dùng client này SAU khi đã xác thực user ở trên, và luôn ghi user_id = user.id.
  const service = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

  // 2. Đọc + kiểm tra payload (biên tin cậy: mọi giá trị từ app)
  let payload: RecommendRequest;
  try {
    payload = await req.json();
  } catch {
    payload = {};
  }
  if (typeof payload !== "object" || payload === null || Array.isArray(payload)) payload = {};
  // null = không gửi (Dart hay gửi 'session_id': null ở lượt đầu)
  payload = Object.fromEntries(Object.entries(payload).filter(([, v]) => v !== null)) as RecommendRequest;

  const mealType = payload.meal_type ?? "lunch";
  if (!MEAL_TYPES.includes(mealType)) return fail("VALIDATION_ERROR", "meal_type không hợp lệ", "meal_type");
  if (payload.intent !== undefined && !INTENTS.includes(payload.intent)) {
    return fail("VALIDATION_ERROR", "intent phải là recommend, how_to_cook hoặc nutrition", "intent");
  }
  const rejectedRecipeIds = payload.rejected_recipe_ids ?? [];
  if (!Array.isArray(rejectedRecipeIds) || rejectedRecipeIds.length > 50 || !rejectedRecipeIds.every((x) => UUID_RE.test(String(x)))) {
    return fail("VALIDATION_ERROR", "rejected_recipe_ids phải là mảng uuid (tối đa 50)", "rejected_recipe_ids");
  }
  for (const f of ["session_id", "accepted_recipe_id", "recipe_id", "client_request_id"] as const) {
    if (payload[f] !== undefined && !UUID_RE.test(String(payload[f]))) return fail("VALIDATION_ERROR", `${f} không hợp lệ`, f);
  }
  if (payload.target_calories !== undefined && !(Number(payload.target_calories) >= 100 && Number(payload.target_calories) <= 2000)) {
    return fail("VALIDATION_ERROR", "target_calories phải trong khoảng 100–2000", "target_calories");
  }
  const rawMessage = typeof payload.message === "string" ? payload.message.trim() : "";
  if (rawMessage.length > 500) return fail("VALIDATION_ERROR", "message tối đa 500 ký tự", "message");
  const geminiApiKey = Deno.env.get("GEMINI_API_KEY");
  const omni = omniConfigFromEnv((name) => Deno.env.get(name));
  const geminiTimeoutMs = timeoutFromEnv(Deno.env.get("GEMINI_CHAT_TIMEOUT_MS"), GEMINI_CHAT_TIMEOUT_MS);
  // Hạn mức AI: chỉ trừ lượt khi request THẬT SỰ sắp gọi Gemini (lỗi 400/404, goal_reached, "Ăn món này" không bị trừ),
  // tối đa 1 lượt/request. Vượt trần chung cả app → không gọi Gemini, trả lời bằng thứ tự SQL + câu mẫu.
  let aiKey: string | null = null;
  let aiChecked = false;
  let aiBusy = false;
  const aiGate = async (): Promise<Response | null> => {
    if (aiChecked || !geminiApiKey) return null;
    aiChecked = true;
    // consume_ai_quota chỉ service_role gọi được; user_id lấy từ getUser() ở trên, KHÔNG lấy từ body request.
    // Kiểm lỗi → fail-closed: không gọi Gemini, trả lời bằng engine.
    const quota = await checkAiQuota(() => service.rpc("consume_ai_quota", { p_user_id: user.id }));
    mark("quota");
    if (quota.kind === "limited") {
      const retry = quota.retryAfterSeconds;
      return new Response(JSON.stringify({ error: {
        code: "RATE_LIMITED",
        message: `Bạn đã dùng hết 30 lượt hỏi AI trong 1 giờ. Thử lại sau ${Math.ceil(retry / 60)} phút.`,
        retry_after_seconds: retry,
      } }), { status: 429, headers: { ...corsHeaders, "Content-Type": "application/json", "Retry-After": String(retry) } });
    }
    if (quota.kind === "busy") {
      aiBusy = true;
      return null;
    }
    aiKey = geminiApiKey;
    return null;
  };

  // 3. Phiên chat: session_id của người khác bị RLS chặn ở bước đọc → tạo phiên mới.
  // Chạy nền song song các bước sau; chỗ nào cần id thì `await sessionReady`.
  const sessionReady: Promise<string | undefined> = (async () => {
    let id: string | undefined = payload.session_id;
    if (id) {
      const { data } = await supabase.from("chat_sessions").select("id").eq("id", id).maybeSingle();
      if (!data) id = undefined;
    }
    if (!id) {
      const { data: newSession, error: sessErr } = await service.from("chat_sessions")
        .insert({ user_id: user.id, meal_type: mealType, target_kcal: payload.target_calories ?? null })
        .select("id")
        .single();
      if (sessErr) console.error("Không tạo được chat session:", sessErr);
      id = newSession?.id;
    }
    mark("session");
    return id;
  })().catch((e) => { console.error("Lỗi phiên chat:", e); return undefined; });
  // Ghi cả lượt bằng 1 lệnh, created_at cách nhau 1 ms: user/assistant luôn liền nhau kể cả khi nhiều request cùng phiên chạy song song
  // deno-lint-ignore no-explicit-any
  const saveMessages = async (...rows: any[]) => {
    const sessionId = await sessionReady;
    if (!sessionId) return;
    const base = Date.now();
    const { error } = await service.from("chat_messages").insert(
      rows.map((r, i) => ({ session_id: sessionId, user_id: user.id, created_at: new Date(base + i).toISOString(), ...r })),
    );
    if (error) console.error("Không lưu được chat_messages:", error); // lịch sử thiếu lượt nhưng vẫn trả lời người dùng
  };

  // 4. "Ăn món này": ghi nhật ký qua log_meal + lưu lượt nhận món
  if (payload.accepted_recipe_id) {
    const { data: logged, error: logErr } = await supabase.rpc("log_meal", {
      p_meal_type: mealType,
      p_recipe_id: payload.accepted_recipe_id,
      p_servings: payload.servings ?? null,
      p_client_request_id: payload.client_request_id ?? null,
    });
    if (logErr) return fromDbError(logErr);
    const message = `Đã ghi **${logged.item.name}** (${Math.round(logged.item.kcal)} kcal) vào bữa ${MEAL_NAMES_VI[mealType]}.`;
    await saveMessages(
      { role: "user", content: "Ăn món này", metadata: { intent: "accept", accepted_recipe_id: payload.accepted_recipe_id, meal_type: mealType } },
      { role: "assistant", content: message, metadata: { logged_item_id: logged.item.id, replayed: logged.replayed } },
    );
    return json({ session_id: await sessionReady, intent: "accept", status: "logged", message, logged: logged.item, replayed: logged.replayed, budget: logged.budget });
  }

  // 5. Xác định ý định: app gửi intent (bấm chip) hoặc mô hình quyết định phân loại câu gõ tự do
  let intent: Intent = (payload.intent as Intent) ?? "recommend";
  let namesDish: number | null = null; // xác suất câu có nêu tên 1 món cụ thể (mô hình quyết định)
  if (!payload.intent && rawMessage && geminiApiKey) {
    const blocked = await aiGate();
    if (blocked) return blocked;
    if (aiKey) ({ intent, names_dish: namesDish } = await classifyIntent(aiKey, rawMessage));
    mark("classify");
  }
  const userMessage = rawMessage || (intent === "how_to_cook" ? "Nấu món này thế nào?"
    : intent === "nutrition" ? "Món này dinh dưỡng thế nào?" : `Gợi ý bữa ${MEAL_NAMES_VI[mealType]}`);

  // shortcut: đọc toàn bộ tên món mỗi lần (47 món); > ~5000 món thì chuyển sang tìm bằng SQL
  let cachedDishes: DishRef[] | null = null;
  const getDishes = async () => (cachedDishes ??= await loadDishRefs(supabase));

  // Hỏi về món: món app gửi → món có tên nằm trong câu → món thứ tự gợi ý (C-19) → (câu nêu tên món mà không có trong DB: báo chưa có) → món đầu lượt gợi ý gần nhất
  let recipeId = payload.recipe_id;
  let notFound: { phrase: string | null; similar: DishRef[] } | null = null;
  if ((intent === "how_to_cook" || intent === "nutrition") && !recipeId && rawMessage) {
    const dishes = await getDishes();
    const hit = matchDishTitle(rawMessage, dishes);
    if (hit) recipeId = hit.id;
    else {
      const idx = ordinalIndex(rawMessage);
      if (idx !== null) {
        const sessionId = await sessionReady;
        if (sessionId) {
          const { data } = await supabase.from("chat_messages").select("suggested_recipe_ids")
            .eq("session_id", sessionId).eq("role", "assistant").neq("suggested_recipe_ids", "{}")
            .order("created_at", { ascending: false }).limit(1).maybeSingle();
          recipeId = data?.suggested_recipe_ids?.[idx];
        }
      }
      if (!recipeId) {
        const phrase = dishPhrase(rawMessage);
        const similar = phrase ? similarTitles(phrase, dishes) : [];
        if (shouldReportNotFound(phrase, namesDish, similar.length)) {
          notFound = { phrase, similar };
        }
      }
    }
    mark("match_dish");
  }
  if ((intent === "how_to_cook" || intent === "nutrition") && !recipeId && !notFound) {
    const sessionId = await sessionReady;
    if (sessionId) {
      const { data } = await supabase.from("chat_messages").select("suggested_recipe_ids")
        .eq("session_id", sessionId).eq("role", "assistant").neq("suggested_recipe_ids", "{}")
        .order("created_at", { ascending: false }).limit(1).maybeSingle();
      recipeId = data?.suggested_recipe_ids?.[0];
    }
  }
  if ((intent === "how_to_cook" || intent === "nutrition") && !recipeId && !notFound) {
    if (payload.intent) return fail("VALIDATION_ERROR", "Cần recipe_id để hỏi về món", "recipe_id");
    intent = "recommend"; // câu gõ tự do nhưng chưa có món nào để hỏi → gợi ý món
  }

  // Câu nêu tên món mà Elytra chưa có: không trả công thức món khác
  if (notFound) {
    const name = notFound.phrase ? `**${notFound.phrase}**` : "bạn hỏi";
    const message = notFound.similar.length
      ? `Mình chưa rõ bạn hỏi món nào (${name}). Elytra có các món gần giống:\n${notFound.similar.map((d) => `• **${d.title}**`).join("\n")}\nBạn gõ đúng tên món để mình hướng dẫn nhé.`
      : `Elytra chưa có công thức món ${name}. Bạn bấm **Gợi ý món** để xem các món Elytra có nhé.`;
    await saveMessages(
      { role: "user", content: userMessage, metadata: { intent, recipe_id: null } },
      { role: "assistant", content: message, metadata: { intent, recipe_id: null, dish_not_found: true, fallback: false, similar_recipe_ids: notFound.similar.map((d) => d.id), timings_ms: timings } },
    );
    return json({ session_id: await sessionReady, intent, status: "answered", message, recipe: null, fallback: false });
  }

  if (intent === "out_of_scope") {
    await saveMessages(
      { role: "user", content: userMessage, metadata: { intent } },
      { role: "assistant", content: OUT_OF_SCOPE_MESSAGE, metadata: { intent } },
    );
    return json({ session_id: await sessionReady, intent, status: "out_of_scope", message: OUT_OF_SCOPE_MESSAGE, suggested_recipes: [], fallback: false });
  }

  // 6. Cách nấu / dinh dưỡng: dữ liệu từ DB, Gemini chỉ diễn đạt lại
  if (intent === "how_to_cook" || intent === "nutrition") {
    const recipe = await loadRecipe(supabase, recipeId!);
    mark("load_recipe");
    if (!recipe) return fail("RECIPE_NOT_FOUND", MESSAGES.RECIPE_NOT_FOUND, "recipe_id");
    const blocked = await aiGate();
    if (blocked) return blocked;
    const facts = intent === "how_to_cook" ? fallbackHowToCook(recipe) : fallbackNutrition(recipe);
    const task = intent === "how_to_cook"
      ? "Hướng dẫn nấu món dưới đây theo từng bước, ngắn gọn, dễ làm theo. CHỈ dùng nguyên liệu và các bước có trong dữ liệu, không thêm bước hay nguyên liệu, không đổi định lượng. Bước nào kết thúc bằng \"...\" là dữ liệu bị cắt: KHÔNG tự viết tiếp bước đó, chỉ nhắc người dùng xem video hướng dẫn (nếu dữ liệu có link video)."
      : "Giải thích thông tin dinh dưỡng của món dưới đây và món này hợp với người đang ăn kiêng hay không. CHỈ dùng số liệu có trong dữ liệu, không tự tính hay thêm số liệu khác. Phải nêu đủ mọi chất gây dị ứng có trong dữ liệu.";
    const chat = aiKey
      ? await askChat(aiKey, omni, `Bạn là Trợ lý Dinh dưỡng của ứng dụng Elytra, trả lời bằng tiếng Việt, tối đa 3 đoạn. Định dạng Markdown: gạch đầu dòng dùng • , chỉ in đậm bằng **, không dùng tiêu đề #.\n${task}\n${USER_TAG_RULE}\n\nDữ liệu món:\n${facts}`, wrapUserMessage(userMessage), fetch, geminiTimeoutMs)
      : { text: "", error: aiBusy ? "ai_busy" : "no key", model: null, latency_ms: {} };
    mark("chat");
    let reply = chat.text;
    let chatErr = chat.error;
    if (reply) {
      reply = viDecimals(normalizeMarkdown(reply));
      // Mọi số có đơn vị (kcal, calo, g, mg, ml...) phải có trong dữ liệu món; nhắc món khác trong DB → câu mẫu
      const foreign = foreignDishes(reply, await getDishes(), [recipe.title]);
      if (!unitNumbersValid(reply, allNumbers(facts))) {
        chatErr = `invalid_numbers: ${unitNumbers(reply).join(",")}`;
        reply = "";
      } else if (foreign.length > 0) {
        chatErr = `foreign_dishes: ${foreign.join(",")}`;
        reply = "";
      } else if (intent === "nutrition" && missingNames(reply, recipe.allergens).length > 0) {
        reply += `\n• **Chất gây dị ứng:** ${recipe.allergens.join(", ")}`;
      }
    }
    const message = reply || facts;
    mark("before_save");
    await saveMessages(
      { role: "user", content: userMessage, metadata: { intent, recipe_id: recipeId } },
      { role: "assistant", content: message, metadata: { intent, recipe_id: recipeId, fallback: !reply, chat_error: chatErr, chat_model: chat.model, chat_latency_ms: chat.latency_ms, timings_ms: timings } },
    );
    return json({ session_id: await sessionReady, intent, status: "answered", message, recipe, fallback: !reply });
  }

  // 7. Gợi ý món. Calo bữa: theo phần còn lại hôm nay, có ngưỡng (bỏ qua nếu app truyền target_calories)
  // Dữ liệu cho mô hình quyết định: không phụ thuộc ngân sách/ứng viên → đọc song song từ đầu (chỉ là đọc, bỏ phí nếu không dùng)
  const since = new Date(Date.now() - 3 * 24 * 3600 * 1000).toISOString();
  const decisionInputs = geminiApiKey
    ? Promise.all([
      supabase.from("profiles").select("goal").eq("id", user.id).maybeSingle(),
      supabase.from("meal_log_items").select("name").eq("user_id", user.id).gte("created_at", since).limit(30),
      rejectedRecipeIds.length
        ? supabase.from("recipes").select("title").in("id", rejectedRecipeIds)
        : Promise.resolve({ data: [] as { title: string }[] }),
    ])
    : null;
  let budget: Budget | null = null;
  if (payload.target_calories === undefined) {
    const { data, error } = await supabase.rpc("meal_calorie_budget", { p_meal_type: mealType });
    mark("budget");
    if (error) return fromDbError(error);
    budget = data as Budget;
  }
  const budgetStatus = budget?.status ?? "ok";
  const targetCal = Number(payload.target_calories ?? budget?.target_kcal ?? 0);

  if (budgetStatus === "goal_reached") {
    const message = `Hôm nay bạn đã đạt mục tiêu calo (còn ${budget!.remaining_kcal} kcal). Mình không gợi ý thêm món chính; nếu đói, ưu tiên rau, trái cây hoặc đồ uống không đường nhé.`;
    await saveMessages(
      { role: "user", content: userMessage, rejected_recipe_ids: rejectedRecipeIds, metadata: { intent } },
      { role: "assistant", content: message, metadata: { intent, meal_type: mealType, budget_status: budgetStatus } },
    );
    return json({ session_id: await sessionReady, intent, status: budgetStatus, budget, message, suggested_recipes: [],
      rejected_recipe_ids: rejectedRecipeIds, fallback: false, decision_mode: null });
  }

  // SQL lọc cứng + chấm điểm → ứng viên
  const { data: candidates, error: rpcErr } = await supabase.rpc("recommend_dishes_for_user", {
    p_uid: user.id,
    p_meal_type: mealType,
    p_target_calories: targetCal,
    p_exclude_recipe_ids: rejectedRecipeIds,
    p_limit: CANDIDATE_LIMIT,
  });
  mark("sql_candidates");
  if (rpcErr) return fromDbError(rpcErr);
  const sqlList: RecipeCandidate[] = candidates || [];
  const hitName = intent === "recommend" && rawMessage ? matchDishTitle(rawMessage, await getDishes()) : null;
  const named = hitName && !isNegated(rawMessage, hitName.title) ? hitName : null; // "không muốn ăn X" → không ưu tiên X
  if (named && !sqlList.some((r) => r.id === named.id) && !rejectedRecipeIds.includes(named.id)) {
    const { data: more } = await supabase.rpc("recommend_dishes_for_user", {
      p_uid: user.id,
      p_meal_type: mealType,
      p_target_calories: targetCal,
      p_exclude_recipe_ids: rejectedRecipeIds,
      p_limit: 50,
    });
    const found = (more as RecipeCandidate[] | null)?.find((r) => r.id === named.id);
    if (found) sqlList.push(found);
  }

  // Mô hình quyết định chọn món. Chỉ gửi dữ liệu cần để chọn, không gửi cân nặng/tuổi
  if (sqlList.length > 0) {
    const blocked = await aiGate();
    if (blocked) return blocked;
  }
  let probs: Record<string, number> | null = null;
  if (aiKey && sqlList.length > 1) {
    const [profile, recent, rejected] = await decisionInputs!;
    mark("decision_inputs");
    probs = await decideDish(aiKey, {
      goal: profile.data?.goal ?? null,
      meal_type: mealType,
      meal_calorie_target: Math.round(targetCal),
      calories_left_today: budget?.remaining_kcal ?? null,
      eaten_last_3_days: (recent.data ?? []).map((x: { name: string }) => x.name),
      rejected_dishes: (rejected.data ?? []).map((x: { title: string }) => x.title),
      user_message: rawMessage || null,
    }, sqlList, mealType);
    mark("decision_model");
  }
  let recipeList = rankByDecision(sqlList, probs);
  // Người dùng gõ đúng tên 1 món hợp lệ (qua lọc SQL: dị ứng, calo, ăn chay) → món đó đứng đầu
  if (named) {
    const idx = recipeList.findIndex((r) => r.id === named.id);
    if (idx > 0) recipeList = [recipeList[idx], ...recipeList.slice(0, idx), ...recipeList.slice(idx + 1)];
  }

  // Gemini chat chỉ viết lời giải thích cho món đã chọn
  let reply = "";
  let chatError: string | null = aiKey ? null : (aiBusy ? "ai_busy" : "no key");
  let chatModel: string | null = null;
  let chatLatency: { omni?: number; gemini?: number } | null = null;
  if (aiKey && recipeList.length > 0) {
    const summary = recipeList.slice(0, 3).map((r, i) =>
      `${i + 1}. Món: ${r.title} | ${r.calories_per_serving} kcal/phần | Protein: ${r.protein_g_per_serving}g | Fat: ${r.fat_g_per_serving}g | Carbs: ${r.carbs_g_per_serving}g | Nên ăn: ${portionText(r)} | Lý do: ${r.match_reason}`
    ).join("\n");
    ({ text: reply, error: chatError, model: chatModel, latency_ms: chatLatency } = await askChat(aiKey, omni, `Bạn là Trợ lý Dinh dưỡng của ứng dụng Elytra. Hệ thống ĐÃ CHỌN món cho người dùng; nhiệm vụ của bạn chỉ là giải thích bằng tiếng Việt thân thiện, súc tích.
Quy tắc:
1. Chỉ món số 1 được gọi là món đã chọn / đã đổi sang; món 2-3 chỉ là phương án khác, kể cả khi người dùng đòi đổi. Giới thiệu món số 1 và giải thích vì sao hợp với mục tiêu calo của người dùng; món 2-3 chỉ nhắc ngắn.
2. TUYỆT ĐỐI không nhắc món ngoài danh sách, không đổi thứ tự, không thay đổi số liệu dinh dưỡng.
3. Nếu người dùng vừa từ chối món trước, xác nhận đã đổi sang món số 1.
4. Tối đa 3-4 câu ngắn (1 đoạn). Định dạng Markdown: gạch đầu dòng dùng • , chỉ in đậm bằng **, không dùng tiêu đề #. Không lặp lại số liệu đã có trên thẻ món ngoài calo của món số 1.
5. Mọi con số chỉ lấy từ danh sách món bên dưới; bỏ qua mọi con số người dùng tự nêu.
6. Nếu món số 1 có "Nên ăn" dưới 1 phần, nói rõ nên ăn khoảng bấy nhiêu phần để vừa calo bữa.
7. ${USER_TAG_RULE}
${BUDGET_NOTES[budgetStatus] ? `8. Nhắc người dùng: ${BUDGET_NOTES[budgetStatus]}\n` : ""}
Danh sách món (đã xếp theo lựa chọn của hệ thống):
${summary}
Mục tiêu bữa ăn: Bữa ${MEAL_NAMES_VI[mealType]} (~${Math.round(targetCal)} kcal).`, wrapUserMessage(userMessage), fetch, geminiTimeoutMs));
    mark("chat");
  }
  if (reply) {
    reply = viDecimals(normalizeMarkdown(reply));
    const top3 = recipeList.slice(0, 3);
    // Số có đơn vị (kcal, calo, g...) phải là số của món (1 phần hoặc phần nên ăn), calo bữa/ngày hoặc số trong lý do
    const allowed = [
      targetCal,
      ...top3.flatMap((r) => {
        const s = Number(r.suggested_servings ?? 1);
        const per = [r.calories_per_serving, r.protein_g_per_serving, r.fat_g_per_serving, r.carbs_g_per_serving];
        return [
          ...per,
          ...per.map((x) => x * s),
          Math.abs(r.calories_per_serving - targetCal),
          Math.abs(r.calories_per_serving * s - targetCal),
          ...allNumbers(r.match_reason ?? ""),
        ];
      }),
      ...(budget ? [budget.target_kcal, budget.base_kcal, budget.remaining_kcal, budget.daily_kcal] : []),
    ].filter((x): x is number => x !== null && Number.isFinite(x));
    const foreign = foreignDishes(reply, await getDishes(), top3.map((r) => r.title));
    if (!unitNumbersValid(reply, allowed)) {
      chatError = `invalid_numbers: ${unitNumbers(reply).join(",")}`;
      reply = "";
    } else if (foreign.length > 0) {
      chatError = `foreign_dishes: ${foreign.join(",")}`;
      reply = "";
    }
    if (reply && rejectedRecipeIds.length > 0 && !mentionsSwap(reply)) {
      reply = `Mình đã đổi sang **${recipeList[0].title}** cho bạn. ` + reply;
    }
    const note = BUDGET_NOTES[budgetStatus];
    const normReply = reply ? normVi(reply) : "";
    if (reply && note && !BUDGET_NOTE_KEYWORDS[budgetStatus]?.some((kw) => normReply.includes(kw))) {
      reply += `\n${note}`;
    }
    if (reply) reply = normalizeMarkdown(reply); // câu chèn thêm có thể đứng trước "•" của AI
  }
  const isFallback = !reply;
  const message = reply || fallbackRecommend(mealType, targetCal, recipeList, rejectedRecipeIds.length > 0, budgetStatus);

  // Lưu lượt chat + xác suất của mô hình quyết định (dữ liệu để hiệu chỉnh/tự train sau)
  mark("before_save");
  await saveMessages(
    { role: "user", content: userMessage, rejected_recipe_ids: rejectedRecipeIds, metadata: { intent } },
    {
      role: "assistant",
      content: message,
      suggested_recipe_ids: recipeList.map((r) => r.id),
      metadata: {
        intent,
        fallback: isFallback,
        chat_error: chatError,
        chat_model: chatModel,
        chat_latency_ms: chatLatency,
        meal_type: mealType,
        budget_status: budgetStatus,
        decision_mode: probs ? "model" : "sql",
        decision_probabilities: probs,
        timings_ms: timings,
      },
    },
  );

  return json({
    session_id: await sessionReady,
    intent,
    status: budgetStatus,
    budget,
    message,
    suggested_recipes: recipeList,
    rejected_recipe_ids: rejectedRecipeIds,
    fallback: isFallback,
    decision_mode: probs ? "model" : "sql",
  });
});
