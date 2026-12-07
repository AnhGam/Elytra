import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/admin/ingredient_rules.dart';
import 'package:flutter_test/flutter_test.dart';

const okForm = IngredientForm(
  nameVi: 'Đậu phụ',
  categoryId: 3,
  kcal: 100,
  proteinG: 10,
  fatG: 5,
  carbsG: 5,
  sodiumMg: 10,
);

void main() {
  test('G1 nguyên liệu: tổng macro 100 / 100,1, nhóm 15', () {
    expect(validateIngredientForm(okForm), isEmpty);
    expect(validateIngredientForm(okForm.copyWith(proteinG: 40, fatG: 20, carbsG: 30, fiberG: 10)),
        isNot(contains('macros')));
    expect(validateIngredientForm(okForm.copyWith(proteinG: 40, fatG: 20, carbsG: 30, fiberG: 10.1)),
        contains('macros'));
    expect(validateIngredientForm(okForm.copyWith(categoryId: 15)), contains('category_id'));
    expect(validateIngredientForm(okForm.copyWith(densityGPerMl: 0.09)), contains('density'));
    expect(validateIngredientForm(okForm.copyWith(densityGPerMl: 3.1)), contains('density'));
    expect(validateIngredientForm(okForm.copyWith(kcal: 901)), contains('calories'));
    expect(validateIngredientForm(okForm.copyWith(nameVi: 'a')), contains('name_vi'));
    expect(validateIngredientForm(const IngredientForm()).keys,
        containsAll(['name_vi', 'category_id', 'calories', 'sodium_mg']));
    expect(validateIngredientForm(okForm.copyWith(ediblePct: 0)), contains('edible_portion_pct'));
    expect(validateIngredientForm(okForm.copyWith(sodiumMg: 40001)), contains('sodium_mg'));
    expect(macroSum(okForm), 20);
  });
}
