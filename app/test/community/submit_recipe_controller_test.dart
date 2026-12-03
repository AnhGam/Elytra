import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/draft_rules.dart';
import 'package:elytra/features/community/image_rules.dart';
import 'package:elytra/features/community/my_recipes_store.dart';
import 'package:elytra/features/community/submit_recipe_controller.dart';
import 'package:elytra/features/meal_logs/meal_log_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/community_fixtures.dart';
import '../helpers/fake_community_repository.dart';

/// Nháp hợp lệ đủ 3 bước.
RecipeDraft validDraft({String? id, String? imageUrl}) => RecipeDraft(
      id: id,
      title: 'Trứng chiên cà chua',
      category: 'mon_man',
      imageUrl: imageUrl,
      ingredients: [di('a', 150, IngredientUnit.g), di('b', 200, IngredientUnit.g)],
      steps: const [DraftStep(key: 0, description: 'Đánh trứng')],
    );

PickedImage jpg([int size = 10]) =>
    PickedImage(name: 'a.jpg', bytes: Uint8List(size));

FoodHit hit(String id) => FoodHit(
      id: id,
      kind: FoodKind.ingredient,
      name: 'Nguyên liệu $id',
      per100: const Macros(kcal: 100, proteinG: 10, carbsG: 10, fatG: 5),
    );

MyRecipe mine(String id, String title) =>
    MyRecipe(id: id, title: title, status: RecipeStatus.pending);

