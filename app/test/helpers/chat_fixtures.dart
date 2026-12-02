// JSON mẫu theo docs/api-contract.md mục 2.5, dùng cho test chat.
import 'package:elytra/core/meal_time.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/recipes/recipe_lookup.dart';

import 'recipe_fixtures.dart';

Map<String, dynamic> _binRieu() => {
      'id': '8f1c',
      'title': 'Bún riêu cua đồng hải sản',
      'slug': 'bun-rieu',
      'category': 'mon_an_sang',
      'image_url': 'https://example.com/bun-rieu.jpg',
      'servings': 4,
      'prep_time_minutes': 20,
      'cook_time_minutes': 25,
      'calories_per_serving': 510.6,
      'protein_g_per_serving': 51.2,
      'fat_g_per_serving': 5.7,
      'carbs_g_per_serving': 63.3,
      'score': 0.83,
      'match_reason': 'Giàu protein (51.2g), phù hợp phục hồi cơ bắp',
      'is_favorite': false,
      'decision_probability': 0.47,
    };

final Map<String, dynamic> recommendOk = {
  'session_id': 'a1b2',
  'intent': 'recommend',
  'status': 'ok',
  'budget': {
    'meal_type': 'lunch',
    'status': 'ok',
    'target_kcal': 700,
    'base_kcal': 700,
    'remaining_kcal': 2000,
    'daily_kcal': 2000,
  },
  'message': 'Elytra đã chọn cho bữa trưa món **Bún riêu cua đồng hải sản**.',
  'suggested_recipes': [_binRieu()],
  'rejected_recipe_ids': [],
  'fallback': false,
  'decision_mode': 'model',
};

// Số dạng chuỗi, decision_probability null, thiếu session_id, 1 phần tử hỏng.
final Map<String, dynamic> recommendLowFallbackSql = {
  'intent': 'recommend',
  'status': 'low',
  'budget': {
    'meal_type': 'dinner',
    'status': 'low',
    'target_kcal': '600',
    'base_kcal': '600',
    'remaining_kcal': '320.5',
    'daily_kcal': '2000',
  },
  'message': 'Mình gợi ý vài món nhẹ cho bữa tối.',
  'suggested_recipes': [
    {
      'id': 'r1',
      'title': 'Cá basa kho tộ',
      'servings': '2',
      'prep_time_minutes': '10',
      'cook_time_minutes': '30',
      'calories_per_serving': '240.0',
      'protein_g_per_serving': '39',
      'fat_g_per_serving': '7',
      'carbs_g_per_serving': '6',
      'match_reason': 'Ít calo',
      'is_favorite': true,
      'decision_probability': null,
    },
    'hỏng',
    {
      'id': 'r2',
      'title': 'Canh chua',
      'servings': 2,
      'prep_time_minutes': 5,
      'cook_time_minutes': 15,
      'calories_per_serving': 120,
      'protein_g_per_serving': 10,
      'fat_g_per_serving': 3,
      'carbs_g_per_serving': 12,
    },
  ],
  'fallback': true,
  'decision_mode': 'sql',
};

final Map<String, dynamic> goalReached = {
  'session_id': 'a1b2',
  'intent': 'recommend',
  'status': 'goal_reached',
  'budget': {
    'meal_type': 'dinner',
    'status': 'goal_reached',
    'target_kcal': 600,
    'base_kcal': 600,
    'remaining_kcal': 80,
    'daily_kcal': 2000,
  },
  'message': 'Bạn đã đạt mục tiêu hôm nay.',
  'suggested_recipes': [],
  'fallback': false,
  'decision_mode': null,
};

final Map<String, dynamic> emptyRecommend = {
  'session_id': 'a1b2',
  'intent': 'recommend',
  'status': 'ok',
  'message': 'Không còn món phù hợp.',
  'suggested_recipes': [],
  'fallback': false,
  'decision_mode': 'sql',
};

final Map<String, dynamic> _recipeInfo = {
  'id': '8f1c',
  'title': 'Bún riêu cua đồng hải sản',
  'servings': 4,
  'prep_time_minutes': 20,
  'cook_time_minutes': 25,
  'video_url': null,
  'instructions': [
    {'step_number': 1, 'title': 'Sơ chế', 'description': '...'},
  ],
  'ingredients': ['Cua đồng: 500 g', 'Bún: 400 g'],
  'calories_per_serving': 510.6,
  'protein_g_per_serving': 51.2,
  'fat_g_per_serving': 5.7,
  'carbs_g_per_serving': 63.3,
  'fiber_g_per_serving': 3.1,
  'sodium_mg_per_serving': 1020.0,
  'allergens': ['Hải sản (Tôm, Cua, Mực, Cá)'],
};

