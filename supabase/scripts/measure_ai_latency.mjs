// Đo độ trễ thực tế của recommend-ai (Gemini / OmniRoute / mô hình quyết định) và tổng hợp chốt mức chờ.
// Đo: node --env-file=../.elytra-test.env supabase/scripts/measure_ai_latency.mjs --mode G --n 30 --kinds recommend,how_to_cook,nutrition
// Tổng hợp: node supabase/scripts/measure_ai_latency.mjs --summarize [--data <file.jsonl>] [--out docs/report/ai-latency-<YYYY-MM-DD>.md]
import fs from "node:fs";
import path from "node:path";

const args = process.argv.slice(2);
const flag = (k) => { const i = args.indexOf(k); return i >= 0 && args[i + 1] && !args[i + 1].startsWith("--") ? args[i + 1] : null; };
const hasFlag = (k) => args.includes(k);

const SUMMARIZE = hasFlag("--summarize");
const MODE = flag("--mode")?.toUpperCase() ?? null;
const N_PER_KIND = Number(flag("--n") ?? 20);
const VALID_KINDS = ["recommend", "how_to_cook", "nutrition"];
const KINDS = (flag("--kinds") ?? VALID_KINDS.join(",")).split(",").map((s) => s.trim()).filter(Boolean);
const DEFAULT_DATA = path.resolve(import.meta.dirname, "../../../test-artifacts/ai-latency.jsonl");
const DATA_PATH = path.resolve(flag("--data") ?? DEFAULT_DATA);
const OUT_FLAG = flag("--out");

const MEAL_TYPES = ["breakfast", "lunch", "dinner", "snack"];
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
const ceil500 = (v) => Math.ceil(v / 500) * 500;

function percentile(arr, q) {
  if (!arr.length) return null;
  const s = [...arr].sort((a, b) => a - b);
  return s[clamp(Math.ceil(q * s.length) - 1, 0, s.length - 1)];
}

function vnDay(d = new Date()) {
  const vn = new Date(d.getTime() + 7 * 3600 * 1000);
  return vn.toISOString().slice(0, 10);
}

function vnTime(iso) {
  const vn = new Date(new Date(iso).getTime() + 7 * 3600 * 1000);
  return `${vn.toISOString().slice(0, 10)} ${vn.toISOString().slice(11, 16)}`;
}

async function checkMode(omniUrl) {
  if (!omniUrl) {
    console.warn("Cảnh báo: thiếu OMNI_PUBLIC_URL, bỏ qua kiểm tra nhanh trạng thái OmniRoute.");
    return true;
  }
  let on = false, info = "";
  const ac = new AbortController();
  const timer = setTimeout(() => ac.abort(), 5000);
  try {
    const res = await fetch(`${omniUrl.replace(/\/+$/, "")}/v1/chat/completions`, {
      method: "POST", headers: { "Content-Type": "application/json" }, body: "{}", signal: ac.signal,
    });
    on = res.status === 401;
    info = `HTTP ${res.status}`;
  } catch (e) {
    info = ac.signal.aborted ? "timeout" : (e?.message || String(e));
  } finally {
    clearTimeout(timer);
  }
  if ((MODE === "O" && !on) || (MODE === "G" && on)) {
    console.error(`Chế độ không khớp: --mode ${MODE} nhưng OmniRoute đang ${on ? "BẬT" : "TẮT"} (${info})`);
    return false;
  }
  return true;
}

