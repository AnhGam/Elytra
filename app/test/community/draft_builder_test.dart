import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/draft_builder.dart';
import 'package:elytra/features/meal_logs/meal_log_models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/community_fixtures.dart';

Map<String, dynamic> recipeRow({String status = 'pending'}) => {
      'id': 'r1',
      'title': 'Gà xào',
      'category': 'mon_man',
      'description': null,
      'servings': 2,
      'prep_time_minutes': 10,
      'cook_time_minutes': 20,
      'difficulty': 'medium',
      'image_url': null,
      'status': status,
      'reject_reason': 'Thiếu muối',
      'instructions': [
        {'step_number': 1, 'title': 'Sơ chế', 'description': 'Thái'},
        {'step_number': 2, 'description': 'Xào'},
      ],
    };

Map<String, dynamic> ingRow(String? id, num? amount, String unit, int order,
        {double kcal = 100}) =>
    {
      'ingredient_id': id,
      'ingredient_name_raw': 'Tên $id',
      'amount': amount,
      'unit': unit,
      'amount_g': amount,
      'order_index': order,
      'calories_per_100g': kcal,
      'protein_per_100g': 1,
      'fat_per_100g': 2,
      'carbs_per_100g': 3,
    };

FoodHit hit(String id) => FoodHit(
      id: id,
      kind: FoodKind.ingredient,
      name: 'Hit $id',
      per100: const Macros(kcal: 50, proteinG: 5, carbsG: 5, fatG: 1),
      densityGPerMl: 0.9,
    );

void main() {
  test('D1 buildDraft giữ lượng + đơn vị gốc', () {
    final d = buildDraft(recipeRow(status: 'rejected'),
        [ingRow('a', 200, 'ml', 1), ingRow('b', 150, 'g', 0)], {'a': hit('a'), 'b': hit('b')});
    expect(d.ingredients.map((i) => (i.ingredientId, i.amount, i.unit)),
        [('b', 150.0, IngredientUnit.g), ('a', 200.0, IngredientUnit.ml)]);
    expect(d.rejectReason, isNotNull);
    expect(d.ingredients.last.densityGPerMl, 0.9);
    expect(d.steps.map((s) => s.key), [0, 1]);
    expect(d.steps.first.title, 'Sơ chế');
  });
  test('D2 nguyên liệu không đọc được → unavailable, dùng số đã chụp', () {
    final d = buildDraft(recipeRow(),
        [ingRow('a', 200, 'ml', 0, kcal: 884), ingRow(null, 50, 'g', 1)], {});
    expect(d.ingredients.every((i) => i.unavailable), isTrue);
    expect(d.ingredients.first.per100.kcal, 884);
    expect(d.ingredients.first.unit, IngredientUnit.ml);
    expect(d.rejectReason, isNull);
  });
  test('D3 món đã duyệt → RecipeLocked', () {
    expect(() => buildDraft(recipeRow(status: 'approved'), const [], const {}),
        throwsA(isA<RecipeLocked>()));
  });
  test('D4 markUnavailable chỉ đánh dấu id không còn hoạt động', () {
    final out = markUnavailable(
        [di('a', 1, IngredientUnit.g), di('b', 1, IngredientUnit.g)], {'a'});
    expect(out.map((i) => i.unavailable), [false, true]);
  });
  test('D5 amount null → lấy amount_g, đơn vị g', () {
    final row = ingRow('a', null, 'ml', 0)..['amount_g'] = 80;
    final d = buildDraft(recipeRow(), [row], {'a': hit('a')});
    expect(d.ingredients.single.amount, 80);
    expect(d.ingredients.single.unit, IngredientUnit.g);
  });

  Map<String, dynamic> ingredientRow(String id, {required bool active}) => {
        'id': id,
        'name_vi': 'Nguyên liệu $id',
        'calories_per_100g': 100,
        'protein_per_100g': 1,
        'fat_per_100g': 2,
        'carbs_per_100g': 3,
        'density_g_per_ml': 1,
        'is_active': active,
      };

  test('D6 activeHitsFromRows bỏ dòng is_active = false (admin đọc được cả dòng đã tắt)', () {
    final hits = activeHitsFromRows([
      ingredientRow('a', active: true),
      ingredientRow('b', active: false),
      {'id': 'c', 'name_vi': 'Thiếu cột is_active'},
    ]);
    expect(hits.keys, ['a']);
  });

  test('D7 loadDraft với dòng đã tắt (như admin sửa món): dòng đó unavailable', () {
    final d = buildDraft(
      recipeRow(),
      [ingRow('a', 100, 'g', 0), ingRow('b', 50, 'g', 1)],
      activeHitsFromRows([
        ingredientRow('a', active: true),
        ingredientRow('b', active: false),
      ]),
    );
    expect(d.ingredients.map((i) => (i.ingredientId, i.unavailable)),
        [('a', false), ('b', true)]);
  });
}
