import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/main.dart';

/// Gọi lần lượt từng trang cho tới khi đủ `total_count` (của dòng đầu trang 1),
/// trang cuối ngắn hơn [pageSize], hoặc đủ [maxPages] trang. Lọc trùng theo `id`
/// (món được duyệt giữa lúc tải làm lệch trang), giữ dòng gặp trước; điều kiện
/// "đủ total_count" tính theo số dòng đã nhận, trước khi lọc trùng.
Future<List<Map<String, dynamic>>> fetchAllPages(
  Future<List<Map<String, dynamic>>> Function(int page) fetchPage, {
  int pageSize = 100,
  int maxPages = 10,
}) async {
  final out = <Map<String, dynamic>>[];
  final seen = <Object?>{};
  int? total;
  var received = 0;
  for (var page = 1; page <= maxPages; page++) {
    final rows = await fetchPage(page);
    if (page == 1 && rows.isNotEmpty) {
      final t = rows.first['total_count'];
      total = t is num ? t.toInt() : (t is String ? int.tryParse(t.trim()) : null);
    }
    received += rows.length;
    for (final r in rows) {
      if (seen.add(r['id'])) out.add(r);
    }
    if (rows.length < pageSize) break;
    if (total != null && received >= total) break;
  }
  return out;
}

/// Nguồn dữ liệu cho các màn hình món ăn (có thể thay bằng bản giả khi test).
abstract class RecipeRepository {
  Future<List<Recipe>> fetchAll();
  Future<RecipeDetail?> fetchDetail(String id);
  Future<UserNutritionProfile?> fetchProfile();
  Future<List<Allergen>> fetchAllergens();
  Future<Set<int>> fetchUserAllergenIds();
  Future<void> saveUserAllergenIds(Set<int> ids);
}

final _uuidRe = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

/// Bản dùng Supabase. Không giữ trạng thái; constructor không chạm `supabase`
/// (widget test dựng app khi chưa khởi tạo Supabase).
class SupabaseRecipeRepository implements RecipeRepository {
  SupabaseRecipeRepository();

  String get _uid => supabase.auth.currentUser!.id;

  @override
  Future<List<Recipe>> fetchAll() async {
    final rows = await fetchAllPages((page) async {
      final r = await supabase.rpc('search_recipes',
          params: {'p_page': page, 'p_page_size': 100}) as List;
      return [for (final x in r) Map<String, dynamic>.from(x as Map)];
    });
    return [for (final r in rows) Recipe.fromSearchRow(r)];
  }

  @override
  Future<RecipeDetail?> fetchDetail(String id) async {
    if (!_uuidRe.hasMatch(id)) return null; // id rác: khỏi gọi mạng
    final row = await supabase
        .from('recipes')
        .select('*, recipe_ingredients(*), recipe_allergens(allergen_id, via_condiment)')
        .eq('id', id)
        .eq('is_verified', true)
        .maybeSingle();
    return row == null ? null : RecipeDetail.fromRow(row);
  }

  @override
  Future<UserNutritionProfile?> fetchProfile() async {
    final row = await supabase
        .from('profiles')
        .select('target_calories, target_protein_g, target_carbs_g, target_fat_g, target_fiber_g, full_name, gender, age, height_cm, weight_kg, activity_level, goal, bmi, dietary_preference')
        .eq('id', _uid)
        .maybeSingle();
    return row == null ? null : UserNutritionProfile.fromRow(row);
  }

  @override
  Future<List<Allergen>> fetchAllergens() async {
    final rows =
        await supabase.from('allergens').select('id, name_vi, description').order('id');
    return [for (final r in rows) Allergen.fromRow(r)];
  }

  @override
  Future<Set<int>> fetchUserAllergenIds() async {
    final rows = await supabase
        .from('user_allergens')
        .select('allergen_id')
        .eq('user_id', _uid);
    return {for (final r in rows) (r['allergen_id'] as num).toInt()};
  }

  @override
  Future<void> saveUserAllergenIds(Set<int> ids) async {
    final uid = _uid;
    final table = supabase.from('user_allergens');
    if (ids.isEmpty) {
      // Xóa hết; không dùng not-in với danh sách rỗng.
      await table.delete().eq('user_id', uid);
      return;
    }
    await table
        .delete()
        .eq('user_id', uid)
        .not('allergen_id', 'in', ids.toList());
    await table.upsert([
      for (final id in ids) {'user_id': uid, 'allergen_id': id},
    ]);
  }
}

final recipeRepo = SupabaseRecipeRepository();
