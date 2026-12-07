-- Q1 (07/12/2026): app tính trước khi đăng nhập bằng Dart (NutritionCalculator), không gọi hàm này.
-- Thu quyền anon; Edge Function calculate-bmr-tdee bắt buộc đăng nhập. Trigger tính lại profiles chạy bằng quyền owner nên không ảnh hưởng.
REVOKE EXECUTE ON FUNCTION public.calculate_nutrition_targets(VARCHAR, INT, NUMERIC, NUMERIC, VARCHAR, VARCHAR) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.calculate_nutrition_targets(VARCHAR, INT, NUMERIC, NUMERIC, VARCHAR, VARCHAR) TO authenticated;
