-- Audit M2: admin sửa dị ứng của nguyên liệu (admin_save_ingredient xóa rồi chèn lại ingredient_allergens)
-- nhưng recipe_allergens của các món đang dùng nguyên liệu đó không đổi → món vẫn hiện với người dị ứng.
-- Sửa bằng trigger trên ingredient_allergens (bắt cả admin_save_ingredient lẫn mọi đường ghi khác), không sửa hàm admin.
--   * Thêm dị ứng: thêm vào mọi món dùng nguyên liệu, via_condiment theo quy tắc của submit_recipe
--     (chỉ đến từ gia vị chế biến sẵn, nhóm FCT 13, thì true; có nguồn khác thì false).
--   * Bỏ dị ứng: chỉ tính lại món cộng đồng (created_by NOT NULL), vì dị ứng của món này chỉ kế thừa từ nguyên liệu.
--     Món seed còn dị ứng gắn theo từ khóa trong tên nguyên liệu (20261026150000), không phân biệt được nguồn,
--     nên giữ lại. shortcut: món seed có thể còn cảnh báo dư sau khi admin bỏ dị ứng, cần chính xác thì lưu nguồn của từng dòng.

CREATE OR REPLACE FUNCTION public.sync_recipe_allergens_from_ingredient()
RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO recipe_allergens (recipe_id, allergen_id, via_condiment)
        SELECT x.recipe_id, NEW.allergen_id, bool_and(i.code LIKE '13%')
          FROM recipe_ingredients x
          JOIN ingredients i ON i.id = x.ingredient_id
          JOIN ingredient_allergens ia ON ia.ingredient_id = x.ingredient_id AND ia.allergen_id = NEW.allergen_id
         WHERE x.recipe_id IN (SELECT recipe_id FROM recipe_ingredients WHERE ingredient_id = NEW.ingredient_id)
         GROUP BY x.recipe_id
        ON CONFLICT (recipe_id, allergen_id) DO UPDATE
           SET via_condiment = recipe_allergens.via_condiment AND EXCLUDED.via_condiment;
        RETURN NEW;
    END IF;

    -- DELETE: món cộng đồng dùng nguyên liệu này → tính lại đúng dòng dị ứng vừa bỏ
    DELETE FROM recipe_allergens ra
     USING recipes r
     WHERE ra.recipe_id = r.id AND r.created_by IS NOT NULL AND ra.allergen_id = OLD.allergen_id
       AND r.id IN (SELECT recipe_id FROM recipe_ingredients WHERE ingredient_id = OLD.ingredient_id);
    INSERT INTO recipe_allergens (recipe_id, allergen_id, via_condiment)
    SELECT x.recipe_id, ia.allergen_id, bool_and(i.code LIKE '13%')
      FROM recipe_ingredients x
      JOIN recipes r ON r.id = x.recipe_id AND r.created_by IS NOT NULL
      JOIN ingredients i ON i.id = x.ingredient_id
      JOIN ingredient_allergens ia ON ia.ingredient_id = x.ingredient_id AND ia.allergen_id = OLD.allergen_id
     WHERE x.recipe_id IN (SELECT recipe_id FROM recipe_ingredients WHERE ingredient_id = OLD.ingredient_id)
     GROUP BY x.recipe_id, ia.allergen_id
    ON CONFLICT (recipe_id, allergen_id) DO NOTHING;
    RETURN OLD;
END;
$$;
REVOKE EXECUTE ON FUNCTION public.sync_recipe_allergens_from_ingredient() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_ingredient_allergens_sync_recipes ON public.ingredient_allergens;
CREATE TRIGGER trg_ingredient_allergens_sync_recipes AFTER INSERT OR DELETE ON public.ingredient_allergens
    FOR EACH ROW EXECUTE FUNCTION public.sync_recipe_allergens_from_ingredient();
