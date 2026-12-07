// Đọc kết quả RPC consume_ai_quota thành quyết định cho Edge Function (tách riêng để unit test không cần DB).
// Fail-closed: kiểm hạn mức lỗi (DB lỗi, ném lỗi, dữ liệu lạ) → KHÔNG gọi Gemini, trả lời bằng engine (thứ tự SQL + câu mẫu).

export type QuotaDecision =
  | { kind: "ok" }                                   // được gọi Gemini, đã trừ 1 lượt
  | { kind: "limited"; retryAfterSeconds: number }   // user vượt 30 lượt/giờ → 429
  | { kind: "busy"; reason: "global_cap" | "quota_error" }; // không gọi Gemini, dùng engine

type RpcResult = { data: unknown; error: unknown };

export async function checkAiQuota(callRpc: () => PromiseLike<RpcResult>): Promise<QuotaDecision> {
  let res: RpcResult;
  try {
    res = await callRpc();
  } catch (e) {
    console.error("Không kiểm được hạn mức AI, dùng engine:", e);
    return { kind: "busy", reason: "quota_error" };
  }
  const q = res.data as { allowed?: unknown; ai_enabled?: unknown; retry_after_seconds?: unknown } | null;
  if (res.error || !q || typeof q !== "object" || typeof q.allowed !== "boolean") {
    console.error("Không kiểm được hạn mức AI, dùng engine:", res.error ?? q);
    return { kind: "busy", reason: "quota_error" };
  }
  if (q.allowed === false) {
    return { kind: "limited", retryAfterSeconds: Number(q.retry_after_seconds) || 60 };
  }
  if (q.ai_enabled !== true) return { kind: "busy", reason: "global_cap" };
  return { kind: "ok" };
}