final Map<String, dynamic> howToCook = {
  'session_id': 'a1b2',
  'intent': 'how_to_cook',
  'status': 'answered',
  'fallback': false,
  'message': 'Hướng dẫn nấu **Bún riêu cua đồng hải sản**.',
  'recipe': _recipeInfo,
};

final Map<String, dynamic> nutrition = {
  'session_id': 'a1b2',
  'intent': 'nutrition',
  'status': 'answered',
  'fallback': false,
  'message': 'Dinh dưỡng **Bún riêu cua đồng hải sản**.',
  'recipe': _recipeInfo,
};

final Map<String, dynamic> outOfScope = {
  'session_id': 'a1b2',
  'intent': 'out_of_scope',
  'status': 'out_of_scope',
  'message': 'Mình là trợ lý dinh dưỡng.',
  'suggested_recipes': [],
  'fallback': false,
};

final Map<String, dynamic> logged = {
  'session_id': 'a1b2',
  'intent': 'accept',
  'status': 'logged',
  'message': 'Đã ghi **Bún riêu cua đồng** (442 kcal) vào bữa trưa.',
  'logged': {
    'id': 'c2b4',
    'source': 'recipe',
    'recipe_id': '8f1c',
    'ingredient_id': null,
    'dish_id': null,
    'name': 'Bún riêu cua đồng',
    'image_url': null,
    'servings': 1,
    'amount_g': null,
    'kcal': 442,
    'protein_g': 40,
    'carbs_g': 50,
    'fat_g': 5,
    'created_at': '2026-10-26T05:12:00Z',
    'meal_type': 'lunch',
    'date': '2026-10-26',
  },
  'budget': {
    'target': {'kcal': 2092, 'protein_g': 156.9, 'carbs_g': 209.2, 'fat_g': 69.7},
    'consumed': {'kcal': 874, 'protein_g': 55.3, 'carbs_g': 90.6, 'fat_g': 28.9},
    'remaining': {'kcal': 1218, 'protein_g': 101.6, 'carbs_g': 118.6, 'fat_g': 40.8},
  },
};

// Thiếu meal_type và date trong `logged` (controller tự bù).
final Map<String, dynamic> loggedNoDateMeal = {
  ...logged,
  'logged': {
    for (final e in (logged['logged'] as Map<String, dynamic>).entries)
      if (e.key != 'meal_type' && e.key != 'date') e.key: e.value,
  },
};

/// Dựng [ChatReply] từ JSON mẫu.
ChatReply reply(Map<String, dynamic> json, {MealType meal = MealType.lunch}) =>
    ChatReply.fromJson(json, meal: meal);

/// Gợi ý một món có id [id] (session_id 'a1b2').
ChatReply recommendWith(String id) => RecommendReply(
      sessionId: 'a1b2',
      message: 'Gợi ý $id',
      recipes: [
        SuggestedRecipe(
          id: id,
          title: 'Món $id',
          servings: 2,
          prepMinutes: 10,
          cookMinutes: 20,
          kcal: 400,
          proteinG: 30,
          carbsG: 40,
          fatG: 10,
        ),
      ],
      status: BudgetStatus.ok,
    );

/// Kết quả khôi phục lịch sử cho test.
RestoredChat restoredWith({
  String? sessionId,
  List<ChatTurn> turns = const [UserTurn('cũ')],
  List<String> rejectedIds = const [],
  SuggestedRecipe? currentRecipe,
}) =>
    RestoredChat(
      turns: turns,
      sessionId: sessionId,
      rejectedIds: rejectedIds,
      currentRecipe: currentRecipe,
    );

/// Kết quả tra món: mọi id đều tìm thấy.
Map<String, LookupResult> found(List<String> ids) =>
    {for (final id in ids) id: LookupFound(recipe(id: id))};

/// Dòng chat_messages của người dùng.
Map<String, dynamic> userRow(String content,
        {required String at, String? intent, List<String>? rejected}) =>
    {
      'role': 'user',
      'content': content,
      'created_at': at,
      'metadata': {'intent': ?intent},
      'rejected_recipe_ids': ?rejected,
    };

/// Dòng chat_messages của trợ lý.
Map<String, dynamic> botRow({
  String? intent,
  List<String>? ids,
  String? mealType,
  String? budgetStatus,
  String? recipeId,
  bool fallback = false,
  String? loggedItemId,
  required String at,
  String content = 'Trả lời',
}) =>
    {
      'role': 'assistant',
      'content': content,
      'created_at': at,
      'suggested_recipe_ids': ?ids,
      'metadata': {
        'intent': ?intent,
        'meal_type': ?mealType,
        'budget_status': ?budgetStatus,
        'recipe_id': ?recipeId,
        if (fallback) 'fallback': true,
        'logged_item_id': ?loggedItemId,
      },
    };
