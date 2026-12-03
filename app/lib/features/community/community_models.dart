// Model cho công thức cộng đồng, "Món của tôi" và nháp form đóng góp.
import 'package:elytra/features/meal_logs/meal_log_models.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_search_controller.dart';

/// Danh mục chọn được khi đóng góp (không có `gia_vi_an_kem`).
final kSubmitCategories = kCategoryLabels.keys.toList(growable: false);

/// Đọc số từ num hoặc String (NUMERIC có thể về dạng chuỗi); hỏng -> null.
double? parseNum(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim());
  return null;
}

int _int(Object? v) => parseNum(v)?.toInt() ?? 0;
double _d(Object? v) => parseNum(v) ?? 0;

/// Chuỗi ISO -> DateTime UTC; hỏng/null -> null.
DateTime? parseUtc(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toUtc() : null;

enum RecipeStatus {
  pending,
  approved,
  rejected;

  /// Giá trị lạ -> pending.
  static RecipeStatus parse(Object? v) => switch (v) {
        'approved' => RecipeStatus.approved,
        'rejected' => RecipeStatus.rejected,
        _ => RecipeStatus.pending,
      };
}

enum IngredientUnit {
  g,
  ml;

  String get apiValue => name;

  /// Giá trị lạ hoặc null -> g.
  static IngredientUnit parse(Object? v) =>
      v == 'ml' ? IngredientUnit.ml : IngredientUnit.g;
}

class CommunityRecipe {
  const CommunityRecipe({
    required this.id,
    required this.title,
    this.slug = '',
    this.imageUrl,
    required this.category,
    required this.servings,
    required this.prepMinutes,
    required this.cookMinutes,
    required this.difficulty,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.authorName,
    this.submittedAt,
  });

  final String id;
  final String title;
  final String slug;
  final String? imageUrl;
  final String category;
  final int servings;
  final int prepMinutes;
  final int cookMinutes;
  final Difficulty difficulty;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final String authorName;
  final DateTime? submittedAt;

  /// Không phải Map hoặc thiếu id/title -> null.
  static CommunityRecipe? fromRow(Object? row) {
    if (row is! Map) return null;
    final id = row['id'];
    final title = row['title'];
    if (id == null || title is! String) return null;
    final author = row['author_name'];
    return CommunityRecipe(
      id: '$id',
      title: title,
      slug: row['slug'] is String ? row['slug'] as String : '',
      imageUrl: row['image_url'] is String ? row['image_url'] as String : null,
      category: row['category'] is String ? row['category'] as String : '',
      servings: _int(row['servings']),
      prepMinutes: _int(row['prep_time_minutes']),
      cookMinutes: _int(row['cook_time_minutes']),
      difficulty: Difficulty.fromApi(
          row['difficulty'] is String ? row['difficulty'] as String : null),
      kcal: _d(row['calories_per_serving']),
      proteinG: _d(row['protein_g_per_serving']),
      fatG: _d(row['fat_g_per_serving']),
      carbsG: _d(row['carbs_g_per_serving']),
      authorName:
          author is String && author.trim().isNotEmpty ? author : 'Người dùng Elytra',
      submittedAt: parseUtc(row['submitted_at']),
    );
  }

  Recipe toRecipe() => Recipe(
        id: id,
        title: title,
        slug: slug,
        imageUrl: imageUrl,
        category: category,
        cuisine: '',
        servings: servings,
        prepMinutes: prepMinutes,
        cookMinutes: cookMinutes,
        difficulty: difficulty,
        kcal: kcal,
        proteinG: proteinG,
        carbsG: carbsG,
        fatG: fatG,
        fiberG: 0,
        sodiumMg: 0,
      );
}

class CommunityPage {
  const CommunityPage({required this.items, required this.totalCount});

  final List<CommunityRecipe> items;
  final int totalCount;

  /// totalCount lấy từ dòng đầu; thiếu thì bằng số dòng đọc được.
  static CommunityPage fromRows(List rows) {
    final items = [
      for (final r in rows)
        ?CommunityRecipe.fromRow(r),
    ];
    final first = rows.isNotEmpty && rows.first is Map ? rows.first as Map : null;
    final total = parseNum(first?['total_count'])?.toInt();
    return CommunityPage(items: items, totalCount: total ?? items.length);
  }
}

class MyRecipe {
  const MyRecipe({
    required this.id,
    required this.title,
    this.imageUrl,
    required this.status,
    this.rejectReason,
    this.submittedAt,
    this.reviewedAt,
    this.kcal,
  });

  final String id;
  final String title;
  final String? imageUrl;
  final RecipeStatus status;
  final String? rejectReason;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final double? kcal;

  static MyRecipe? fromRow(Object? row) {
    if (row is! Map) return null;
    final id = row['id'];
    final title = row['title'];
    if (id == null || title is! String) return null;
    return MyRecipe(
      id: '$id',
      title: title,
      imageUrl: row['image_url'] is String ? row['image_url'] as String : null,
      status: RecipeStatus.parse(row['status']),
      rejectReason:
          row['reject_reason'] is String ? row['reject_reason'] as String : null,
      submittedAt: parseUtc(row['submitted_at']),
      reviewedAt: parseUtc(row['reviewed_at']),
      kcal: parseNum(row['calories_per_serving']),
    );
  }
}

class DraftIngredient {
  const DraftIngredient({
    this.ingredientId,
    required this.name,
    required this.amount,
    required this.unit,
    required this.per100,
    this.densityGPerMl,
    this.unavailable = false,
  });

  final String? ingredientId;
  final String name;
  final double amount;
  final IngredientUnit unit;
  final Macros per100;
  final double? densityGPerMl;

  /// Nguyên liệu đã ngừng dùng: chặn gửi cho tới khi thay hoặc xoá.
  final bool unavailable;

  DraftIngredient copyWith({
    String? ingredientId,
    String? name,
    double? amount,
    IngredientUnit? unit,
    Macros? per100,
    double? densityGPerMl,
    bool? unavailable,
  }) =>
      DraftIngredient(
        ingredientId: ingredientId ?? this.ingredientId,
        name: name ?? this.name,
        amount: amount ?? this.amount,
        unit: unit ?? this.unit,
        per100: per100 ?? this.per100,
        densityGPerMl: densityGPerMl ?? this.densityGPerMl,
        unavailable: unavailable ?? this.unavailable,
      );
}

class DraftStep {
  const DraftStep({required this.key, this.title = '', this.description = ''});

  /// Duy nhất trong nháp, dùng làm ValueKey cho ReorderableListView.
  final int key;
  final String title;
  final String description;

  DraftStep copyWith({String? title, String? description}) => DraftStep(
        key: key,
        title: title ?? this.title,
        description: description ?? this.description,
      );
}

class RecipeDraft {
  const RecipeDraft({
    this.id,
    this.title = '',
    this.category,
    this.description = '',
    this.servings = 2,
    this.prepMinutes = 15,
    this.cookMinutes = 30,
    this.difficulty = Difficulty.easy,
    this.imageUrl,
    this.ingredients = const [],
    this.steps = const [],
    this.rejectReason,
  });

  final String? id;
  final String title;
  final String? category;
  final String description;
  final int servings;
  final int prepMinutes;
  final int cookMinutes;
  final Difficulty difficulty;
  final String? imageUrl;
  final List<DraftIngredient> ingredients;
  final List<DraftStep> steps;
  final String? rejectReason;

  RecipeDraft copyWith({
    String? id,
    String? title,
    String? category,
    String? description,
    int? servings,
    int? prepMinutes,
    int? cookMinutes,
    Difficulty? difficulty,
    String? imageUrl,
    List<DraftIngredient>? ingredients,
    List<DraftStep>? steps,
    String? rejectReason,
  }) =>
      RecipeDraft(
        id: id ?? this.id,
        title: title ?? this.title,
        category: category ?? this.category,
        description: description ?? this.description,
        servings: servings ?? this.servings,
        prepMinutes: prepMinutes ?? this.prepMinutes,
        cookMinutes: cookMinutes ?? this.cookMinutes,
        difficulty: difficulty ?? this.difficulty,
        imageUrl: imageUrl ?? this.imageUrl,
        ingredients: ingredients ?? this.ingredients,
        steps: steps ?? this.steps,
        rejectReason: rejectReason ?? this.rejectReason,
      );

  /// Bản sao không có ảnh ([copyWith] không đặt được `imageUrl` về null).
  RecipeDraft withoutImage() => RecipeDraft(
        id: id,
        title: title,
        category: category,
        description: description,
        servings: servings,
        prepMinutes: prepMinutes,
        cookMinutes: cookMinutes,
        difficulty: difficulty,
        ingredients: ingredients,
        steps: steps,
        rejectReason: rejectReason,
      );

  /// Tham số cho RPC submit_recipe (api-contract 6.1).
  Map<String, Object?> toParams() {
    final desc = description.trim();
    return {
      'p_title': title.trim(),
      'p_category': category,
      'p_servings': servings,
      'p_ingredients': [
        for (final i in ingredients)
          {
            'ingredient_id': i.ingredientId,
            'amount': i.amount,
            'unit': i.unit.apiValue,
          },
      ],
      'p_instructions': [
        for (final s in steps)
          {
            if (s.title.trim().isNotEmpty) 'title': s.title.trim(),
            'description': s.description.trim(),
          },
      ],
      if (desc.isNotEmpty) 'p_description': desc,
      'p_prep_time_minutes': prepMinutes,
      'p_cook_time_minutes': cookMinutes,
      'p_difficulty': difficulty.name,
      if (imageUrl != null) 'p_image_url': imageUrl,
      if (id != null) 'p_recipe_id': id,
    };
  }
}

/// Số liệu server tính sau khi gửi.
class SubmitResult {
  const SubmitResult({
    required this.id,
    required this.status,
    required this.servings,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.allergenIds,
  });

  final String id;
  final RecipeStatus status;
  final int servings;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final List<int> allergenIds;

  static SubmitResult fromJson(Object? j) {
    if (j is! Map) throw const FormatException('submit_recipe: phản hồi không hợp lệ');
    return SubmitResult(
      id: '${j['id']}',
      status: RecipeStatus.parse(j['status']),
      servings: _int(j['servings']),
      kcal: _d(j['calories_per_serving']),
      proteinG: _d(j['protein_g_per_serving']),
      fatG: _d(j['fat_g_per_serving']),
      carbsG: _d(j['carbs_g_per_serving']),
      allergenIds: [
        if (j['allergens'] is List)
          for (final a in j['allergens'] as List)
            if (parseNum(a) != null) parseNum(a)!.toInt(),
      ],
    );
  }
}
