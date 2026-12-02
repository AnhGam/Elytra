import 'dart:async';
import 'dart:io';

import 'package:elytra/main.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Lỗi khi đọc/ghi món yêu thích.
sealed class FavoriteException implements Exception {
  const FavoriteException();
}

/// Mất mạng / quá thời gian chờ.
class FavoriteOffline extends FavoriteException {
  const FavoriteOffline();
}

/// Lỗi khác.
class FavoriteFailed extends FavoriteException {
  const FavoriteFailed();
}

/// Quy lỗi về [FavoriteException]; trả null khi là lỗi trùng (đã thích rồi),
/// nghĩa là coi như thành công.
Object? mapFavoriteError(Object e) {
  if (e is FavoriteException) return e;
  if (e is PostgrestException) {
    // 23505: trùng khoá; '409': postgrest đặt mã HTTP vào code khi body không phải JSON.
    // So đúng mã, không tìm chuỗi con (UUID trong details có thể chứa "409").
    if (e.code == '23505' || e.code == '409') return null;
  }
  if (e is SocketException || e is TimeoutException) {
    return const FavoriteOffline();
  }
  // ClientException (http/postgrest) nhận diện qua tên để khỏi import thêm gói.
  final s = e.toString();
  if (s.contains('SocketException') || s.contains('ClientException')) {
    return const FavoriteOffline();
  }
  return const FavoriteFailed();
}

/// Một dòng yêu thích; chỉ cần id món và thời điểm thích.
class FavoriteRow {
  const FavoriteRow({required this.recipeId, this.createdAt});
  final String recipeId;
  final DateTime? createdAt;
}

abstract class FavoritesRepository {
  /// Danh sách yêu thích, mới thích trước.
  Future<List<FavoriteRow>> fetch();

  /// Thích món; trùng coi như thành công.
  Future<void> add(String id);

  Future<void> remove(String id);
}

class SupabaseFavoritesRepository implements FavoritesRepository {
  static const _timeout = Duration(seconds: 15);

  @override
  Future<List<FavoriteRow>> fetch() async {
    try {
      final res = await supabase
          .from('user_favorite_recipes')
          .select('recipe_id, created_at')
          .order('created_at', ascending: false)
          .timeout(_timeout) as List;
      return [
        for (final r in res)
          if (r is Map && r['recipe_id'] is String)
            FavoriteRow(
              recipeId: r['recipe_id'] as String,
              createdAt: r['created_at'] is String
                  ? DateTime.tryParse(r['created_at'] as String)
                  : null,
            ),
      ];
    } catch (e) {
      throw mapFavoriteError(e) ?? const FavoriteFailed();
    }
  }

  @override
  Future<void> add(String id) async {
    try {
      await supabase
          .from('user_favorite_recipes')
          .insert({'recipe_id': id}).timeout(_timeout);
    } catch (e) {
      final m = mapFavoriteError(e);
      if (m != null) throw m;
    }
  }

  @override
  Future<void> remove(String id) async {
    try {
      await supabase
          .from('user_favorite_recipes')
          .delete()
          .eq('recipe_id', id)
          .timeout(_timeout);
    } catch (e) {
      throw mapFavoriteError(e) ?? const FavoriteFailed();
    }
  }
}

final FavoritesRepository favoritesRepo = SupabaseFavoritesRepository();