void main() {
  late FakeCommunityRepository repo;
  late MyRecipesStore store;
  late SubmitRecipeController c;

  setUp(() {
    repo = FakeCommunityRepository();
    store = MyRecipesStore(repo: repo);
    c = SubmitRecipeController(repo: repo, store: store, retryDelay: Duration.zero);
  });

  tearDown(() {
    c.dispose();
    store.dispose();
  });

  /// Nạp nháp hợp lệ vào controller tạo mới.
  void fill() => c.update((_) => validDraft());

  test('S1 goTo: tạo mới không nhảy qua bước lỗi; sửa thì nhảy tự do', () async {
    // Nháp trống: bước 1 lỗi nên không tới được bước 3
    expect(c.goTo(2), isFalse);
    expect(c.step, 0);
    expect(c.errors.keys, containsAll(['title', 'category']));

    // Bước 1 hợp lệ, bước 2 chưa đủ nguyên liệu: dừng ở bước 2
    c.update((d) => d.copyWith(title: 'Trứng chiên', category: 'mon_man'));
    expect(c.errors, isEmpty);
    expect(c.goTo(2), isFalse);
    expect(c.step, 1);
    expect(c.errors['ingredients'], 'Cần ít nhất 2 nguyên liệu');

    // Lùi luôn được
    expect(c.goTo(0), isTrue);
    expect(c.step, 0);

    // Sửa món: nhảy tự do dù nháp lỗi
    repo.drafts['x'] = const RecipeDraft(id: 'x', title: 'a');
    final edit = SubmitRecipeController(repo: repo, store: store, editId: 'x');
    addTearDown(edit.dispose);
    await edit.load();
    expect(edit.phase, SubmitPhase.editing);
    expect(edit.dirty, isFalse);
    expect(edit.goTo(2), isTrue);
    expect(edit.step, 2);
  });

  test('S2 ảnh > 5 MB: imageError, không gọi upload, draft.imageUrl null', () async {
    await c.setImage(jpg(kMaxImageBytes + 1));
    expect(c.imageError, 'Ảnh lớn hơn 5 MB');
    expect(repo.uploadCalls, 0);
    expect(c.draft.imageUrl, isNull);

    await c.setImage(PickedImage(name: 'a.gif', bytes: Uint8List(10)));
    expect(c.imageError, 'Chỉ nhận ảnh JPG, PNG hoặc WebP');
    expect(repo.uploadCalls, 0);
  });

  test('S3 upload lỗi: imageError, không có URL', () async {
    repo.failOnce['uploadImage'] = const SocketException('x');
    await c.setImage(jpg());
    expect(repo.uploadCalls, 1);
    expect(c.imageError, isNotNull);
    expect(c.draft.imageUrl, isNull);
    expect(c.phase, SubmitPhase.editing);

    // Chọn lại thành công thì hết lỗi
    await c.setImage(jpg());
    expect(c.imageError, isNull);
    expect(c.draft.imageUrl, 'https://x/user-recipe-images/u/2.jpg');
  });

  test('S4 đổi ảnh xoá ảnh cũ vừa upload; ảnh của món đang sửa không xoá', () async {
    await c.setImage(jpg());
    await c.setImage(jpg());
    expect(repo.deleteImageCalls, ['https://x/user-recipe-images/u/1.jpg']);
    c.removeImage();
    expect(c.draft.imageUrl, isNull);
    expect(repo.deleteImageCalls.length, 2);
    expect(repo.deleteImageCalls.last, 'https://x/user-recipe-images/u/2.jpg');

    // Món đang sửa: ảnh gốc giữ nguyên khi đổi / xoá / bỏ nháp
    repo.drafts['x'] = validDraft(id: 'x', imageUrl: 'https://x/goc.jpg');
    final edit = SubmitRecipeController(repo: repo, store: store, editId: 'x');
    addTearDown(edit.dispose);
    await edit.load();
    repo.deleteImageCalls.clear();
    await edit.setImage(jpg()); // u/3.jpg thay ảnh gốc
    expect(repo.deleteImageCalls, isEmpty);
    edit.discard(); // ảnh mới tải trong phiên bị xoá
    expect(repo.deleteImageCalls, ['https://x/user-recipe-images/u/3.jpg']);
    edit.removeImage();
    expect(repo.deleteImageCalls.length, 2);
    repo.deleteImageCalls.clear();
    edit.update((d) => d.copyWith(imageUrl: 'https://x/goc.jpg'));
    edit.removeImage();
    expect(repo.deleteImageCalls, isEmpty);
  });

  test('S5 VALIDATION_ERROR hint=servings → step 0, errors[servings]', () async {
    fill();
    c.goTo(2);
    repo.failOnce['submit'] = const FieldFailure(field: 'servings', step: 0);
    await c.submit();
    expect(c.step, 0);
    expect(c.errors['servings'], 'Khẩu phần từ 1 đến 20');
    expect(c.showFieldBanner, isTrue);
    expect(c.phase, SubmitPhase.editing);

    // Sửa đúng ô thì lỗi và banner biến mất
    c.update((d) => d.copyWith(servings: 3));
    expect(c.errors, isEmpty);
    expect(c.showFieldBanner, isFalse);
  });

  test('S5b PostgrestException hint=title qua mapCommunityError', () async {
    fill();
    repo.failOnce['submit'] =
        const PostgrestException(message: 'VALIDATION_ERROR', hint: 'title');
    await c.submit();
    expect(c.step, 0);
    expect(c.errors, {'title': 'Tên món cần 3–120 ký tự'});
  });

  test('S6 bấm 2 lần chỉ 1 request', () async {
    fill();
    repo.submitGate = Completer();
    final first = c.submit();
    unawaited(c.submit());
    await pumpEventQueue();
    expect(repo.submitCalls.length, 1);
    expect(c.phase, SubmitPhase.submitting);
    unawaited(c.submit());
    await pumpEventQueue();
    expect(repo.submitCalls.length, 1);
    repo.submitGate!.complete();
    await first;
    expect(c.phase, SubmitPhase.done);
  });

  test('S7 lỗi mạng khi tạo mới, có id mới cùng tên → done (không gửi lại)', () async {
    final old = mine('old', 'Món khác');
    repo.mine = [old];
    await store.refresh();
    fill();
    repo.failOnce['submit'] = const SocketException('x');
    repo.mineAfter = [
      MyRecipe(id: 'new', title: 'Trứng chiên cà chua', status: RecipeStatus.pending, kcal: 188),
      old,
    ];
    await c.submit();
    expect(c.phase, SubmitPhase.done);
    expect(c.recovered, isTrue);
    expect(c.result!.id, 'new');
    expect(c.result!.kcal, 188);
    expect(repo.submitCalls.length, 1);
  });

  test('S7b lỗi mạng khi gửi trong lúc có lần tải Món của tôi chạy dở (bản cũ) → đối chiếu '
      'đọc danh sách mới, thấy món vừa tạo', () async {
    final old = mine('old', 'Món khác');
    final created =
        MyRecipe(id: 'new', title: 'Trứng chiên cà chua', status: RecipeStatus.pending, kcal: 188);
    repo.mine = [old];
    await store.refresh(); // lần gọi 1
    fill();
    repo.submitGate = Completer();
    repo.failOnce['submit'] = const SocketException('x');
    final f = c.submit();
    await pumpEventQueue();
    // Trong lúc chờ gửi: một lần tải khác bắt đầu (lần gọi 2), đọc bản cũ, về muộn
    final stale = Completer<void>();
    repo.myRecipesGateForCall[2] = stale;
    repo.mineByCall[2] = [old];
    final staleRefresh = store.refresh();
    // Món thật ra đã được tạo; lần đọc mới thấy nó
    repo.mine = [created, old];
    repo.submitGate!.complete();
    await pumpEventQueue();
    stale.complete();
    await f;
    await staleRefresh;
    expect(c.phase, SubmitPhase.done);
    expect(c.recovered, isTrue);
    expect(c.result!.id, 'new');
    expect(c.submitError, isNull);
    expect(repo.submitCalls.length, 1);
    // Kết quả cũ về muộn không ghi đè danh sách mới
    expect(store.ids, contains('new'));
  });

  test('S8 lỗi mạng, chỉ có món cũ trùng tên → editing + lỗi "Chưa gửi được…"', () async {
    final old = mine('old', 'Trứng chiên cà chua');
    repo.mine = [old];
    await store.refresh();
    fill();
    repo.failOnce['submit'] = const SocketException('x');
    repo.mineAfter = [old];
    await c.submit();
    expect(c.phase, SubmitPhase.editing);
    expect(c.submitError, 'Chưa gửi được. Kiểm tra mạng rồi thử lại');
    expect(repo.submitCalls.length, 1);
  });

  test('S8b đang kiểm: tải lại tới khi có mạng, phase checking', () async {
    await store.refresh();
    fill();
    repo.failOnce['submit'] = const SocketException('x');
    repo.myRecipesGate = Completer();
    final f = c.submit();
    await pumpEventQueue();
    expect(c.phase, SubmitPhase.checking);
    expect(c.busy, isTrue);
    repo.failOnce['myRecipes'] = const SocketException('x');
    repo.myRecipesGate!.complete();
    await f;
    // Lần đầu lỗi, lần sau đọc được: không có món mới → mở khoá
    expect(repo.myRecipesCalls, greaterThanOrEqualTo(3));
    expect(c.phase, SubmitPhase.editing);
    expect(c.submitError, kSubmitNetworkError);
  });

  test('S8c sửa món gặp lỗi mạng: chỉ mở khoá, không đọc lại Món của tôi', () async {
    repo.drafts['x'] = validDraft(id: 'x');
    final edit = SubmitRecipeController(repo: repo, store: store, editId: 'x');
    addTearDown(edit.dispose);
    await edit.load();
    repo.failOnce['submit'] = const SocketException('x');
    await edit.submit();
    expect(edit.phase, SubmitPhase.editing);
    expect(edit.submitError, kSubmitNetworkError);
    expect(repo.myRecipesCalls, 0);
    expect(repo.submitCalls.single.id, 'x');
  });

  test('S9 INGREDIENT_NOT_FOUND: kiểm lại, đánh dấu dòng, về bước 2, khoá gửi', () async {
    fill();
    c.goTo(2);
    repo.failOnce['submit'] = const IngredientUnavailable();
    repo.active = {'a': hit('a')};
    await c.submit();
    expect(repo.activeCalls, 1);
    expect(c.step, 1);
    expect(
      c.draft.ingredients.where((i) => i.unavailable).map((i) => i.ingredientId),
      ['b'],
    );
    expect(canSubmit(c.draft), isFalse);

    // Gửi lại khi còn dòng ngừng dùng: không gọi server
    await c.submit();
    expect(repo.submitCalls.length, 1);
  });

  test('S9c INGREDIENT_NOT_FOUND khi repo trả cả dòng đã tắt (admin): đánh dấu đúng dòng',
      () async {
    fill();
    repo.failOnce['submit'] = const IngredientUnavailable();
    repo.ingredientRows = [
      for (final (id, on) in [('a', true), ('b', false)])
        {
          'id': id,
          'name_vi': 'Nguyên liệu $id',
          'calories_per_100g': 100,
          'protein_per_100g': 10,
          'fat_per_100g': 5,
          'carbs_per_100g': 10,
          'is_active': on,
        },
    ];
    await c.submit();
    expect(c.step, 1);
    expect(
      c.draft.ingredients.where((i) => i.unavailable).map((i) => i.ingredientId),
      ['b'],
    );
    expect(c.errors['ingredients'], isNull);
  });

  test('S9b INGREDIENT_NOT_FOUND mà mọi dòng vẫn hoạt động → lỗi chung ở bước 2', () async {
    fill();
    repo.failOnce['submit'] = const IngredientUnavailable();
    repo.active = {'a': hit('a'), 'b': hit('b')};
    await c.submit();
    expect(c.step, 1);
    expect(c.errors['ingredients'], isNotNull);
    expect(hasUnavailable(c.draft), isFalse);
  });

  test('S10 RATE_LIMITED giữ nháp', () async {
    fill();
    final before = c.draft;
    repo.failOnce['submit'] = const RateLimited();
    await c.submit();
    expect(c.lastFailure, isA<RateLimited>());
    expect(c.phase, SubmitPhase.editing);
    expect(identical(c.draft, before), isTrue);
    expect(c.submitError, isNull);
  });

  test('S11 thành công: store.upsert, result là số server', () async {
    fill();
    await c.setImage(jpg());
    repo.submitResult = SubmitResult.fromJson(submitResultJson);
    await c.submit();
    expect(c.phase, SubmitPhase.done);
    expect(c.result!.kcal, 285);
    expect(c.result!.allergenIds, [1, 2]);
    expect(store.items.first.id, 'r1');
    expect(store.items.first.title, 'Trứng chiên cà chua');
    expect(repo.submitCalls.single.imageUrl, 'https://x/user-recipe-images/u/1.jpg');
    // Ảnh đã thuộc về món: bỏ màn không xoá ảnh
    c.discard();
    expect(repo.deleteImageCalls, isEmpty);
  });

  group('báo hàng chờ đổi (badge admin)', () {
    late int changed;
    late MyRecipesStore s2;
    late SubmitRecipeController c2;
    setUp(() {
      changed = 0;
      s2 = MyRecipesStore(repo: repo, onSubmissionsChanged: () => changed++);
      c2 = SubmitRecipeController(repo: repo, store: s2, retryDelay: Duration.zero);
    });
    tearDown(() {
      c2.dispose();
      s2.dispose();
    });

    test('S11b gửi món mới thành công → báo 1 lần', () async {
      c2.update((_) => validDraft());
      repo.submitResult = SubmitResult.fromJson(submitResultJson);
      await c2.submit();
      expect(c2.phase, SubmitPhase.done);
      expect(changed, 1);
    });

    test('S11c gửi lại món đang sửa → báo', () async {
      repo.drafts['x'] = validDraft(id: 'x');
      final edit = SubmitRecipeController(repo: repo, store: s2, editId: 'x');
      addTearDown(edit.dispose);
      await edit.load();
      repo.submitResult = SubmitResult.fromJson(submitResultJson);
      await edit.submit();
      expect(edit.phase, SubmitPhase.done);
      expect(changed, 1);
    });

    test('S11d lỗi mạng nhưng món đã tạo (recovered) → vẫn báo; lỗi thật → không', () async {
      repo.mine = const [];
      c2.update((_) => validDraft());
      repo.failOnce['submit'] = const SocketException('x');
      repo.mineAfter = [
        MyRecipe(id: 'new', title: 'Trứng chiên cà chua', status: RecipeStatus.pending),
      ];
      await c2.submit();
      expect(c2.recovered, isTrue);
      expect(changed, 1);

      final c3 = SubmitRecipeController(repo: repo, store: s2, retryDelay: Duration.zero);
      addTearDown(c3.dispose);
      c3.update((_) => validDraft());
      repo.failOnce['submit'] = const RateLimited();
      await c3.submit();
      expect(changed, 1);
    });
  });

  test('S12 nháp: thêm trùng nguyên liệu thì sửa dòng cũ; bước sắp xếp lại', () {
    c.addOrUpdateIngredient(di('a', 100, IngredientUnit.g));
    c.addOrUpdateIngredient(di('b', 50, IngredientUnit.ml));
    c.addOrUpdateIngredient(di('a', 300, IngredientUnit.g));
    expect(c.draft.ingredients.map((i) => i.amount), [300, 50]);
    c.removeIngredient(0);
    expect(c.draft.ingredients.single.ingredientId, 'b');

    c.addStep();
    c.addStep();
    final keys = c.draft.steps.map((s) => s.key).toList();
    expect(keys.toSet().length, 3);
    c.reorderSteps(0, 2); // kéo bước đầu xuống cuối
    expect(c.draft.steps.map((s) => s.key), [keys[1], keys[2], keys[0]]);
    c.removeStep(1);
    expect(c.draft.steps.map((s) => s.key), [keys[1], keys[0]]);
    expect(c.dirty, isTrue);
  });

  test('S13 removeImage → imageUrl null (withoutImage)', () {
    c.update((d) => d.copyWith(imageUrl: 'https://x/a.jpg', title: 'abc'));
    c.removeImage();
    expect(c.draft.imageUrl, isNull);
    expect(c.draft.title, 'abc');
  });

  test('S14 tải nháp lỗi: loadFailed với lỗi đã map', () async {
    repo.failOnce['loadDraft'] = const RecipeLocked();
    final edit = SubmitRecipeController(repo: repo, store: store, editId: 'x');
    addTearDown(edit.dispose);
    await edit.load();
    expect(edit.phase, SubmitPhase.loadFailed);
    expect(edit.lastFailure, isA<RecipeLocked>());
  });
}
