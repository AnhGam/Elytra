-- Audit M5: mục tiêu dinh dưỡng do app tự tính rồi ghi thẳng vào profiles, server tin luôn
-- (PATCH target_calories = 9999 vẫn lưu được). Sửa: trigger tính lại bằng calculate_nutrition_targets mỗi khi
-- app (authenticated / anon) ghi profiles, số app gửi lên bị ghi đè. Đã kiểm production: 3/3 hồ sơ có thể trạng
-- khớp 100% với hàm SQL (bmi, bmr, tdee, 6 mục tiêu), nên app không đổi số hiển thị.
-- Kèm audit mục Thấp: hàm không kiểm input (chiều cao 0 → chia cho 0, tuổi âm vẫn nhận, goal/activity lạ bị gán ngầm).

-- 1. Kiểm input, khoảng khớp BodyInfoLimits trong app và RANGES của Edge Function calculate-bmr-tdee.
--    Giữ quyền anon: Edge Function (verify_jwt = false) gọi hàm bằng anon key khi chưa đăng nhập; hàm chỉ tính, không đọc bảng.
CREATE OR REPLACE FUNCTION public.calculate_nutrition_targets(
    p_gender VARCHAR,
    p_age INT,
    p_height_cm NUMERIC,
    p_weight_kg NUMERIC,
    p_activity_level VARCHAR,
    p_goal VARCHAR
)
RETURNS JSONB LANGUAGE plpgsql IMMUTABLE SET search_path = public AS $$
DECLARE
    v_bmi NUMERIC; v_bmi_class TEXT; v_bmr NUMERIC; v_factor NUMERIC; v_tdee NUMERIC; v_target_calories NUMERIC;
    v_protein_factor NUMERIC; v_protein_g NUMERIC; v_protein_kcal NUMERIC; v_fat_kcal NUMERIC; v_fat_g NUMERIC;
    v_carbs_kcal NUMERIC; v_carbs_g NUMERIC; v_fiber_g NUMERIC; v_water_ml NUMERIC;
BEGIN
    IF LOWER(p_gender) IS NULL OR LOWER(p_gender) NOT IN ('male', 'female', 'other') THEN
        RAISE EXCEPTION 'VALIDATION_ERROR' USING HINT = 'gender';
    END IF;
    IF p_age IS NULL OR p_age NOT BETWEEN 18 AND 100 THEN
        RAISE EXCEPTION 'VALIDATION_ERROR' USING HINT = 'age';
    END IF;
    IF p_height_cm IS NULL OR p_height_cm NOT BETWEEN 50 AND 250 THEN
        RAISE EXCEPTION 'VALIDATION_ERROR' USING HINT = 'height_cm';
    END IF;
    IF p_weight_kg IS NULL OR p_weight_kg NOT BETWEEN 20 AND 300 THEN
        RAISE EXCEPTION 'VALIDATION_ERROR' USING HINT = 'weight_kg';
    END IF;
    IF LOWER(p_activity_level) IS NULL OR LOWER(p_activity_level) NOT IN ('sedentary', 'light', 'moderate', 'active', 'very_active') THEN
        RAISE EXCEPTION 'VALIDATION_ERROR' USING HINT = 'activity_level';
    END IF;
    IF LOWER(p_goal) IS NULL OR LOWER(p_goal) NOT IN ('lose_weight', 'maintain', 'gain_weight') THEN
        RAISE EXCEPTION 'VALIDATION_ERROR' USING HINT = 'goal';
    END IF;

    v_bmi := ROUND(p_weight_kg / ((p_height_cm / 100.0) * (p_height_cm / 100.0)), 1);
    IF v_bmi < 18.5 THEN v_bmi_class := 'Thiếu cân';
    ELSIF v_bmi < 23.0 THEN v_bmi_class := 'Bình thường';
    ELSIF v_bmi < 25.0 THEN v_bmi_class := 'Tiền béo phì (Thừa cân)';
    ELSE v_bmi_class := 'Béo phì';
    END IF;

    IF LOWER(p_gender) = 'female' THEN
        v_bmr := ROUND((10.0 * p_weight_kg) + (6.25 * p_height_cm) - (5.0 * p_age) - 161.0, 1);
    ELSE
        v_bmr := ROUND((10.0 * p_weight_kg) + (6.25 * p_height_cm) - (5.0 * p_age) + 5.0, 1);
    END IF;

    CASE LOWER(p_activity_level)
        WHEN 'sedentary' THEN v_factor := 1.200;
        WHEN 'light' THEN v_factor := 1.375;
        WHEN 'moderate' THEN v_factor := 1.550;
        WHEN 'active' THEN v_factor := 1.725;
        ELSE v_factor := 1.900; -- very_active (đã kiểm ở trên)
    END CASE;
    v_tdee := ROUND(v_bmr * v_factor, 1);

    CASE LOWER(p_goal)
        WHEN 'lose_weight' THEN v_target_calories := v_tdee - 500.0;
        WHEN 'gain_weight' THEN v_target_calories := v_tdee + 400.0;
        ELSE v_target_calories := v_tdee;
    END CASE;
    -- Sàn an toàn chuyển hóa cho mọi mục tiêu
    IF LOWER(p_gender) = 'female' AND v_target_calories < 1200.0 THEN
        v_target_calories := 1200.0;
    ELSIF LOWER(p_gender) != 'female' AND v_target_calories < 1500.0 THEN
        v_target_calories := 1500.0;
    END IF;

    CASE LOWER(p_goal)
        WHEN 'lose_weight' THEN v_protein_factor := 2.0;
        WHEN 'gain_weight' THEN v_protein_factor := 1.8;
        ELSE v_protein_factor := 1.6;
    END CASE;
    v_protein_g := ROUND(p_weight_kg * v_protein_factor, 1);
    v_protein_kcal := v_protein_g * 4.0;
    v_fat_kcal := v_target_calories * 0.25;
    v_fat_g := ROUND(v_fat_kcal / 9.0, 1);
    v_carbs_kcal := GREATEST(v_target_calories - v_protein_kcal - v_fat_kcal, 0);
    v_carbs_g := ROUND(v_carbs_kcal / 4.0, 1);
    v_fiber_g := GREATEST(ROUND((v_target_calories / 1000.0) * 14.0, 1), 25.0);
    v_water_ml := ROUND(p_weight_kg * 35.0, 0);

    RETURN jsonb_build_object(
        'bmi', v_bmi, 'bmi_classification', v_bmi_class, 'bmr', v_bmr, 'tdee', v_tdee,
        'target_calories', v_target_calories, 'calorie_difference', v_target_calories - v_tdee,
        'protein_g', v_protein_g, 'fat_g', v_fat_g, 'carbs_g', v_carbs_g, 'fiber_g', v_fiber_g, 'water_ml', v_water_ml,
        'macro_percentages', jsonb_build_object(
            'protein_pct', ROUND((v_protein_kcal / v_target_calories) * 100.0, 1),
            'fat_pct', ROUND((v_fat_kcal / v_target_calories) * 100.0, 1),
            'carbs_pct', ROUND((v_carbs_kcal / v_target_calories) * 100.0, 1)));
