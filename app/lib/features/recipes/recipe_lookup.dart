// Tra món theo id: catalog trước, `fetchDetail` cho id còn thiếu.
// Dùng cho khôi phục lịch sử chat và danh sách Yêu thích.
import 'recipe.dart';
import 'recipe_catalog.dart';
import 'recipe_repository.dart';

sealed class LookupResult {
  const LookupResult();
}

class LookupFound extends LookupResult {
  const LookupFound(this.recipe);

  final Recipe recipe;
}

/// Món không còn trên Elytra.
class LookupGone extends LookupResult {
  const LookupGone();
}

/// Tải món thất bại (có thể thử lại).
class LookupFailed extends LookupResult {
  const LookupFailed();
}

class RecipeLookup {
  RecipeLookup({required this.catalog, required this.repo});

  final RecipeCatalog catalog;
  final RecipeRepository repo;

  List<Allergen> get allergens => catalog.allergens;

  /// Mỗi id gọi `fetchDetail` tối đa một lần; lỗi của một id không ảnh hưởng id khác.
  Future<Map<String, LookupResult>> resolve(Iterable<String> ids) async {
    final unique = ids.toSet();
    await catalog.ensureLoaded();
    final byId = {for (final r in catalog.recipes) r.id: r};
    final out = <String, LookupResult>{};
    final missing = <String>[];
    for (final id in unique) {
      final r = byId[id];
      if (r != null) {
        out[id] = LookupFound(r);
      } else {
        missing.add(id);
      }
    }
    final fetched = await Future.wait(missing.map((id) async {
      try {
        final d = await repo.fetchDetail(id);
        return d == null ? const LookupGone() : LookupFound(d.recipe);
      } catch (_) {
        return const LookupFailed();
      }
    }));
    for (var i = 0; i < missing.length; i++) {
      out[missing[i]] = fetched[i];
    }
    return out;
  }
}
