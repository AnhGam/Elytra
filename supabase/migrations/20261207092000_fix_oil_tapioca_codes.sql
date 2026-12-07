-- Audit H2: sửa mã FCT gắn nhầm ở 20261106090000 rồi tính lại dinh dưỡng món bằng hàm dùng chung.
--   * "Dầu ăn (ngấm khi chiên)" trỏ 12001 "Bánh bích cốt" → 06008 "Dầu cọ" (Bảng TPTP VN 2017; cùng quy ước 'dầu ăn' → Dầu cọ
--     của supabase/scripts/ingredient_parser.js, không gắn dị ứng). 3 món: cá bống chay chiên sả, sườn chiên sả ớt, gà rang muối.
--   * "bột năng" của chè đậu trắng trỏ 02022 "Khoai lang khô" → 02020 "Bột sắn" (như mọi dòng bột năng khác).
-- Số liệu trên 100 g chép từ bảng ingredients (không gõ tay); natri NULL → 0 như submit_recipe.

-- 1. Hàm tính lại dinh dưỡng một món từ recipe_ingredients: logic giống hệt khối UPDATE ở 20261112120000:275-287.
--    Món không có dòng nguyên liệu nào thì giữ nguyên (như khối UPDATE gốc dùng JOIN với bảng tổng).
--    Chỉ dùng trong migration / service_role, app không gọi được.
CREATE OR REPLACE FUNCTION public.recompute_recipe_nutrition(p_recipe_id UUID)
RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
BEGIN
    UPDATE recipes r
       SET total_calories = t.cal, total_protein_g = t.prot, total_fat_g = t.fat, total_carbs_g = t.carbs,
           total_fiber_g = t.fiber, total_sodium_mg = t.sod,
           calories_per_serving = round(t.cal / r.servings, 1), protein_g_per_serving = round(t.prot / r.servings, 1),
           fat_g_per_serving = round(t.fat / r.servings, 1), carbs_g_per_serving = round(t.carbs / r.servings, 1),
           fiber_g_per_serving = round(t.fiber / r.servings, 1), sodium_mg_per_serving = round(t.sod / r.servings, 1),
           updated_at = now()
      FROM (SELECT recipe_id,
                   round(sum(amount_g * consumed_pct / 100 * calories_per_100g / 100), 1) AS cal, round(sum(amount_g * consumed_pct / 100 * protein_per_100g / 100), 1) AS prot,
                   round(sum(amount_g * consumed_pct / 100 * fat_per_100g / 100), 1) AS fat, round(sum(amount_g * consumed_pct / 100 * carbs_per_100g / 100), 1) AS carbs,
                   round(sum(amount_g * consumed_pct / 100 * fiber_per_100g / 100), 1) AS fiber, round(sum(amount_g * consumed_pct / 100 * sodium_mg_per_100g / 100), 1) AS sod
              FROM recipe_ingredients
             WHERE recipe_id = p_recipe_id
             GROUP BY recipe_id) t
     WHERE t.recipe_id = r.id;
END;
$$;
REVOKE EXECUTE ON FUNCTION public.recompute_recipe_nutrition(UUID) FROM PUBLIC, anon, authenticated;

-- 2. Sửa mapping (giới hạn đúng món seed + tên dòng, không đụng món cộng đồng dùng Bánh bích cốt / Khoai lang khô thật)
--    rồi tính lại các món vừa sửa.
DO $$
DECLARE
    v_recipe UUID;
    v_affected UUID[];
BEGIN
    WITH oil AS (
        UPDATE recipe_ingredients ri
           SET ingredient_id = i.id,
               calories_per_100g = i.calories_per_100g, protein_per_100g = i.protein_per_100g,
               fat_per_100g = i.fat_per_100g, carbs_per_100g = i.carbs_per_100g,
               fiber_per_100g = COALESCE(i.fiber_per_100g, 0), sodium_mg_per_100g = COALESCE(i.sodium_mg, 0)
          FROM ingredients i, recipes r, ingredients old
         WHERE i.code = '06008'
           AND old.code = '12001' AND ri.ingredient_id = old.id
           AND ri.recipe_id = r.id
           AND r.slug IN ('cach-lam-ca-bong-chay-chien-sa-gion-gion-cuc-ngon',
                          'cach-lam-suon-chien-sa-ot-ngon-het-y',
                          'ga-rang-muoi-gion-rum-thom-lung-cong-thuc-don-gian-ai-cung-lam-duoc')
           AND ri.ingredient_name_raw ILIKE '%dầu ăn%'
        RETURNING ri.recipe_id
    ), tapioca AS (
        UPDATE recipe_ingredients ri
           SET ingredient_id = i.id,
               calories_per_100g = i.calories_per_100g, protein_per_100g = i.protein_per_100g,
               fat_per_100g = i.fat_per_100g, carbs_per_100g = i.carbs_per_100g,
               fiber_per_100g = COALESCE(i.fiber_per_100g, 0), sodium_mg_per_100g = COALESCE(i.sodium_mg, 0)
          FROM ingredients i, recipes r, ingredients old
         WHERE i.code = '02020'
           AND old.code = '02022' AND ri.ingredient_id = old.id
           AND ri.recipe_id = r.id
           AND r.slug = 'cach-nau-che-dau-trang-deo-thom-ngot-ngao'
           AND ri.ingredient_name_raw ILIKE '%bột năng%'
        RETURNING ri.recipe_id
    )
    SELECT array_agg(DISTINCT recipe_id) INTO v_affected
      FROM (SELECT recipe_id FROM oil UNION ALL SELECT recipe_id FROM tapioca) x;

    -- Gọi hàm ở câu lệnh riêng để thấy dữ liệu vừa sửa
    FOREACH v_recipe IN ARRAY COALESCE(v_affected, '{}') LOOP
        PERFORM recompute_recipe_nutrition(v_recipe);
    END LOOP;
    RAISE NOTICE 'H2: đã sửa và tính lại % món', COALESCE(array_length(v_affected, 1), 0);
END;
$$;
