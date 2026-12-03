// Dựng nháp form đóng góp từ dòng `recipes` + `recipe_ingredients` đã lưu.
import 'package:elytra/features/meal_logs/meal_log_models.dart';
import 'package:elytra/features/recipes/recipe.dart';

import 'community_errors.dart';
import 'community_models.dart';

String _s(Object? v) => v is String ? v : '';

/// Món đã duyệt thì ném [RecipeLocked]. Dòng nguyên liệu sắp theo `order_index`;
/// nguyên liệu không còn hoạt động (không có trong [active]) đánh dấu
/// `unavailable` và dùng số dinh dưỡng đã chụp.
RecipeDraft buildDraft(
  Map<String, dynamic> recipeRow,
  List<Map<String, dynamic>> ingredientRows,
  Map<String, FoodHit> active,
) {
  final status = RecipeStatus.parse(recipeRow['status']);
  if (status == RecipeStatus.approved) throw const RecipeLocked();

  final sorted = [...ingredientRows]..sort((a, b) =>
      (parseNum(a['order_index']) ?? 0).compareTo(parseNum(b['order_index']) ?? 0));
  final ingredients = <DraftIngredient>[];
  for (final r in sorted) {
    final rawAmount = parseNum(r['amount']);
    final amount = rawAmount ?? parseNum(r['amount_g']) ?? 0;
    final unit = rawAmount == null ? IngredientUnit.g : IngredientUnit.parse(r['unit']);
    final id = r['ingredient_id'] == null ? null : '${r['ingredient_id']}';
    final hit = id == null ? null : active[id];
    if (hit != null) {
      ingredients.add(DraftIngredient(
        ingredientId: id,
        name: hit.name,
        amount: amount,
        unit: unit,
        per100: hit.per100,
        densityGPerMl: hit.densityGPerMl,
      ));
    } else {
      ingredients.add(DraftIngredient(
        ingredientId: id,
        name: _s(r['ingredient_name_raw']),
        amount: amount,
        unit: unit,
        per100: Macros(
          kcal: parseNum(r['calories_per_100g']) ?? 0,
          proteinG: parseNum(r['protein_per_100g']) ?? 0,
          carbsG: parseNum(r['carbs_per_100g']) ?? 0,
          fatG: parseNum(r['fat_per_100g']) ?? 0,
        ),
        unavailable: true,
      ));
    }
  }

  final rawSteps = [
    for (final s in (recipeRow['instructions'] is List ? recipeRow['instructions'] as List : const []))
      if (s is Map) s,
  ];
  final steps = [
    for (var i = 0; i < rawSteps.length; i++)
      DraftStep(
        key: i,
        title: _s(rawSteps[i]['title']),
        description: _s(rawSteps[i]['description']),
      ),
  ];

  return RecipeDraft(
    id: '${recipeRow['id']}',
    title: _s(recipeRow['title']),
    category: recipeRow['category'] is String ? recipeRow['category'] as String : null,
    description: _s(recipeRow['description']),
    servings: parseNum(recipeRow['servings'])?.toInt() ?? 2,
    prepMinutes: parseNum(recipeRow['prep_time_minutes'])?.toInt() ?? 15,
    cookMinutes: parseNum(recipeRow['cook_time_minutes'])?.toInt() ?? 30,
    difficulty: Difficulty.fromApi(
        recipeRow['difficulty'] is String ? recipeRow['difficulty'] as String : null),
    imageUrl: recipeRow['image_url'] is String ? recipeRow['image_url'] as String : null,
    ingredients: ingredients,
    steps: steps,
    rejectReason: status == RecipeStatus.rejected && recipeRow['reject_reason'] is String
        ? recipeRow['reject_reason'] as String
        : null,
  );
}

/// Đánh dấu `unavailable` cho dòng có id không nằm trong [activeIds]; giữ nguyên dòng khác.
List<DraftIngredient> markUnavailable(
    List<DraftIngredient> list, Set<String> activeIds) {
  return [
    for (final i in list)
      i.ingredientId != null && activeIds.contains(i.ingredientId)
          ? i
          : i.copyWith(unavailable: true),
  ];
}

/// Dòng `ingredients` → [FoodHit] theo id, chỉ giữ nguyên liệu đang dùng
/// (`is_active = true`). Không dựa vào RLS: admin đọc được cả dòng đã tắt.
Map<String, FoodHit> activeHitsFromRows(List rows) => {
      for (final r in rows)
        if (r is Map && r['is_active'] == true && r['id'] != null)
          '${r['id']}': FoodHit.fromRow(Map<String, dynamic>.from(r), FoodKind.ingredient),
    };