async function runMeasure() {
  const { SUPABASE_URL: URL_, ANON_KEY, SERVICE_ROLE_KEY, OMNI_PUBLIC_URL } = process.env;
  if (!URL_ || !ANON_KEY || !SERVICE_ROLE_KEY || !["G", "O"].includes(MODE)
    || !Number.isInteger(N_PER_KIND) || N_PER_KIND < 1
    || !KINDS.length || KINDS.some((k) => !VALID_KINDS.includes(k))) {
    console.error("Thiếu/sai SUPABASE_URL, ANON_KEY, SERVICE_ROLE_KEY, --mode G|O, --n (>0) hoặc --kinds");
    process.exit(2);
  }
  if (!(await checkMode(OMNI_PUBLIC_URL))) {
    process.exitCode = 3;
    return;
  }

  const call = async (p, { method = "GET", token = ANON_KEY, key = ANON_KEY, body } = {}) => {
    const headers = { apikey: key, Authorization: `Bearer ${token}`, ...(body !== undefined ? { "Content-Type": "application/json" } : {}) };
    const t0 = performance.now();
    const res = await fetch(URL_ + p, { method, headers, body: body !== undefined ? JSON.stringify(body) : undefined });
    const ms = Math.round(performance.now() - t0);
    const text = await res.text();
    let parsed = null;
    try { parsed = text ? JSON.parse(text) : null; } catch { parsed = text; }
    return { status: res.status, body: parsed, ms };
  };
  const admin = (p, opts = {}) => call(p, { ...opts, token: SERVICE_ROLE_KEY, key: SERVICE_ROLE_KEY });

  const users = [];
  const makeUser = async () => {
    const email = `e2e-${crypto.randomUUID()}@elytra.test`, password = crypto.randomUUID();
    const u = await admin("/auth/v1/admin/users", { method: "POST", body: { email, password, email_confirm: true } });
    if (u.status !== 200) throw new Error(`Tạo user lỗi ${u.status}`);
    users.push(u.body.id);
    await admin(`/rest/v1/profiles?id=eq.${u.body.id}`, {
      method: "PATCH",
      body: { target_calories: 2000, target_protein_g: 120, target_carbs_g: 200, target_fat_g: 60, goal: "lose_weight", dietary_preference: "none" },
    });
    const s = await call("/auth/v1/token?grant_type=password", { method: "POST", body: { email, password } });
    if (s.status !== 200 || !s.body?.access_token) throw new Error(`Đăng nhập user lỗi ${s.status}`);
    return { id: u.body.id, token: s.body.access_token };
  };

  fs.mkdirSync(path.dirname(DATA_PATH), { recursive: true });
  try {
    const rRes = await admin("/rest/v1/recipes?select=id,title&status=eq.approved&order=title.asc");
    const recipes = rRes.body ?? [];
    if ((KINDS.includes("how_to_cook") || KINDS.includes("nutrition")) && !recipes.length) {
      throw new Error("Không có món đã duyệt để đo how_to_cook / nutrition");
    }

    let curUser = null, sessionId = null, userTurns = 0;
    const idx = { recommend: 0, how_to_cook: 0, nutrition: 0 };
    const counts = { recommend: 0, how_to_cook: 0, nutrition: 0 };
    const total = N_PER_KIND * KINDS.length;
    let done = 0;

    for (let round = 0; round < N_PER_KIND; round++) {
      for (const kind of KINDS) {
        if (!curUser || userTurns >= 25) {
          curUser = await makeUser();
          sessionId = null;
          userTurns = 0;
        }
        let body, picked = null;
        if (kind === "recommend") {
          body = { meal_type: MEAL_TYPES[idx.recommend++ % MEAL_TYPES.length] };
        } else {
          picked = recipes[idx[kind]++ % recipes.length];
          body = { intent: kind, recipe_id: picked.id };
        }
        if (sessionId) body.session_id = sessionId;

        const at = new Date().toISOString();
        let res = null;
        try {
          res = await call("/functions/v1/recommend-ai", { method: "POST", token: curUser.token, body });
        } catch {
          res = { status: 0, body: null, ms: null };
        }

        counts[kind]++;
        done++;
        let row;
        if (res.status === 200) {
          userTurns++;
          sessionId = res.body?.session_id ?? sessionId;
          const mRes = sessionId
            ? await admin(`/rest/v1/chat_messages?session_id=eq.${sessionId}&role=eq.assistant&order=created_at.desc&limit=1`)
            : null;
          const msg = mRes?.body?.[0] ?? null;
          const m = msg?.metadata ?? {};
          const t = m.timings_ms ?? {};
          row = {
            at, mode: MODE, kind, status: 200, client_ms: res.ms,
            omni_ms: typeof m.chat_latency_ms?.omni === "number" ? m.chat_latency_ms.omni : null,
            gemini_ms: typeof m.chat_latency_ms?.gemini === "number" ? m.chat_latency_ms.gemini : null,
            classify_ms: typeof t.classify === "number" && typeof t.auth === "number" ? t.classify - t.auth : null,
            decision_ms: typeof t.decision_model === "number" && typeof t.decision_inputs === "number" ? t.decision_model - t.decision_inputs : null,
            chat_model: m.chat_model ?? null,
            fallback: typeof m.fallback === "boolean" ? m.fallback : null,
            chat_error: m.chat_error ?? null,
            recipe_title: res.body?.recipe?.title ?? res.body?.suggested_recipes?.[0]?.title ?? picked?.title ?? null,
            message_len: typeof res.body?.message === "string" ? res.body.message.length : (typeof msg?.content === "string" ? msg.content.length : null),
          };
          const src = row.omni_ms != null ? `omni=${row.omni_ms}ms` : (row.gemini_ms != null ? `gemini=${row.gemini_ms}ms` : "ai=none");
          console.log(`[${MODE} ${kind} ${counts[kind]}/${N_PER_KIND}] ${src} client=${row.client_ms}ms model=${row.chat_model ?? "fallback"}`);
        } else {
          row = {
            at, mode: MODE, kind, status: res.status, client_ms: null,
            omni_ms: null, gemini_ms: null, classify_ms: null, decision_ms: null,
            chat_model: null, fallback: null, chat_error: null, recipe_title: null, message_len: null,
          };
          console.log(`[${MODE} ${kind} ${counts[kind]}/${N_PER_KIND}] status=${res.status} -> đổi user mới`);
          curUser = null;
          sessionId = null;
          userTurns = 0;
        }
        fs.appendFileSync(DATA_PATH, JSON.stringify(row) + "\n", "utf8");
        if (done < total) await sleep(1000);
      }
    }
    console.log(`Đã ghi ${done} lượt vào ${DATA_PATH}`);
  } finally {
    for (const id of users) await admin(`/auth/v1/admin/users/${id}`, { method: "DELETE" });
  }
}

