// Model cho màn Admin: hàng chờ duyệt, chi tiết duyệt, nguyên liệu.
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/recipes/recipe.dart';

double _d(Object? v) => parseNum(v) ?? 0;
int _int(Object? v) => parseNum(v)?.toInt() ?? 0;
String? _str(Object? v) => v is String ? v : null;

Set<int> _allergenSet(Object? v) => {
      if (v is List)
        for (final e in v)
          if (e is Map && parseNum(e['allergen_id']) != null)
            parseNum(e['allergen_id'])!.toInt(),
    };

/// Mã chất dị ứng trong `ai_review.allergens` → id bảng `allergens` (api-contract mục 2).
const kAllergenIdByCode = {
  'seafood': 1,
  'egg': 2,
  'dairy': 3,
  'peanut': 4,
  'tree_nut': 5,
  'soy': 6,
  'gluten': 7,
  'sesame': 8,
};

/// Kết quả AI chấm sẵn; chỉ để tham khảo, mọi phần đều có thể thiếu.
class AiReview {
  const AiReview({
    this.isDish,
    this.suggestedCategory,
    this.categoryProbability,
    this.categoryMatches,
    this.kcalLevel,
    this.allergens = const {},
    this.warnings = const [],
    this.reviewedAt,
  });

  final double? isDish;
  final String? suggestedCategory;
  final double? categoryProbability;
  final bool? categoryMatches;

  /// 0 quá thấp ... 4 quá cao.
  final int? kcalLevel;

  /// Xác suất có từng chất dị ứng, theo id bảng `allergens` (bỏ mã lạ).
  final Map<int, double> allergens;
  final List<String> warnings;
  final DateTime? reviewedAt;

  /// Chất dị ứng AI cho là có (xác suất ≥ [threshold]), id tăng dần.
  List<int> detectedAllergens({double threshold = 0.5}) =>
      [for (final e in allergens.entries) if (e.value >= threshold) e.key]..sort();

  static AiReview? fromJson(Object? j) {
    if (j is! Map) return null;
    final cat = j['category'];
    final kcal = j['kcal_plausibility'];
    final level = kcal is Map ? parseNum(kcal['level'])?.toInt() : null;
    final al = j['allergens'];
    return AiReview(
      isDish: parseNum(j['is_dish']),
      suggestedCategory: cat is Map ? _str(cat['suggested']) : null,
      categoryProbability: cat is Map ? parseNum(cat['probability']) : null,
      categoryMatches:
          cat is Map && cat['matches_submitted'] is bool
              ? cat['matches_submitted'] as bool
              : null,
      kcalLevel: level != null && level >= 0 && level <= 4 ? level : null,
      allergens: {
        if (al is Map)
          for (final e in al.entries)
            if (kAllergenIdByCode[e.key] != null && parseNum(e.value) != null)
              kAllergenIdByCode[e.key]!: parseNum(e.value)!,
      },
      warnings: [
        if (j['warnings'] is List)
          for (final w in j['warnings'] as List)
            if (w is String) w,
      ],
      reviewedAt: parseUtc(j['reviewed_at']),
    );
  }
}

class PendingRecipe {
  const PendingRecipe({
    required this.id,
    required this.title,
    required this.category,
    required this.servings,
    this.imageUrl,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.authorName,
    required this.submittedAtRaw,
    required this.submittedAt,
    this.rejectReason,
    this.aiReview,
  });

  final String id;
  final String title;
  final String category;
  final int servings;
  final String? imageUrl;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final String authorName;

  /// Chuỗi gốc từ DB, gửi lại nguyên văn cho admin_review_recipe.
  final String submittedAtRaw;
  final DateTime submittedAt;
  final String? rejectReason;
  final AiReview? aiReview;

  static PendingRecipe? fromRow(Object? row) {
    if (row is! Map) return null;
    final raw = row['submitted_at'];
    final at = parseUtc(raw);
    if (row['id'] == null || raw is! String || at == null) return null;
    final author = _str(row['author_name']);
    return PendingRecipe(
      id: '${row['id']}',
      title: _str(row['title']) ?? '',
      category: _str(row['category']) ?? '',
      servings: _int(row['servings']),
      imageUrl: _str(row['image_url']),
      kcal: _d(row['calories_per_serving']),
      proteinG: _d(row['protein_g_per_serving']),
      fatG: _d(row['fat_g_per_serving']),
      carbsG: _d(row['carbs_g_per_serving']),
      authorName:
          author != null && author.trim().isNotEmpty ? author : 'Người dùng Elytra',
      submittedAtRaw: raw,
      submittedAt: at,
      rejectReason: _str(row['reject_reason']),
      aiReview: AiReview.fromJson(row['ai_review']),
    );
  }

  PendingRecipe copyWith({AiReview? aiReview, String? submittedAtRaw}) {
    final raw = submittedAtRaw ?? this.submittedAtRaw;
    return PendingRecipe(
      id: id,
      title: title,
      category: category,
      servings: servings,
      imageUrl: imageUrl,
      kcal: kcal,
      proteinG: proteinG,
      fatG: fatG,
      carbsG: carbsG,
      authorName: authorName,
      submittedAtRaw: raw,
      submittedAt: parseUtc(raw) ?? submittedAt,
      rejectReason: rejectReason,
      aiReview: aiReview ?? this.aiReview,
    );
  }
}

