import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/draft_nutrition.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/community_fixtures.dart';

void main() {
  test('N1 ml × tỷ trọng; không có tỷ trọng thì 1', () {
    expect(gramsOf(di('a', 200, IngredientUnit.ml, density: 0.92)), closeTo(184, 1e-9));
    expect(gramsOf(di('a', 200, IngredientUnit.ml)), 200);
    expect(gramsOf(di('a', 200, IngredientUnit.g, density: 0.5)), 200);
  });
  test('N2 mỗi phần làm tròn như DB', () {
    // 150 g (100 kcal/100 g) + 200 ml × 1,03 (50 kcal/100 g) = 150 + 103 = 253 kcal; 2 phần → 126,5
    final m = draftPerServing([
      di('a', 150, IngredientUnit.g),
      di('b', 200, IngredientUnit.ml, density: 1.03, kcal: 50),
    ], 2);
    expect(m.kcal, 126.5);
    expect(m.proteinG, closeTo((15 + 20.6) / 2, 0.06));
    expect(draftPerServing(const [], 2).kcal, 0);
  });
}