function fmtStat(arr, quantiles, thresholds = []) {
  if (!arr.length) return "—";
  const max = Math.max(...arr);
  const qs = quantiles.map(([label, q]) => `${label}=${percentile(arr, q)}`).join(" / ");
  const ths = thresholds.map((t) => `>${t}:${((arr.filter((v) => v > t).length / arr.length) * 100).toFixed(1)}%`).join(" ");
  return `${qs} / max=${max}${ths ? ` (${ths})` : ""}`;
}

function summarize() {
  if (!fs.existsSync(DATA_PATH)) {
    console.error(`Không tìm thấy file dữ liệu: ${DATA_PATH}`);
    process.exit(2);
  }
  const rows = fs.readFileSync(DATA_PATH, "utf8").split(/\r?\n/).filter((l) => l.trim()).map((l) => JSON.parse(l));
  const okRows = rows.filter((r) => r.status === 200);

  const groups = new Map();
  for (const r of okRows) {
    const key = `${r.mode ?? "?"}::${r.kind ?? "?"}`;
    if (!groups.has(key)) groups.set(key, { mode: r.mode ?? "?", kind: r.kind ?? "?", rows: [] });
    groups.get(key).rows.push(r);
  }
  const kindOrder = (k) => (VALID_KINDS.includes(k) ? VALID_KINDS.indexOf(k) : 99);
  const sortedGroups = [...groups.values()].sort((a, b) => a.mode.localeCompare(b.mode) || kindOrder(a.kind) - kindOrder(b.kind) || a.kind.localeCompare(b.kind));

  const nums = (list, field) => list.map((r) => r[field]).filter((v) => typeof v === "number");
  const tableRows = sortedGroups.map(({ mode, kind, rows: list }) => {
    const fb = list.filter((r) => r.fallback === true).length;
    const gStr = fmtStat(nums(list, "gemini_ms"), [["p50", 0.5], ["p90", 0.9], ["p95", 0.95]], [6500, 8000, 10000, 12000]);
    const oStr = fmtStat(nums(list, "omni_ms"), [["p50", 0.5], ["p90", 0.9], ["p95", 0.95]], [5000, 8000, 10000]);
    const cStr = fmtStat(nums(list, "client_ms"), [["p50", 0.5], ["p95", 0.95]]);
    const dStr = fmtStat(nums(list, "decision_ms"), [["p50", 0.5], ["p95", 0.95]], [3000]);
    return `| ${mode} | ${kind} | ${list.length} | ${fb} | ${gStr} | ${oStr} | ${cStr} | ${dStr} |`;
  });

  const timed = rows.filter((r) => !Number.isNaN(Date.parse(r.at))).sort((a, b) => Date.parse(a.at) - Date.parse(b.at));
  const windows = [];
  for (const r of timed) {
    const ts = Date.parse(r.at);
    const last = windows[windows.length - 1];
    if (!last || ts - last.endTs > 15 * 60 * 1000 || r.mode !== last.mode) {
      windows.push({ mode: r.mode ?? "?", startIso: r.at, endIso: r.at, endTs: ts, count: 1 });
    } else {
      last.endIso = r.at;
      last.endTs = ts;
      last.count++;
    }
  }

  const gRows = okRows.filter((r) => r.mode === "G");
  const oRows = okRows.filter((r) => r.mode === "O");
  const gGemini = nums(gRows, "gemini_ms");
  const gClient = nums(gRows, "client_ms");
  const oOmni = nums(oRows, "omni_ms");

  let geminiRecLine = "- **Đề xuất mức chờ Gemini (`GEMINI_CHAT_TIMEOUT_MS`)**: chưa có dữ liệu `gemini_ms` ở mode G.";
  if (gGemini.length) {
    const gP95 = percentile(gGemini, 0.95);
    const recGemini = clamp(ceil500(gP95), 6500, 12000);
    const overPct = ((gGemini.filter((v) => v > recGemini).length / gGemini.length) * 100).toFixed(1);
    const omniBase = oOmni.length ? percentile(oOmni, 0.95) : 5000;
    const overhead = gClient.length ? Math.max(0, percentile(gClient, 0.95) - gP95) : 0;
    const worst = omniBase + recGemini + overhead;
    geminiRecLine = `- **Đề xuất mức chờ Gemini (\`GEMINI_CHAT_TIMEOUT_MS\`)**: **${recGemini} ms** (p95 G=${gP95} ms, vượt mức đề xuất: ${overPct}%; thời gian xấu nhất người dùng chờ: **${worst} ms** = Omni ${omniBase} + Gemini ${recGemini} + phần còn lại ${overhead} ms)`;
  }

  let omniRecLine = "- **Đề xuất mức chờ OmniRoute (`OMNIROUTE_TIMEOUT_MS`)**: chưa có dữ liệu `omni_ms` ở mode O.";
  if (oOmni.length) {
    const oP95 = percentile(oOmni, 0.95);
    const recOmni = clamp(ceil500(oP95), 3000, 10000);
    omniRecLine = `- **Đề xuất mức chờ OmniRoute (\`OMNIROUTE_TIMEOUT_MS\`)**: **${recOmni} ms** (p95 O=${oP95} ms)`;
  }

  const outPath = path.resolve(OUT_FLAG ?? path.join("docs/report", `ai-latency-${vnDay()}.md`));
  const lines = [
    `# Tổng hợp độ trễ AI (${vnDay()})`,
    "",
    `- Nguồn dữ liệu: \`${DATA_PATH}\` (${rows.length} dòng, ${okRows.length} lượt status 200)`,
    "",
    "| Mode | Kind | n | Fallback | gemini_ms | omni_ms | client_ms | decision_ms |",
    "| --- | --- | --- | --- | --- | --- | --- | --- |",
    ...(tableRows.length ? tableRows : ["| — | — | 0 | 0 | — | — | — | — |"]),
    "",
    "## Đề xuất mức chờ",
    geminiRecLine,
    omniRecLine,
    "",
    "## Khung giờ đã đo (UTC+7)",
    ...(windows.length ? windows.map((w) => `- ${vnTime(w.startIso)} – ${vnTime(w.endIso)} (mode ${w.mode}, ${w.count} lượt)`) : ["- (không có)"]),
  ];
  const md = lines.join("\n") + "\n";
  fs.mkdirSync(path.dirname(outPath), { recursive: true });
  fs.writeFileSync(outPath, md, "utf8");
  console.log(md);
  console.log(`Đã xuất báo cáo: ${outPath}`);
}

async function main() {
  if (SUMMARIZE) {
    summarize();
    return;
  }
  await runMeasure();
}

main();
