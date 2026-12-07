-- Audit M1: consume_ai_quota() cấp cho authenticated nên user gọi thẳng /rest/v1/rpc/consume_ai_quota được
-- → vài chục tài khoản đốt hết trần chung 600 lượt/giờ, tắt AI của cả app.
-- Sửa: chỉ service_role gọi được; Edge Function recommend-ai truyền user.id lấy từ getUser() (JWT đã xác thực).
-- Logic giữ nguyên bản 20261123110000_ai_global_cap.sql: 30 lượt/giờ/user, trần chung 600/giờ, khóa theo user.

DROP FUNCTION IF EXISTS public.consume_ai_quota();

CREATE FUNCTION public.consume_ai_quota(p_user_id UUID)
RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
    v_limit CONSTANT INT := 30;
    v_global_limit CONSTANT INT := 600;
    v_window CONSTANT INTERVAL := interval '1 hour';
    v_count INT;
    v_global INT;
    v_oldest TIMESTAMPTZ;
BEGIN
    IF p_user_id IS NULL THEN
        RAISE EXCEPTION 'UNAUTHORIZED';
    END IF;

    PERFORM pg_advisory_xact_lock(hashtext('ai_quota:' || p_user_id::text));

    DELETE FROM ai_usage WHERE user_id = p_user_id AND created_at < now() - interval '1 day';

    SELECT count(*)::int INTO v_count FROM ai_usage WHERE user_id = p_user_id AND created_at > now() - v_window;
    IF v_count >= v_limit THEN
        SELECT MIN(created_at) INTO v_oldest FROM ai_usage WHERE user_id = p_user_id AND created_at > now() - v_window;
        RETURN jsonb_build_object('allowed', false, 'ai_enabled', false, 'remaining', 0,
            'retry_after_seconds', GREATEST(1, CEIL(EXTRACT(EPOCH FROM (v_oldest + v_window - now())))::INT));
    END IF;

    -- shortcut: đếm trần chung không khóa toàn cục, nhiều request cùng lúc có thể vượt 600 vài lượt; cần chính xác thì khóa chung
    SELECT count(*)::int INTO v_global FROM ai_usage WHERE created_at > now() - v_window;
    IF v_global >= v_global_limit THEN
        RETURN jsonb_build_object('allowed', true, 'ai_enabled', false, 'remaining', v_limit - v_count, 'retry_after_seconds', 0);
    END IF;

    INSERT INTO ai_usage (user_id) VALUES (p_user_id);
    RETURN jsonb_build_object('allowed', true, 'ai_enabled', true, 'remaining', v_limit - v_count - 1, 'retry_after_seconds', 0);
END;
$$;

REVOKE EXECUTE ON FUNCTION public.consume_ai_quota(UUID) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.consume_ai_quota(UUID) TO service_role;
