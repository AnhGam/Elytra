// Luật kiểm tra form nguyên liệu của admin; khoá lỗi theo hint của API (api-contract 7.3).
import 'package:elytra/features/admin/admin_models.dart';

/// Tổng đạm + béo + bột + xơ trên 100 g (null tính 0).
double macroSum(IngredientForm f) =>
    (f.proteinG ?? 0) + (f.fatG ?? 0) + (f.carbsG ?? 0) + f.fiberG;

Map<String, String> validateIngredientForm(IngredientForm f) {
  final e = <String, String>{};
  final name = f.nameVi.trim().length;
  if (name < 2 || name > 150) e['name_vi'] = 'Tên từ 2 đến 150 ký tự';
  if (f.categoryId == null || f.categoryId == 15) e['category_id'] = 'Chọn nhóm nguyên liệu';

  void range(String key, double? v, double min, double max, String msg) {
    if (v == null || v < min || v > max) e[key] = msg;
  }

  range('calories', f.kcal, 0, 900, 'Từ 0 đến 900 kcal');
  range('protein', f.proteinG, 0, 100, 'Từ 0 đến 100 g');
  range('fat', f.fatG, 0, 100, 'Từ 0 đến 100 g');
  range('carbs', f.carbsG, 0, 100, 'Từ 0 đến 100 g');
  range('fiber', f.fiberG, 0, 100, 'Từ 0 đến 100 g');
  range('sodium_mg', f.sodiumMg, 0, 40000, 'Từ 0 đến 40.000 mg');
  range('edible_portion_pct', f.ediblePct, 1, 100, 'Từ 1 đến 100 %');
  range('density', f.densityGPerMl, 0.1, 3, 'Từ 0,1 đến 3 g/ml');
  if (macroSum(f) > 100 + 1e-9) e['macros'] = 'Tổng đạm, béo, bột, xơ vượt 100 g';
  return e;
}