END;
$$;

-- 2. Tuổi 18–100 như app và Edge Function (trước đây DB nhận 10–100, profile 10–17 tuổi không lưu lại được ở EditBody).
--    Đã kiểm production: không dòng nào ngoài 18–100.
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_age_range;
ALTER TABLE public.profiles ADD CONSTRAINT profiles_age_range CHECK (age IS NULL OR age BETWEEN 18 AND 100);

-- 3. Trigger: app ghi profiles (authenticated / anon) thì server tự tính mục tiêu, bỏ số app gửi.
--    Đủ 6 trường thể trạng → tính lại; thiếu → xóa mục tiêu (app coi "đã khai báo" = target_calories != null).
--    service_role / postgres (migration, Edge Function dùng service key, test) được tin, không ghi đè.
--    Kích thước cột NUMERIC(5,1) đã làm tròn cân nặng/chiều cao tới 0,1 trước khi trigger chạy, khớp NutritionCalculator.
CREATE OR REPLACE FUNCTION public.profiles_compute_targets()
RETURNS TRIGGER
LANGUAGE plpgsql SET search_path = public
AS $$
DECLARE
    r JSONB;
BEGIN
    IF current_user NOT IN ('authenticated', 'anon') THEN
        RETURN NEW;
    END IF;
    IF NEW.gender IS NULL OR NEW.age IS NULL OR NEW.height_cm IS NULL OR NEW.weight_kg IS NULL
       OR NEW.activity_level IS NULL OR NEW.goal IS NULL THEN
        NEW.bmi := NULL; NEW.bmr := NULL; NEW.tdee := NULL; NEW.target_calories := NULL;
        NEW.target_protein_g := NULL; NEW.target_fat_g := NULL; NEW.target_carbs_g := NULL;
        NEW.target_fiber_g := NULL; NEW.target_water_ml := NULL;
        RETURN NEW;
    END IF;
    r := calculate_nutrition_targets(NEW.gender, NEW.age, NEW.height_cm, NEW.weight_kg, NEW.activity_level, NEW.goal);
    NEW.bmi := (r->>'bmi')::numeric;
    NEW.bmr := (r->>'bmr')::numeric;
    NEW.tdee := (r->>'tdee')::numeric;
    NEW.target_calories := (r->>'target_calories')::numeric;
    NEW.target_protein_g := (r->>'protein_g')::numeric;
    NEW.target_fat_g := (r->>'fat_g')::numeric;
    NEW.target_carbs_g := (r->>'carbs_g')::numeric;
    NEW.target_fiber_g := (r->>'fiber_g')::numeric;
    NEW.target_water_ml := (r->>'water_ml')::numeric;
    RETURN NEW;
END;
$$;
REVOKE EXECUTE ON FUNCTION public.profiles_compute_targets() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_profiles_compute_targets ON public.profiles;
CREATE TRIGGER trg_profiles_compute_targets BEFORE INSERT OR UPDATE ON public.profiles
    FOR EACH ROW EXECUTE FUNCTION public.profiles_compute_targets();
