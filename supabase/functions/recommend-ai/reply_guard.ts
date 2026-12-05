// Kiểm và chỉnh câu AI viết trước khi trả app: chỉ sửa định dạng, chèn câu bắt buộc lấy từ dữ liệu; sai số liệu thì người gọi dùng câu mẫu.
import { normVi } from "../_shared/dish_match.ts";

// Đưa Markdown về đúng kiểu app hiển thị: gạch đầu dòng "• " ở đầu dòng, chỉ in đậm "**".
export function normalizeMarkdown(text: string): string {
  return text
    .replace(/^[ \t]*#{1,6}[ \t]+(.+)$/gm, (_, h) => `**${h.trim()}**`)
    .replace(/^[ \t]*[-*][ \t]+/gm, "• ")
    .replace(/([^\n])[ \t]+•[ \t]+/g, "$1\n• ")
    .replace(/__([^_\n]+?)__/g, "**$1**")
    .replace(/(^|[^*])\*(?!\*)([^*\n]+?)\*(?!\*)/g, "$1**$2**")
    .replace(/\n{3,}/g, "\n\n")
    .trim();
}

// Số thập phân kiểu Anh → kiểu Việt (195.9 → 195,9); bỏ qua link; không đụng số có 3 chữ số sau dấu chấm (1.000 là phân cách nghìn)
export function viDecimals(text: string): string {
  return text
    .split(/(https?:\/\/\S+)/)
    .map((part, i) => (i % 2 === 1 ? part : part.replace(/(\d)\.(\d{1,2})(?!\d)/g, "$1,$2")))
    .join("");
}

// Các số đứng trước "kcal" (đọc được cả 1.234,5 / 1234.5 / 1,234.5 đều về số)
export function kcalNumbers(text: string): number[] {
  const out: number[] = [];
  for (const m of text.matchAll(/(\d[\d.,]*)\s*kcal/gi)) {
    let s = m[1].replace(/[.,]+$/, "");
    const lastDot = s.lastIndexOf(".");
    const lastComma = s.lastIndexOf(",");
    if (lastDot !== -1 && lastComma !== -1) {
      s = lastDot > lastComma ? s.replace(/,/g, "") : s.replace(/\./g, "").replace(",", ".");
    } else if (lastComma !== -1) {
      s = s.replace(",", ".");
    } else if (lastDot !== -1 && /^\d{3}$/.test(s.slice(lastDot + 1))) {
      s = s.replace(/\./g, "");
    }
    const n = Number(s);
    if (Number.isFinite(n)) out.push(n);
  }
  return out;
}

// true khi mọi số trước "kcal" nằm trong allowed (sai số ±tol). Không có số nào → true.
export function kcalNumbersValid(text: string, allowed: number[], tol = 1): boolean {
  return kcalNumbers(text).every((n) => allowed.some((a) => Math.abs(n - a) <= tol));
}

// Tên trong names không xuất hiện trong text (so bằng normVi, nguyên từ)
export function missingNames(text: string, names: string[]): string[] {
  const t = ` ${normVi(text)} `;
  return names.filter((name) => {
    const n = normVi(name);
    return n !== "" && !t.includes(` ${n} `);
  });
}

// Có ý "đã đổi": chứa từ "đổi" hoặc "thay". So có dấu: bỏ dấu thì "đói", "thấy" cũng thành "doi", "thay"
export function mentionsSwap(text: string): boolean {
  return /(^|[^\p{L}])(đổi|thay)(?=$|[^\p{L}])/u.test(text.toLowerCase());
}

export const BUDGET_NOTE_KEYWORDS: Record<string, string[]> = { low: ["nhe"], capped: ["vua phai", "khong don"] };
