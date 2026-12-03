import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/draft_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/community_fixtures.dart';

List<DraftIngredient> ings(int n) =>
    [for (var i = 0; i < n; i++) di('i$i', 100, IngredientUnit.g)];
List<DraftStep> steps(int n) =>
    [for (var i = 0; i < n; i++) DraftStep(key: i, description: 'Bước $i')];

final base = RecipeDraft(
  title: 'Gỏi cuốn',
  category: 'mon_man',
  ingredients: ings(2),
  steps: steps(1),
);
final valid = base;

void main() {
  test('R1 bước 1: tên 2/3/120/121 ký tự, danh mục, khẩu phần 0/1/20/21', () {
    expect(validateStep(0, base.copyWith(title: 'ab')), contains('title'));
    expect(validateStep(0, base.copyWith(title: 'abc')), isNot(contains('title')));
    expect(validateStep(0, base.copyWith(title: 'a' * 120)), isNot(contains('title')));
    expect(validateStep(0, base.copyWith(title: 'a' * 121)), contains('title'));
    expect(validateStep(0, base.copyWith(title: '  ab  ')), contains('title'));
    const noCat = RecipeDraft(title: 'Gỏi cuốn');
    expect(validateStep(0, noCat), contains('category'));
    expect(validateStep(0, base), isEmpty);
    expect(validateStep(0, base.copyWith(servings: 0)), contains('servings'));
    expect(validateStep(0, base.copyWith(servings: 1)), isNot(contains('servings')));
    expect(validateStep(0, base.copyWith(servings: 20)), isNot(contains('servings')));
    expect(validateStep(0, base.copyWith(servings: 21)), contains('servings'));
    expect(validateStep(0, base.copyWith(cookMinutes: 600)), isEmpty);
    expect(validateStep(0, base.copyWith(cookMinutes: 601)), contains('prep_time_minutes'));
    expect(validateStep(0, base.copyWith(prepMinutes: 601)), contains('prep_time_minutes'));
    expect(validateStep(0, base.copyWith(description: 'a' * 2001)), contains('description'));
    expect(validateStep(0, base.copyWith(description: 'a' * 2000)), isEmpty);
  });
  test('R2 bước 2: 1/2/40/41 nguyên liệu, lượng 0/5000/5000,1', () {
    expect(validateStep(1, base.copyWith(ingredients: ings(1))), contains('ingredients'));
    expect(validateStep(1, base.copyWith(ingredients: ings(2))), isEmpty);
    expect(validateStep(1, base.copyWith(ingredients: ings(40))), isEmpty);
    expect(validateStep(1, base.copyWith(ingredients: ings(41))), contains('ingredients'));
    expect(
        validateStep(1, base.copyWith(ingredients: [di('a', 0, IngredientUnit.g), di('b', 5, IngredientUnit.g)])),
        contains('ingredients.0'));
    expect(validateAmount(0), isNotNull);
    expect(validateAmount(null), 'Nhập khối lượng lớn hơn 0');
    expect(validateAmount(5000), isNull);
    expect(validateAmount(5000.1), 'Tối đa 5.000');
  });
  test('R3 bước 3: 0/1/30/31 bước, mô tả rỗng', () {
    expect(validateStep(2, base.copyWith(steps: [])), contains('instructions'));
    expect(validateStep(2, base.copyWith(steps: steps(1))), isEmpty);
    expect(validateStep(2, base.copyWith(steps: steps(30))), isEmpty);
    expect(validateStep(2, base.copyWith(steps: steps(31))), contains('instructions'));
    expect(validateStep(2, base.copyWith(steps: [const DraftStep(key: 1, description: '  ')])),
        contains('instructions.0.description'));
    expect(validateStep(2, base.copyWith(steps: [DraftStep(key: 1, title: 'a' * 121, description: 'x')])),
        contains('instructions.0.title'));
  });
  test('R4 canSubmit khoá khi có nguyên liệu ngừng dùng', () {
    final d = valid.copyWith(ingredients: [
      valid.ingredients.first.copyWith(unavailable: true),
      ...valid.ingredients.skip(1),
    ]);
    expect(canSubmit(valid), isTrue);
    expect(hasUnavailable(d), isTrue);
    expect(canSubmit(d), isFalse);
  });
}
