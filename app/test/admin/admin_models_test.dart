import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/community_fixtures.dart';

void main() {
  test('M5 AiReview thiếu khoá hoặc sai kiểu không crash', () {
    expect(AiReview.fromJson(null), isNull);
    final a = AiReview.fromJson({
      'is_dish': '0.9',
      'kcal_plausibility': {'level': 9},
      'warnings': [1, 'Có thể chứa Hải sản'],
    })!;
    expect(a.isDish, 0.9);
    expect(a.kcalLevel, isNull);
    expect(a.warnings, ['Có thể chứa Hải sản']);
    expect(a.categoryMatches, isNull);
  });

  test('M5b AiReview đủ', () {
    final a = AiReview.fromJson(pendingRows.first['ai_review'])!;
    expect(a.suggestedCategory, 'mon_xao');
    expect(a.categoryMatches, isFalse);
    expect(a.kcalLevel, 2);
  });

  test('M6 PendingRecipe giữ submitted_at nguyên văn', () {
    final page = PendingPage.fromRows(pendingRows);
    final p = page.items.first;
    expect(page.totalCount, 7);
    expect(p.submittedAtRaw, '2026-12-01T03:04:05.123456+00:00');
    expect(p.submittedAt.isUtc, isTrue);
    expect(p.rejectReason, isNotNull);
    expect(p.aiReview!.warnings, hasLength(2));
    expect(PendingRecipe.fromRow({'id': 'x'}), isNull);
    expect(p.copyWith(submittedAtRaw: 'z').submittedAtRaw, 'z');
  });

  test('M7 ReviewDetail: instructions hỏng thì steps rỗng', () {
    expect(ReviewDetail.fromRow({...reviewDetailRow, 'instructions': 'x'}).steps,
        isEmpty);
    final d = ReviewDetail.fromRow(reviewDetailRow);
    expect(d.steps, hasLength(2));
    expect(d.ingredients.first.name, 'Nước mắm');
    expect(d.allergenIds, {3, 5});
    expect(d.status, RecipeStatus.pending);
    expect(d.submittedAtRaw, '2026-12-01T03:04:05.123456+00:00');
  });

  test('M10 AdminIngredient.fromRow và IngredientForm', () {
    final a = AdminIngredient.fromRow(ingredientRows.first);
    expect(a.proteinG, 10.5);
    expect(a.allergenIds, {4});
    expect(a.isActive, isTrue);
    final f = IngredientForm.from(a);
    expect(f.id, 'i1');
    expect(f.toParams()['p_id'], 'i1');
    expect(f.toParams()['p_name_en'], 'Tofu');
    expect(AdminIngredient.fromRow(ingredientRows[1]).isActive, isFalse);
  });

  test('E4 IngredientForm.toParams', () {
    final p = const IngredientForm(
            nameVi: 'Đậu',
            categoryId: 3,
            kcal: 100,
            proteinG: 10,
            fatG: 1,
            carbsG: 20,
            sodiumMg: 5)
        .toParams();
    expect(p.containsKey('p_id'), isFalse);
    expect(p.containsKey('p_name_en'), isFalse);
    expect(p['p_edible_portion_pct'], 100);
  });

  test('M11 DeleteOutcome.parse', () {
    expect(DeleteOutcome.parse({'action': 'deactivated'}),
        DeleteOutcome.deactivated);
    expect(DeleteOutcome.parse({'action': 'deleted'}), DeleteOutcome.deleted);
  });
}
