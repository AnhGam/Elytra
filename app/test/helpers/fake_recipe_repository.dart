import 'dart:async';

import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_repository.dart';

// Repository giả cho test: dữ liệu nằm trong các trường công khai.
class FakeRecipeRepository implements RecipeRepository {
  List<Recipe> recipes = [];
  Map<String, RecipeDetail> details = {};
  UserNutritionProfile? profile;
  List<Allergen> allergens = [];
  Set<int> userAllergenIds = {};
  // Khác null thì mọi hàm đều ném lỗi này.
  Object? failWith;
  // Khác null thì chỉ các hàm của catalog (món, hồ sơ, dị ứng) ném lỗi; fetchDetail vẫn chạy.
  Object? failCatalogWith;
  int fetchAllCalls = 0;
  int fetchProfileCalls = 0;
  // Khác null: fetchProfile chờ gate rồi mới trả kết quả (chụp hồ sơ lúc gọi).
  Completer<void>? profileGate;
  // Hồ sơ "lưu trên máy" trả về khi mất mạng.
  UserNutritionProfile? cached;
  // Ghi lại mỗi lần gọi fetchDetail; failDetail: các id luôn ném lỗi.
  List<String> detailCalls = [];
  Set<String> failDetail = {};

  Future<T> _run<T>(T Function() body) {
    final e = failWith;
    if (e != null) return Future.error(e);
    return Future.value(body());
  }

  Future<T> _runCatalog<T>(T Function() body) {
    final e = failCatalogWith;
    if (e != null) return Future.error(e);
    return _run(body);
  }

  @override
  Future<List<Recipe>> fetchAll() {
    fetchAllCalls++;
    return _runCatalog(() => List.of(recipes));
  }

  // Khác null: fetchDetail chờ gate rồi mới trả kết quả.
  Completer<void>? detailGate;

  @override
  Future<RecipeDetail?> fetchDetail(String id) async {
    detailCalls.add(id);
    final g = detailGate;
    if (g != null) await g.future;
    if (failDetail.contains(id)) throw Exception('detail $id');
    return _run(() => details[id]);
  }

  @override
  Future<UserNutritionProfile?> cachedProfile() async => cached;

  @override
  Future<UserNutritionProfile?> fetchProfile() async {
    fetchProfileCalls++;
    final snapshot = await _runCatalog(() => profile);
    if (profileGate != null) await profileGate!.future;
    return snapshot;
  }

  @override
  Future<List<Allergen>> fetchAllergens() =>
      _runCatalog(() => List.of(allergens));

  // Khác null: chặn trả kết quả tới khi complete (dựng thứ tự thời gian trong test).
  Completer<void>? userAllergenGate;
  Completer<void>? saveGate;

  @override
  Future<Set<int>> fetchUserAllergenIds() async {
    // Chụp giá trị lúc gọi, như server trả dữ liệu tại thời điểm đọc
    final snapshot = await _runCatalog(() => Set.of(userAllergenIds));
    if (userAllergenGate != null) await userAllergenGate!.future;
    return snapshot;
  }

  @override
  Future<void> saveUserAllergenIds(Set<int> ids) async {
    if (saveGate != null) await saveGate!.future;
    await _run(() => userAllergenIds = Set.of(ids));
  }
}
