import 'package:elytra/features/community/community_models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/community_fixtures.dart';

void main() {
  test('M1 community: số dạng chuỗi, tác giả mặc định, total_count', () {
    final p = CommunityPage.fromRows(communityRows);
    expect(p.totalCount, 45);
    expect(p.items[1].kcal, 145.0);
    expect(p.items[2].authorName, 'Người dùng Elytra');
  });

  test('M1b CommunityRecipe.fromRow hỏng thì null; toRecipe', () {
    expect(CommunityRecipe.fromRow('x'), isNull);
    expect(CommunityRecipe.fromRow({'id': 'a'}), isNull);
    final r = CommunityPage.fromRows(communityRows).items.first.toRecipe();
    expect(r.slug, 'goi-cuon');
    expect(r.cuisine, '');
    expect(r.fiberG, 0);
    expect(r.sodiumMg, 0);
    expect(CommunityPage.fromRows([]).totalCount, 0);
  });

  test('M2 toParams: bỏ khoá rỗng, giữ đơn vị', () {
    final d = RecipeDraft(
        title: ' Gỏi ',
        category: 'mon_man',
        servings: 2,
        ingredients: [di('a', 150, IngredientUnit.g), di('b', 200, IngredientUnit.ml)],
        steps: [DraftStep(key: 1, title: '  ', description: 'Trộn')]);
    final p = d.toParams();
    expect(p['p_title'], 'Gỏi');
    expect(p.containsKey('p_description'), isFalse);
    expect(p.containsKey('p_recipe_id'), isFalse);
    expect(p.containsKey('p_image_url'), isFalse);
    expect(p['p_ingredients'], [
      {'ingredient_id': 'a', 'amount': 150.0, 'unit': 'g'},
      {'ingredient_id': 'b', 'amount': 200.0, 'unit': 'ml'},
    ]);
    expect(p['p_instructions'], [
      {'description': 'Trộn'}
    ]);
    expect(d.copyWith(id: 'r1').toParams()['p_recipe_id'], 'r1');
  });

  test('M3 SubmitResult lấy số server', () {
    final r = SubmitResult.fromJson(submitResultJson);
    expect(r.kcal, 285);
    expect(r.allergenIds, [1, 2]);
    expect(() => SubmitResult.fromJson('x'), throwsFormatException);
  });

  test('M4 RecipeStatus/IngredientUnit lạ', () {
    expect(RecipeStatus.parse('weird'), RecipeStatus.pending);
    expect(RecipeStatus.parse('approved'), RecipeStatus.approved);
    expect(IngredientUnit.parse(null), IngredientUnit.g);
    expect(IngredientUnit.parse('ml'), IngredientUnit.ml);
  });

  test('M8 MyRecipe.fromRow', () {
    final m = MyRecipe.fromRow({
      'id': 'm1',
      'title': 'A',
      'status': 'rejected',
      'reject_reason': 'Sai',
      'submitted_at': '2026-12-01T03:04:05+00:00',
      'calories_per_serving': '210',
    })!;
    expect(m.status, RecipeStatus.rejected);
    expect(m.kcal, 210);
    expect(m.rejectReason, 'Sai');
    expect(MyRecipe.fromRow(null), isNull);
  });

  test('M9 kSubmitCategories có 7 danh mục', () {
    expect(kSubmitCategories, hasLength(7));
    expect(kSubmitCategories, isNot(contains('gia_vi_an_kem')));
  });
}
