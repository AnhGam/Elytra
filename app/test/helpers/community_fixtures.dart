// Dữ liệu mẫu cho test cộng đồng / admin.
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/meal_logs/meal_log_models.dart';

/// Một dòng nguyên liệu trong nháp: per100 = kcal, P 10, C 10, F 5.
DraftIngredient di(
  String id,
  double amount,
  IngredientUnit unit, {
  double? density,
  double kcal = 100,
}) =>
    DraftIngredient(
      ingredientId: id,
      name: 'Nguyên liệu $id',
      amount: amount,
      unit: unit,
      per100: Macros(kcal: kcal, proteinG: 10, carbsG: 10, fatG: 5),
      densityGPerMl: density,
    );

final List<Map<String, dynamic>> communityRows = [
  {
    'id': 'c1',
    'title': 'Gỏi cuốn',
    'slug': 'goi-cuon',
    'image_url': 'https://x/1.jpg',
    'category': 'mon_man',
    'servings': 2,
    'prep_time_minutes': 15,
    'cook_time_minutes': 30,
    'difficulty': 'easy',
    'calories_per_serving': 210,
    'protein_g_per_serving': 12,
    'fat_g_per_serving': 5,
    'carbs_g_per_serving': 30,
    'author_name': 'Lan',
    'submitted_at': '2026-12-01T03:04:05.123456+00:00',
    'total_count': 45,
  },
  {
    // NUMERIC về dạng chuỗi
    'id': 'c2',
    'title': 'Canh chua',
    'slug': 'canh-chua',
    'image_url': null,
    'category': 'mon_canh',
    'servings': '4',
    'prep_time_minutes': 10,
    'cook_time_minutes': 20,
    'difficulty': 'medium',
    'calories_per_serving': '145.0',
    'protein_g_per_serving': '9.5',
    'fat_g_per_serving': '3.2',
    'carbs_g_per_serving': '20.1',
    'author_name': 'Minh',
    'submitted_at': '2026-11-30T01:00:00+00:00',
    'total_count': 45,
  },
  {
    // thiếu author_name
    'id': 'c3',
    'title': 'Cá kho',
    'slug': 'ca-kho',
    'category': 'mon_kho',
    'servings': 3,
    'prep_time_minutes': 5,
    'cook_time_minutes': 40,
    'difficulty': 'hard',
    'calories_per_serving': 300,
    'protein_g_per_serving': 25,
    'fat_g_per_serving': 15,
    'carbs_g_per_serving': 10,
    'submitted_at': '2026-11-29T01:00:00+00:00',
    'total_count': 45,
  },
];

final Map<String, dynamic> submitResultJson = {
  'id': 'r1',
  'status': 'pending',
  'slug': 'goi-xoai',
  'servings': 2,
  'calories_per_serving': 285,
  'protein_g_per_serving': 18,
  'fat_g_per_serving': 7,
  'carbs_g_per_serving': 34,
  'allergens': [1, 2],
};

const _aiFull = {
  'is_dish': 0.97,
  'category': {
    'suggested': 'mon_xao',
    'probability': 0.82,
    'matches_submitted': false,
  },
  'kcal_plausibility': {'level': 2},
  'warnings': ['Danh mục có thể là "mon_xao" thay vì "mon_man"'],
};

final List<Map<String, dynamic>> pendingRows = [
  {
    'id': 'p1',
    'title': 'Gà xào sả',
    'category': 'mon_xao',
    'servings': 2,
    'image_url': null,
    'calories_per_serving': 320,
    'protein_g_per_serving': 28,
    'fat_g_per_serving': 12,
    'carbs_g_per_serving': 20,
    'author_id': 'u1',
    'author_name': 'Hà',
    'submitted_at': '2026-12-01T03:04:05.123456+00:00',
    'reject_reason': 'Thiếu lượng muối',
    'ai_review': {
      ..._aiFull,
      'warnings': [
        'Danh mục có thể là "mon_xao" thay vì "mon_man"',
        'Có thể chứa Hải sản nhưng nguyên liệu chưa gắn dị ứng này',
      ],
    },
    'total_count': 7,
  },
  {
    'id': 'p2',
    'title': 'Món lạ',
    'category': 'mon_man',
    'servings': 1,
    'calories_per_serving': 100,
    'protein_g_per_serving': 1,
    'fat_g_per_serving': 1,
    'carbs_g_per_serving': 1,
    'author_name': 'Bình',
    'submitted_at': '2026-12-02T00:00:00+00:00',
    'ai_review': {
      'is_dish': '0.9',
      'warnings': [1, 'Danh mục…'],
    },
    'total_count': 7,
  },
];

final Map<String, dynamic> reviewDetailRow = {
  'id': 'p1',
  'title': 'Gà xào sả',
  'description': 'Món đưa cơm',
  'category': 'mon_xao',
  'servings': 2,
  'prep_time_minutes': 10,
  'cook_time_minutes': 20,
  'difficulty': 'medium',
  'image_url': null,
  'calories_per_serving': 320,
  'protein_g_per_serving': 28,
  'fat_g_per_serving': 12,
  'carbs_g_per_serving': 20,
  'status': 'pending',
  'submitted_at': '2026-12-01T03:04:05.123456+00:00',
  'reject_reason': null,
  'ai_review': _aiFull,
  'instructions': [
    {'step_number': 1, 'title': 'Sơ chế', 'description': 'Thái gà'},
    {'step_number': 2, 'description': 'Xào'},
  ],
  'recipe_ingredients': [
    {'ingredient_name_raw': 'Gà', 'amount': 300, 'unit': 'g', 'order_index': 1},
    {'ingredient_name_raw': 'Nước mắm', 'amount': '20', 'unit': 'ml', 'order_index': 0},
  ],
  'recipe_allergens': [
    {'allergen_id': 3},
    {'allergen_id': 5},
  ],
};

final List<Map<String, dynamic>> ingredientRows = [
  {
    'id': 'i1',
    'code': 'A00001',
    'name_vi': 'Đậu phụ',
    'name_en': 'Tofu',
    'category_id': 3,
    'calories_per_100g': 95,
    'protein_per_100g': '10.5',
    'fat_per_100g': 5,
    'carbs_per_100g': 2,
    'fiber_per_100g': 0.5,
    'sodium_mg': 7,
    'edible_portion_pct': 100,
    'density_g_per_ml': '1.00',
    'is_featured': true,
    'is_active': true,
    'ingredient_allergens': [
      {'allergen_id': 4},
    ],
  },
  {
    'id': 'i2',
    'code': 'A00002',
    'name_vi': 'Tôm',
    'category_id': 7,
    'calories_per_100g': 80,
    'protein_per_100g': 17,
    'fat_per_100g': 1,
    'carbs_per_100g': 0,
    'is_active': false,
    'ingredient_allergens': [],
  },
];