class PendingPage {
  const PendingPage({required this.items, required this.totalCount});

  final List<PendingRecipe> items;
  final int totalCount;

  static PendingPage fromRows(List rows) {
    final items = [
      for (final r in rows)
        ?PendingRecipe.fromRow(r),
    ];
    final first = rows.isNotEmpty && rows.first is Map ? rows.first as Map : null;
    final total = parseNum(first?['total_count'])?.toInt();
    return PendingPage(items: items, totalCount: total ?? items.length);
  }
}

class ReviewIngredient {
  const ReviewIngredient({
    required this.name,
    required this.amount,
    required this.unit,
  });
  final String name;
  final double amount;
  final IngredientUnit unit;
}

class ReviewStep {
  const ReviewStep({this.title, required this.description});
  final String? title;
  final String description;
}

class ReviewDetail {
  const ReviewDetail({
    required this.id,
    required this.title,
    this.description,
    required this.category,
    required this.servings,
    required this.prepMinutes,
    required this.cookMinutes,
    required this.difficulty,
    this.imageUrl,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.ingredients,
    required this.steps,
    required this.allergenIds,
    required this.submittedAtRaw,
    this.rejectReason,
    this.aiReview,
    required this.status,
  });

  final String id;
  final String title;
  final String? description;
  final String category;
  final int servings;
  final int prepMinutes;
  final int cookMinutes;
  final Difficulty difficulty;
  final String? imageUrl;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final List<ReviewIngredient> ingredients;
  final List<ReviewStep> steps;
  final Set<int> allergenIds;
  final String submittedAtRaw;
  final String? rejectReason;
  final AiReview? aiReview;
  final RecipeStatus status;

