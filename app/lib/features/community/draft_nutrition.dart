// Ước tính dinh dưỡng mỗi phần của nháp, làm tròn giống RPC submit_recipe.
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/meal_logs/meal_log_models.dart';

double _r1(double v) => (v * 10).roundToDouble() / 10;

/// Khối lượng gam: ml nhân tỷ trọng (mặc định 1).
double gramsOf(DraftIngredient i) =>
    i.unit == IngredientUnit.ml ? i.amount * (i.densityGPerMl ?? 1) : i.amount;

/// Tổng (phần ăn được = 100 %) làm tròn 1 chữ số, chia số phần rồi làm tròn lại.
Macros draftPerServing(List<DraftIngredient> list, int servings) {
  var kcal = 0.0, p = 0.0, c = 0.0, f = 0.0;
  for (final i in list) {
    final g = gramsOf(i) / 100;
    kcal += g * i.per100.kcal;
    p += g * i.per100.proteinG;
    c += g * i.per100.carbsG;
    f += g * i.per100.fatG;
  }
  final n = servings < 1 ? 1 : servings;
  double per(double v) => _r1(_r1(v) / n);
  return Macros(kcal: per(kcal), proteinG: per(p), carbsG: per(c), fatG: per(f));
}
