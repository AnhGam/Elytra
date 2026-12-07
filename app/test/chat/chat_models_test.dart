import 'package:elytra/core/meal_time.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/chat_fixtures.dart';
import '../helpers/recipe_fixtures.dart';

void main() {
  test('recommend ok: món đầu là món chọn, số lấy từ JSON', () {
    final r = ChatReply.fromJson(recommendOk, meal: MealType.lunch) as RecommendReply;
    expect(r.sessionId, 'a1b2');
    expect(r.recipes.first.kcal, 510.6);
    expect(r.recipes.first.proteinG, 51.2);
    expect(r.recipes.first.matchReason, startsWith('Giàu protein'));
    expect(r.budget!.targetKcal, 700);
    expect(r.status, BudgetStatus.ok);
  });
  test('số dạng chuỗi, decision_probability null, thiếu session_id, phần tử hỏng', () {
    final r = ChatReply.fromJson(recommendLowFallbackSql, meal: MealType.dinner)
        as RecommendReply;
    expect(r.sessionId, isNull);
    expect(r.fallback, isTrue);
    expect(r.decisionMode, 'sql');
    expect(r.recipes, hasLength(2)); // 3 phần tử, 1 hỏng
    expect(r.recipes.first.kcal, 240.0);
    expect(r.recipes.first.decisionProbability, isNull);
    expect(r.status, BudgetStatus.low);
  });
  test('suggested_servings: món vượt calo gợi ý ăn bớt phần; thiếu hoặc lạ → 1 phần', () {
    Map<String, dynamic> withServings(Object? v) => {
          ...recommendOk,
          'suggested_recipes': [
            {...(recommendOk['suggested_recipes'] as List).first as Map, 'suggested_servings': v},
          ],
        };
    SuggestedRecipe first(Object? v) =>
        (ChatReply.fromJson(withServings(v), meal: MealType.lunch) as RecommendReply).recipes.first;
    expect(first(0.5).suggestedServings, 0.5);
    expect(first('0.75').suggestedServings, 0.75);
    expect(first(null).suggestedServings, 1);
    expect(first(3).suggestedServings, 1);
    expect(first(0).suggestedServings, 1);
    expect(ChatReply.fromJson(recommendOk, meal: MealType.lunch) is RecommendReply, isTrue);
  });
  test('goal_reached và gợi ý rỗng ra kind khác nhau', () {
    final g = AssistantTurn.fromReply(
        ChatReply.fromJson(goalReached, meal: MealType.dinner),
        actionable: true);
    final e = AssistantTurn.fromReply(
        ChatReply.fromJson(emptyRecommend, meal: MealType.dinner),
        actionable: true);
    expect(g.kind, AssistantKind.goalReached);
    expect(g.cards, isEmpty);
    expect(e.kind, AssistantKind.empty);
  });
  test('nutrition: số và dị ứng từ recipe', () {
    final r = ChatReply.fromJson(nutrition, meal: MealType.lunch) as AnsweredReply;
    expect(r.intent, ChatIntent.nutrition);
    expect(r.recipe!.fiberG, 3.1);
    expect(r.recipe!.sodiumMg, 1020);
    expect(r.recipe!.allergens, ['Hải sản (Tôm, Cua, Mực, Cá)']);
  });
  test('how_to_cook ra AnsweredReply', () {
    final r = ChatReply.fromJson(howToCook, meal: MealType.lunch) as AnsweredReply;
    expect(r.intent, ChatIntent.howToCook);
    expect(r.recipe!.ingredients, hasLength(2));
  });
  test('out_of_scope và logged', () {
    expect(ChatReply.fromJson(outOfScope, meal: MealType.lunch),
        isA<OutOfScopeReply>());
    final l = ChatReply.fromJson(logged, meal: MealType.lunch) as LoggedReply;
    expect(l.item.macros.kcal, 442);
    expect(l.dayBudget.remaining.kcal, isNotNull);
    final l2 =
        ChatReply.fromJson(loggedNoDateMeal, meal: MealType.dinner) as LoggedReply;
    expect(l2.item.date, isNull); // applyLogged sẽ tự bù (Task 6)
  });
  test('thân không phải object thì ném FormatException', () {
    expect(() => ChatReply.fromJson('<html>', meal: MealType.lunch),
        throwsFormatException);
  });
  test('toBody bỏ khoá null và rejected rỗng', () {
    final b = ChatRequest(meal: MealType.lunch).toBody();
    expect(b, {'meal_type': 'lunch'});
    final b2 = ChatRequest(
      sessionId: 's',
      meal: MealType.dinner,
      intent: ChatIntent.howToCook,
      recipeId: 'r',
      rejectedIds: ['x'],
    ).toBody();
    expect(b2, {
      'session_id': 's',
      'meal_type': 'dinner',
      'intent': 'how_to_cook',
      'recipe_id': 'r',
      'rejected_recipe_ids': ['x'],
    });
  });
  test('fromRecipe: thẻ khôi phục không có match_reason; dị ứng theo tên', () {
    final r = recipe(id: 'r1', allergens: {1, 99});
    expect(SuggestedRecipe.fromRecipe(r).matchReason, isNull);
    expect(
        ChatRecipeInfo.fromRecipe(r, [const Allergen(id: 1, nameVi: 'Sữa')])
            .allergens,
        ['Sữa']);
  });
}
