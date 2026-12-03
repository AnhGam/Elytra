// Nguồn dữ liệu cộng đồng: danh sách, Món của tôi, gửi / xoá món, ảnh.
import 'dart:typed_data';

import 'package:elytra/features/meal_logs/meal_log_models.dart';
import 'package:elytra/main.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'community_errors.dart';
import 'community_models.dart';
import 'draft_builder.dart';
import 'image_rules.dart';

const _bucket = 'user-recipe-images';

abstract class CommunityRepository {
  Future<CommunityPage> listCommunity({required int page, int pageSize = 20});
  Future<SubmitResult> submit(RecipeDraft d);
  Future<void> deleteMine(String id);
  Future<List<MyRecipe>> myRecipes();
  Future<RecipeDraft> loadDraft(String id);

  /// Chỉ trả nguyên liệu đang hoạt động (RLS lọc nguyên liệu đã tắt).
  Future<Map<String, FoodHit>> activeIngredients(List<String> ids);

  /// Tải ảnh lên thư mục của mình, trả URL công khai.
  Future<String> uploadImage(Uint8List bytes, String ext);

  /// Chỉ xoá ảnh trong thư mục của mình; mọi lỗi đều nuốt.
  Future<void> deleteImage(String publicUrl);
}

/// Bản dùng Supabase; constructor không chạm `supabase`.
class SupabaseCommunityRepository implements CommunityRepository {
  SupabaseCommunityRepository();

  String get _uid => supabase.auth.currentUser!.id;

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } catch (e, st) {
      Error.throwWithStackTrace(mapCommunityError(e), st);
    }
  }

  @override
  Future<CommunityPage> listCommunity({required int page, int pageSize = 20}) =>
      _guard(() async {
        final rows = await supabase.rpc('list_community_recipes',
            params: {'p_page': page, 'p_page_size': pageSize}) as List;
        return CommunityPage.fromRows(rows);
      });

  @override
  Future<SubmitResult> submit(RecipeDraft d) => _guard(() async {
        final r = await supabase.rpc('submit_recipe', params: d.toParams());
        return SubmitResult.fromJson(r);
      });

  @override
  Future<void> deleteMine(String id) => _guard(() async {
        await supabase.rpc('delete_my_recipe', params: {'p_recipe_id': id});
      });

  @override
  Future<List<MyRecipe>> myRecipes() => _guard(() async {
        final rows = await supabase
            .from('recipes')
            .select(
                'id, title, image_url, status, reject_reason, submitted_at, reviewed_at, calories_per_serving')
            .eq('created_by', _uid)
            .order('submitted_at', ascending: false);
        return [
          for (final r in rows) ?MyRecipe.fromRow(r),
        ];
      });

  @override
  Future<RecipeDraft> loadDraft(String id) => _guard(() async {
        final row =
            await supabase.from('recipes').select().eq('id', id).maybeSingle();
        if (row == null) throw const RecipeNotFound();
        final ing = await supabase
            .from('recipe_ingredients')
            .select()
            .eq('recipe_id', id);
        final rows = [for (final r in ing) Map<String, dynamic>.from(r)];
        final ids = [
          for (final r in rows)
            if (r['ingredient_id'] != null) '${r['ingredient_id']}',
        ];
        final active = await activeIngredients(ids);
        return buildDraft(Map<String, dynamic>.from(row), rows, active);
      });

  @override
  Future<Map<String, FoodHit>> activeIngredients(List<String> ids) =>
      _guard(() async {
        if (ids.isEmpty) return <String, FoodHit>{};
        final rows = await supabase
            .from('ingredients')
            .select(
                'id, name_vi, calories_per_100g, protein_per_100g, fat_per_100g, carbs_per_100g, density_g_per_ml')
            .inFilter('id', ids);
        final out = <String, FoodHit>{};
        for (final r in rows) {
          final h = FoodHit.fromRow(Map<String, dynamic>.from(r), FoodKind.ingredient);
          out[h.id] = h;
        }
        return out;
      });

  @override
  Future<String> uploadImage(Uint8List bytes, String ext) => _guard(() async {
        final path = imagePath(_uid, DateTime.now().millisecondsSinceEpoch, ext);
        final bucket = supabase.storage.from(_bucket);
        await bucket.uploadBinary(path, bytes,
            fileOptions: FileOptions(contentType: contentTypeFor(ext)));
        return bucket.getPublicUrl(path);
      });

  @override
  Future<void> deleteImage(String publicUrl) async {
    try {
      final marker = '/$_bucket/$_uid/';
      final at = publicUrl.indexOf(marker);
      if (at < 0) return;
      final name = publicUrl.substring(at + marker.length);
      if (name.isEmpty ||
          name.contains('/') ||
          name.contains('?') ||
          name.contains('#') ||
          name.contains('..')) {
        return;
      }
      await supabase.storage.from(_bucket).remove(['$_uid/$name']);
    } catch (_) {
      // nuốt mọi lỗi: ảnh mồ côi không ảnh hưởng người dùng
    }
  }
}

final communityRepo = SupabaseCommunityRepository();
