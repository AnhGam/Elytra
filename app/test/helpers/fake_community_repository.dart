import 'dart:async';
import 'dart:typed_data';

import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/community_repository.dart';
import 'package:elytra/features/community/draft_builder.dart';
import 'package:elytra/features/meal_logs/meal_log_models.dart';

/// Bản giả của [CommunityRepository] dùng trong test.
class FakeCommunityRepository implements CommunityRepository {
  /// Dòng `list_community_recipes` theo trang (từ 1); trang thiếu = rỗng.
  Map<int, List<Map<String, dynamic>>> communityRows = {};

  /// Dữ liệu `myRecipes` trả về.
  List<MyRecipe> mine = [];

  /// Nếu đặt, `myRecipes` từ lần gọi thứ 2 trả danh sách này.
  List<MyRecipe>? mineAfter;

  Map<String, RecipeDraft> drafts = {};
  Map<String, FoodHit> active = {};

  /// Nếu đặt: `activeIngredients` đọc dòng `ingredients` thô (như admin, có cả
  /// dòng `is_active = false`) thay cho [active].
  List<Map<String, dynamic>>? ingredientRows;
  SubmitResult? submitResult;

  /// Lỗi ném một lần theo tên hàm (`listCommunity`, `submit`, `deleteMine`, ...).
  final Map<String, Object> failOnce = {};

  final List<RecipeDraft> submitCalls = [];
  final List<String> deleteCalls = [];
  final List<String> deleteImageCalls = [];
  int listCalls = 0;
  int myRecipesCalls = 0;
  int uploadCalls = 0;
  int activeCalls = 0;

  /// Nếu đặt, `submit` chờ đến khi gate hoàn tất.
  Completer<void>? submitGate;

  /// Nếu đặt, `myRecipes` chờ đến khi gate hoàn tất.
  Completer<void>? myRecipesGate;

  /// Nếu đặt, `listCommunity` chờ đến khi gate hoàn tất.
  Completer<void>? listGate;

  void _fail(String op) {
    final err = failOnce.remove(op);
    if (err != null) throw err;
  }

  @override
  Future<CommunityPage> listCommunity({required int page, int pageSize = 20}) async {
    listCalls++;
    final g = listGate;
    if (g != null) await g.future;
    _fail('listCommunity');
    return CommunityPage.fromRows(communityRows[page] ?? const []);
  }

  @override
  Future<SubmitResult> submit(RecipeDraft d) async {
    submitCalls.add(d);
    final g = submitGate;
    if (g != null) await g.future;
    _fail('submit');
    return submitResult ?? SubmitResult.fromJson({'id': 'new', 'status': 'pending'});
  }

  @override
  Future<void> deleteMine(String id) async {
    deleteCalls.add(id);
    _fail('deleteMine');
  }

  @override
  Future<List<MyRecipe>> myRecipes() async {
    myRecipesCalls++;
    final g = myRecipesGate;
    if (g != null) await g.future;
    _fail('myRecipes');
    final after = mineAfter;
    return List.of(myRecipesCalls >= 2 && after != null ? after : mine);
  }

  @override
  Future<RecipeDraft> loadDraft(String id) async {
    _fail('loadDraft');
    final d = drafts[id];
    if (d == null) throw StateError('no draft $id');
    return d;
  }

  @override
  Future<Map<String, FoodHit>> activeIngredients(List<String> ids) async {
    activeCalls++;
    _fail('activeIngredients');
    final rows = ingredientRows;
    if (rows != null) {
      return activeHitsFromRows([
        for (final r in rows)
          if (ids.contains('${r['id']}')) r,
      ]);
    }
    return {
      for (final id in ids)
        if (active[id] != null) id: active[id]!,
    };
  }

  @override
  Future<String> uploadImage(Uint8List bytes, String ext) async {
    uploadCalls++;
    _fail('uploadImage');
    return 'https://x/user-recipe-images/u/$uploadCalls.$ext';
  }

  @override
  Future<void> deleteImage(String publicUrl) async {
    deleteImageCalls.add(publicUrl);
  }
}
