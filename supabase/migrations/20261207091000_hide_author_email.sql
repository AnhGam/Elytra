-- Audit H1: không bao giờ để lộ email người đóng góp.
-- Trước đây handle_new_user lưu full_name = email khi metadata không có tên, rồi list_community_recipes (anon gọi được)
-- và admin_list_pending_recipes trả full_name làm tên tác giả → lộ email.

-- 1. Tên hiển thị an toàn: trống hoặc có dạng email (chứa @) → "Người dùng Elytra".
--    Chặn cả trường hợp user tự sửa full_name thành email qua bảng profiles.
CREATE OR REPLACE FUNCTION public.safe_author_name(p_full_name TEXT)
RETURNS TEXT
LANGUAGE sql IMMUTABLE SET search_path = public
AS $$
    SELECT CASE
        WHEN NULLIF(btrim(p_full_name), '') IS NULL OR p_full_name LIKE '%@%' THEN 'Người dùng Elytra'
        ELSE btrim(p_full_name)
    END;
$$;
-- Chỉ dùng nội bộ trong các RPC SECURITY DEFINER bên dưới
REVOKE EXECUTE ON FUNCTION public.safe_author_name(TEXT) FROM PUBLIC, anon, authenticated;

-- 2. Trigger tạo profile: không lấy email làm tên. Metadata không có tên (hoặc tên dạng email) → NULL.
--    CREATE OR REPLACE xóa SET search_path cũ (đặt bằng ALTER ở 20261026085000) nên ghi lại ở đây; quyền EXECUTE giữ nguyên.
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
    v_name TEXT := NULLIF(btrim(NEW.raw_user_meta_data->>'full_name'), '');
BEGIN
    IF v_name LIKE '%@%' THEN
        v_name := NULL;
    END IF;
    INSERT INTO public.profiles (id, full_name)
    VALUES (NEW.id, v_name)
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$$;

-- 3. Làm sạch dữ liệu cũ: tên đang là email → NULL (app sẽ hiện "Người dùng Elytra" / chào theo mặc định)
UPDATE public.profiles SET full_name = NULL WHERE full_name LIKE '%@%';

-- 4. Hai RPC trả tên tác giả: dùng safe_author_name. Giữ nguyên chữ ký nên quyền EXECUTE cũ giữ nguyên.
CREATE OR REPLACE FUNCTION public.list_community_recipes(p_page INT DEFAULT 1, p_page_size INT DEFAULT 20)
RETURNS TABLE (
    id UUID, title VARCHAR, slug VARCHAR, image_url TEXT, category VARCHAR, servings INT,
    prep_time_minutes INT, cook_time_minutes INT, difficulty VARCHAR,
    calories_per_serving NUMERIC, protein_g_per_serving NUMERIC, fat_g_per_serving NUMERIC, carbs_g_per_serving NUMERIC,
    author_name TEXT, submitted_at TIMESTAMPTZ, total_count BIGINT
)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public
AS $$
#variable_conflict use_column
DECLARE
    v_limit INT := LEAST(GREATEST(COALESCE(p_page_size, 20), 1), 100);
BEGIN
    RETURN QUERY
    SELECT r.id, r.title, r.slug, r.image_url, r.category, r.servings, r.prep_time_minutes, r.cook_time_minutes, r.difficulty,
           r.calories_per_serving, r.protein_g_per_serving, r.fat_g_per_serving, r.carbs_g_per_serving,
           safe_author_name(p.full_name), r.submitted_at,
           COUNT(*) OVER()
      FROM recipes r
      LEFT JOIN profiles p ON p.id = r.created_by
     WHERE r.status = 'approved' AND r.created_by IS NOT NULL
     ORDER BY r.reviewed_at DESC NULLS LAST, r.id
     LIMIT v_limit OFFSET GREATEST((COALESCE(p_page, 1) - 1) * v_limit, 0);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_list_pending_recipes(p_page INT DEFAULT 1, p_page_size INT DEFAULT 20)
RETURNS TABLE (
    id UUID, title VARCHAR, category VARCHAR, servings INT, image_url TEXT,
    calories_per_serving NUMERIC, protein_g_per_serving NUMERIC, fat_g_per_serving NUMERIC, carbs_g_per_serving NUMERIC,
    author_id UUID, author_name TEXT, submitted_at TIMESTAMPTZ, reject_reason TEXT, ai_review JSONB, total_count BIGINT
)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public
AS $$
#variable_conflict use_column
DECLARE
    v_limit INT := LEAST(GREATEST(COALESCE(p_page_size, 20), 1), 100);
BEGIN
    IF NOT is_admin() THEN
        RAISE EXCEPTION 'FORBIDDEN';
    END IF;
    RETURN QUERY
    SELECT r.id, r.title, r.category, r.servings, r.image_url,
           r.calories_per_serving, r.protein_g_per_serving, r.fat_g_per_serving, r.carbs_g_per_serving,
           r.created_by, safe_author_name(p.full_name), r.submitted_at, r.reject_reason, r.ai_review,
           COUNT(*) OVER()
      FROM recipes r
      LEFT JOIN profiles p ON p.id = r.created_by
     WHERE r.status = 'pending'
     ORDER BY r.submitted_at ASC NULLS LAST, r.id
     LIMIT v_limit OFFSET GREATEST((COALESCE(p_page, 1) - 1) * v_limit, 0);
END;
$$;