  /// Dòng recipes kèm recipe_ingredients và recipe_allergens.
  static ReviewDetail fromRow(Map row) {
    final ings = <(int, ReviewIngredient)>[
      if (row['recipe_ingredients'] is List)
        for (final i in row['recipe_ingredients'] as List)
          if (i is Map)
            (
              _int(i['order_index']),
              ReviewIngredient(
                name: _str(i['ingredient_name_raw']) ?? '',
                amount: _d(i['amount']),
                unit: IngredientUnit.parse(i['unit']),
              ),
            ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final steps = <(int, ReviewStep)>[
      if (row['instructions'] is List)
        for (final s in row['instructions'] as List)
          if (s is Map)
            (
              _int(s['step_number']),
              ReviewStep(
                title: _str(s['title'])?.trim().isEmpty ?? true
                    ? null
                    : _str(s['title'])!.trim(),
                description: _str(s['description']) ?? '',
              ),
            ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return ReviewDetail(
      id: '${row['id']}',
      title: _str(row['title']) ?? '',
      description: _str(row['description']),
      category: _str(row['category']) ?? '',
      servings: _int(row['servings']),
      prepMinutes: _int(row['prep_time_minutes']),
      cookMinutes: _int(row['cook_time_minutes']),
      difficulty: Difficulty.fromApi(_str(row['difficulty'])),
      imageUrl: _str(row['image_url']),
      kcal: _d(row['calories_per_serving']),
      proteinG: _d(row['protein_g_per_serving']),
      fatG: _d(row['fat_g_per_serving']),
      carbsG: _d(row['carbs_g_per_serving']),
      ingredients: [for (final e in ings) e.$2],
      steps: [for (final e in steps) e.$2],
      allergenIds: _allergenSet(row['recipe_allergens']),
      submittedAtRaw: _str(row['submitted_at']) ?? '',
      rejectReason: _str(row['reject_reason']),
      aiReview: AiReview.fromJson(row['ai_review']),
      status: RecipeStatus.parse(row['status']),
    );
  }
}

class AdminIngredient {
  const AdminIngredient({
    required this.id,
    required this.code,
    required this.nameVi,
    this.nameEn,
    required this.categoryId,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.fiberG,
    required this.sodiumMg,
    required this.ediblePct,
    required this.densityGPerMl,
    required this.isFeatured,
    required this.isActive,
    required this.allergenIds,
  });

  final String id;
  final String code;
  final String nameVi;
  final String? nameEn;
  final int categoryId;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final double fiberG;
  final double sodiumMg;
  final double ediblePct;
  final double densityGPerMl;
  final bool isFeatured;
  final bool isActive;
  final Set<int> allergenIds;

  AdminIngredient copyWith({bool? isActive}) => AdminIngredient(
        id: id,
        code: code,
        nameVi: nameVi,
        nameEn: nameEn,
        categoryId: categoryId,
        kcal: kcal,
        proteinG: proteinG,
        fatG: fatG,
        carbsG: carbsG,
        fiberG: fiberG,
        sodiumMg: sodiumMg,
        ediblePct: ediblePct,
        densityGPerMl: densityGPerMl,
        isFeatured: isFeatured,
        isActive: isActive ?? this.isActive,
        allergenIds: allergenIds,
      );

  factory AdminIngredient.fromRow(Map row) => AdminIngredient(
        id: '${row['id']}',
        code: _str(row['code']) ?? '',
        nameVi: _str(row['name_vi']) ?? '',
        nameEn: _str(row['name_en']),
        categoryId: _int(row['category_id']),
        kcal: _d(row['calories_per_100g']),
        proteinG: _d(row['protein_per_100g']),
        fatG: _d(row['fat_per_100g']),
        carbsG: _d(row['carbs_per_100g']),
        fiberG: _d(row['fiber_per_100g']),
        sodiumMg: _d(row['sodium_mg']),
        ediblePct: parseNum(row['edible_portion_pct']) ?? 100,
        densityGPerMl: parseNum(row['density_g_per_ml']) ?? 1,
        isFeatured: row['is_featured'] == true,
        isActive: row['is_active'] != false,
        allergenIds: _allergenSet(row['ingredient_allergens']),
      );
}

class IngredientCategory {
  const IngredientCategory({required this.id, required this.name});
  final int id;
  final String name;
}

class IngredientForm {
  const IngredientForm({
    this.id,
    this.nameVi = '',
    this.nameEn = '',
    this.categoryId,
    this.kcal,
    this.proteinG,
    this.fatG,
    this.carbsG,
    this.fiberG = 0,
    this.sodiumMg,
    this.ediblePct = 100,
    this.densityGPerMl = 1,
    this.isFeatured = false,
    this.allergenIds = const {},
  });

  factory IngredientForm.from(AdminIngredient a) => IngredientForm(
        id: a.id,
        nameVi: a.nameVi,
        nameEn: a.nameEn ?? '',
        categoryId: a.categoryId,
        kcal: a.kcal,
        proteinG: a.proteinG,
        fatG: a.fatG,
        carbsG: a.carbsG,
        fiberG: a.fiberG,
        sodiumMg: a.sodiumMg,
        ediblePct: a.ediblePct,
        densityGPerMl: a.densityGPerMl,
        isFeatured: a.isFeatured,
        allergenIds: a.allergenIds,
      );

  final String? id;
  final String nameVi;
  final String nameEn;
  final int? categoryId;
  final double? kcal;
  final double? proteinG;
  final double? fatG;
  final double? carbsG;
  final double fiberG;
  final double? sodiumMg;
  final double ediblePct;
  final double densityGPerMl;
  final bool isFeatured;
  final Set<int> allergenIds;

  /// copyWith không xoá được giá trị null (giữ giá trị cũ khi truyền null).
  IngredientForm copyWith({
    String? id,
    String? nameVi,
    String? nameEn,
    int? categoryId,
    double? kcal,
    double? proteinG,
    double? fatG,
    double? carbsG,
    double? fiberG,
    double? sodiumMg,
    double? ediblePct,
    double? densityGPerMl,
    bool? isFeatured,
    Set<int>? allergenIds,
  }) =>
      IngredientForm(
        id: id ?? this.id,
        nameVi: nameVi ?? this.nameVi,
        nameEn: nameEn ?? this.nameEn,
        categoryId: categoryId ?? this.categoryId,
        kcal: kcal ?? this.kcal,
        proteinG: proteinG ?? this.proteinG,
        fatG: fatG ?? this.fatG,
        carbsG: carbsG ?? this.carbsG,
        fiberG: fiberG ?? this.fiberG,
        sodiumMg: sodiumMg ?? this.sodiumMg,
        ediblePct: ediblePct ?? this.ediblePct,
        densityGPerMl: densityGPerMl ?? this.densityGPerMl,
        isFeatured: isFeatured ?? this.isFeatured,
        allergenIds: allergenIds ?? this.allergenIds,
      );

  /// Tham số cho admin_save_ingredient (api-contract 7.3).
  Map<String, Object?> toParams() {
    final en = nameEn.trim();
    return {
      'p_name_vi': nameVi.trim(),
      'p_category_id': categoryId,
      'p_calories_per_100g': kcal,
      'p_protein_per_100g': proteinG,
      'p_fat_per_100g': fatG,
      'p_carbs_per_100g': carbsG,
      'p_fiber_per_100g': fiberG,
      'p_sodium_mg': sodiumMg,
      'p_edible_portion_pct': ediblePct,
      'p_density_g_per_ml': densityGPerMl,
      if (en.isNotEmpty) 'p_name_en': en,
      'p_is_featured': isFeatured,
      'p_allergen_ids': allergenIds.toList()..sort(),
      if (id != null) 'p_id': id,
    };
  }
}

enum DeleteOutcome {
  deleted,
  deactivated;

  /// Đọc `action` của admin_delete_ingredient.
  static DeleteOutcome parse(Object? j) =>
      j is Map && j['action'] == 'deactivated'
          ? DeleteOutcome.deactivated
          : DeleteOutcome.deleted;
}
