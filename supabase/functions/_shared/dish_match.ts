// Tìm món theo tên trong câu người dùng gõ; so khớp sau khi bỏ dấu.
// Thuần TypeScript, không import Deno để test được bằng Node (supabase/scripts/test_recommend_ai_unit.mjs).

export type DishRef = { id: string; title: string };

// Bỏ dấu, đ→d, chữ thường, mọi ký tự không phải chữ/số thành 1 khoảng trắng
export function normVi(s: string): string {
  return s.normalize("NFD").replace(/\p{Mn}/gu, "").replace(/đ/g, "d").replace(/Đ/g, "D")
    .toLowerCase().replace(/[^a-z0-9]+/g, " ").trim();
}

// Tên món dài nhất (theo normVi) nằm trọn trong câu, nguyên từ. Không có → null.
export function matchDishTitle(message: string, dishes: DishRef[]): DishRef | null {
  const m = ` ${normVi(message)} `;
  let best: DishRef | null = null;
  let bestLen = 0;
  for (const d of dishes) {
    const t = normVi(d.title);
    if (t && t.length > bestLen && m.includes(` ${t} `)) {
      best = d;
      bestLen = t.length;
    }
  }
  return best;
}

// Tên món bị phủ định trong câu ("không muốn ăn X", "trừ X", "chán X"): xét 4 từ ngay trước tên món
const NEGATIONS = new Set(["khong", "ko", "k", "chang", "dung", "tru", "chan", "ghet", "khoi", "bo"]);
export function isNegated(message: string, title: string): boolean {
  const m = normVi(message), t = normVi(title);
  const at = ` ${m} `.indexOf(` ${t} `);
  if (at < 0) return false;
  return m.slice(0, at).split(" ").filter(Boolean).slice(-4).some((w) => NEGATIONS.has(w));
}

// Từ thường (đã bỏ dấu) không phải tên món
export const DISH_STOPWORDS = new Set([
  "cach", "lam", "nau", "che", "bien", "mon", "cho", "toi", "minh", "tui", "em", "anh", "chi", "ban", "di", "nhe", "nha", "voi", "a", "ah", "oi", "the", "nao", "nhu", "ra", "sao", "gi", "j",
  "duoc", "dc", "khong", "ko", "k", "vay", "ha", "bao", "nhieu", "calo", "kcal", "dinh", "duong", "protein", "dam", "beo", "chat", "xo", "co", "la", "cua", "huong", "dan", "tiet", "cong", "thuc",
  "an", "muon", "hoi", "xin", "giup", "can", "biet", "mat", "lau", "phut", "gio", "nguyen", "lieu", "buoc", "hop", "kieng", "tot", "suc", "khoe", "ung", "gay", "nguoi",
  "nay", "do", "day", "kia", "ay", "vua", "roi", "tren", "dau", "tien", "so", "thu", "hay", "va", "hoac", "nhung", "gom", "cung", "lai", "nua", "thi",
]);

// Phần còn lại của câu sau khi bỏ từ thường = cụm tên món người dùng gõ (giữ chữ có dấu, chữ thường).
// Không còn từ nào → null. Tối đa 6 từ đầu.
export function dishPhrase(message: string): string | null {
  const words = message.toLowerCase().split(/[^\p{L}\p{N}]+/u).filter(Boolean)
    .filter((w) => {
      const n = normVi(w);
      return n !== "" && !DISH_STOPWORDS.has(n);
    });
  return words.length ? words.slice(0, 6).join(" ") : null;
}

// Món gần giống cụm tên: tỉ lệ từ của cụm có trong tên món ≥ 0,6. Xếp tỉ lệ giảm dần, rồi tên ngắn trước. Tối đa n món.
export function similarTitles(phrase: string, dishes: DishRef[], n = 3): DishRef[] {
  const p = new Set(normVi(phrase).split(" ").filter(Boolean));
  if (!p.size) return [];
  const scored: { dish: DishRef; score: number; len: number }[] = [];
  for (const d of dishes) {
    const t = new Set(normVi(d.title).split(" ").filter(Boolean));
    let inter = 0;
    for (const w of p) if (t.has(w)) inter++;
    const score = inter / p.size;
    if (score >= 0.6) scored.push({ dish: d, score, len: d.title.length });
  }
  scored.sort((a, b) => b.score - a.score || a.len - b.len);
  return scored.slice(0, n).map((x) => x.dish);
}

// Có báo "chưa có công thức" không. Không có cụm tên món → không bao giờ báo. Cụm ≥ 2 từ khớp gần tên món có thật
// ("gà kho") → báo kèm món gần giống, kể cả khi mô hình nói không. Còn lại: tin mô hình (≥ 0,5); mô hình lỗi (null) → cụm ≥ 2 từ.
export function shouldReportNotFound(phrase: string | null, namesDish: number | null, similarCount = 0): boolean {
  if (phrase === null) return false;
  const words = phrase.split(" ").length;
  if (words >= 2 && similarCount > 0) return true;
  if (namesDish !== null) return namesDish >= 0.5;
  return words >= 2;
}

// "món thứ 2", "món số 3", "món thứ hai", "món đầu tiên" → chỉ số 0..2; không có → null
export function ordinalIndex(message: string): number | null {
  const m = normVi(message);
  if (/\bmon dau tien\b/.test(m)) return 0;
  const hit = m.match(/\bmon (?:thu|so) (1|2|3|nhat|mot|hai|ba)\b/);
  if (!hit) return null;
  const map: Record<string, number> = { "1": 0, nhat: 0, mot: 0, "2": 1, hai: 1, "3": 2, ba: 2 };
  return map[hit[1]] ?? null;
}
