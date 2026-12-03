// Nguồn dữ liệu admin: hàng chờ duyệt, AI chấm sẵn, quản lý nguyên liệu.
import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/main.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_models.dart';

abstract class AdminRepository {
  Future<bool> isAdmin();
  Future<PendingPage> pending({required int page, int pageSize = 20});
  Future<ReviewDetail> reviewDetail(String id);

  /// [submittedAtRaw] là chuỗi gốc `submitted_at` của bản đang xem.
  Future<void> review({
    required String id,
    required bool approve,
    required String submittedAtRaw,
    String? reason,
  });

  /// `null` khi AI lỗi / hết hạn mức (admin duyệt tay).
  Future<AiReview?> aiReview(String recipeId);
  Future<List<AdminIngredient>> ingredients();

  /// Bỏ nhóm 15 (món ăn sẵn).
  Future<List<IngredientCategory>> categories();
  Future<({String id, String code})> saveIngredient(IngredientForm f);
  Future<void> setActive(String id, bool active);
  Future<DeleteOutcome> deleteIngredient(String id);
}

/// Lỗi gọi Edge Function `recipe-review-assist` về CommunityFailure.
CommunityFailure mapAiError(Object e) {
  if (e is FunctionException) {
    return switch (e.status) {
      403 => const Forbidden(),
      404 => const RecipeNotFound(),
      409 => const RecipeNotPending(),
      401 => const UnknownFailure('UNAUTHORIZED'),
      final s => UnknownFailure('$s'),
    };
  }
  return mapCommunityError(e);
}

/// Bản dùng Supabase; constructor không chạm `supabase`.
class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository();

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } catch (e, st) {
      Error.throwWithStackTrace(mapCommunityError(e), st);
    }
  }

  @override
  Future<bool> isAdmin() => _guard(() async {
        final r = await supabase.rpc('is_admin');
        return r == true;
      });

  @override
  Future<PendingPage> pending({required int page, int pageSize = 20}) =>
      _guard(() async {
        final rows = await supabase.rpc('admin_list_pending_recipes',
            params: {'p_page': page, 'p_page_size': pageSize}) as List;
        return PendingPage.fromRows(rows);
      });

  @override
  Future<ReviewDetail> reviewDetail(String id) => _guard(() async {
        final row = await supabase
            .from('recipes')
            .select(
                '*, recipe_ingredients(ingredient_name_raw, amount, unit, order_index), recipe_allergens(allergen_id)')
            .eq('id', id)
            .maybeSingle();
        if (row == null) throw const RecipeNotFound();
        return ReviewDetail.fromRow(row);
      });

  @override
  Future<void> review({
    required String id,
    required bool approve,
    required String submittedAtRaw,
    String? reason,
  }) =>
      _guard(() async {
        await supabase.rpc('admin_review_recipe', params: {
          'p_recipe_id': id,
          'p_approve': approve,
          'p_submitted_at': submittedAtRaw,
          'p_reason': reason,
        });
      });

  @override
  Future<AiReview?> aiReview(String recipeId) async {
    try {
      final res = await supabase.functions
          .invoke('recipe-review-assist', body: {'recipe_id': recipeId});
      final data = res.data;
      return AiReview.fromJson(data is Map ? data['ai_review'] : null);
    } catch (e, st) {
      Error.throwWithStackTrace(mapAiError(e), st);
    }
  }

  @override
  Future<List<AdminIngredient>> ingredients() => _guard(() async {
        final rows = await supabase
            .from('ingredients')
            .select('*, ingredient_allergens(allergen_id)')
            .order('code');
        return [for (final r in rows) AdminIngredient.fromRow(r)];
      });

  @override
  Future<List<IngredientCategory>> categories() => _guard(() async {
        final rows = await supabase
            .from('ingredient_categories')
            .select('id, name_vi')
            .neq('id', 15)
            .order('display_order');
        return [
          for (final r in rows)
            IngredientCategory(id: (r['id'] as num).toInt(), name: '${r['name_vi']}'),
        ];
      });

  @override
  Future<({String id, String code})> saveIngredient(IngredientForm f) =>
      _guard(() async {
        final r = await supabase.rpc('admin_save_ingredient', params: f.toParams()) as Map;
        return (id: '${r['id']}', code: '${r['code']}');
      });

  @override
  Future<void> setActive(String id, bool active) => _guard(() async {
        await supabase.rpc('admin_set_ingredient_active',
            params: {'p_id': id, 'p_active': active});
      });

  @override
  Future<DeleteOutcome> deleteIngredient(String id) => _guard(() async {
        final r = await supabase.rpc('admin_delete_ingredient', params: {'p_id': id});
        return DeleteOutcome.parse(r);
      });
}

final adminRepo = SupabaseAdminRepository();
