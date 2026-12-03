import 'dart:async';

import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/my_recipes_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_community_repository.dart';

MyRecipe mr(String id, RecipeStatus s) => MyRecipe(id: id, title: 'M $id', status: s);

void main() {
  late FakeCommunityRepository repo;
  late MyRecipesStore store;

  setUp(() {
    repo = FakeCommunityRepository()
      ..mine = [
        mr('p', RecipeStatus.pending),
        mr('r', RecipeStatus.rejected),
        mr('ok', RecipeStatus.approved),
      ];
    store = MyRecipesStore(repo: repo);
  });
  tearDown(() => store.dispose());

  test('S1 đếm chờ / từ chối', () async {
    expect(store.status, MyRecipesStatus.idle);
    await store.ensureLoaded();
    await store.ensureLoaded();
    expect(repo.myRecipesCalls, 1);
    expect(store.status, MyRecipesStatus.ready);
    expect(store.pendingCount, 1);
    expect(store.rejectedCount, 1);
    expect(store.ids, {'p', 'r', 'ok'});
  });

  test('S2 xoá món đã duyệt → RECIPE_LOCKED: tải lại và ném tiếp', () async {
    await store.ensureLoaded();
    repo.failOnce['deleteMine'] = const RecipeLocked();
    await expectLater(store.delete('ok'), throwsA(isA<RecipeLocked>()));
    expect(repo.myRecipesCalls, 2);
  });

  test('xoá thành công bỏ dòng; upsert thêm đầu / thay cùng id', () async {
    await store.ensureLoaded();
    await store.delete('p');
    expect(store.ids, {'r', 'ok'});
    store.upsert(mr('n', RecipeStatus.pending));
    expect(store.items.first.id, 'n');
    store.upsert(MyRecipe(id: 'r', title: 'Mới', status: RecipeStatus.pending));
    expect(store.items.where((e) => e.id == 'r').single.title, 'Mới');
    expect(store.items.length, 3);
  });

  test('S2b báo hàng chờ đổi: upsert và xoá thành công; xoá lỗi thì không', () async {
    var changed = 0;
    final s = MyRecipesStore(repo: repo, onSubmissionsChanged: () => changed++);
    addTearDown(s.dispose);
    await s.ensureLoaded();
    s.upsert(mr('n', RecipeStatus.pending));
    expect(changed, 1);
    await s.delete('p');
    expect(changed, 2);
    repo.failOnce['deleteMine'] = const RecipeLocked();
    await expectLater(s.delete('ok'), throwsA(isA<RecipeLocked>()));
    expect(changed, 2);
  });

  test('S2c refresh(force): gửi request mới, kết quả của lần chạy dở về muộn bị bỏ', () async {
    await store.ensureLoaded(); // lần gọi 1
    final stale = Completer<void>();
    repo.myRecipesGateForCall[2] = stale;
    repo.mineByCall[2] = [mr('p', RecipeStatus.pending)];
    final f2 = store.refresh(); // lần gọi 2, chạy dở
    expect(identical(store.refresh(), f2), isTrue); // không force: dùng chung
    repo.mineByCall[3] = [mr('moi', RecipeStatus.pending), mr('p', RecipeStatus.pending)];
    await store.refresh(force: true); // lần gọi 3
    expect(repo.myRecipesCalls, 3);
    expect(store.ids, {'moi', 'p'});
    stale.complete();
    await f2;
    expect(store.ids, {'moi', 'p'});
  });

  test('S3 đổi user xoá sạch, kết quả muộn của user cũ bị bỏ', () async {
    final c = StreamController<String?>();
    final s = MyRecipesStore(repo: repo, userIdChanges: c.stream);
    addTearDown(() {
      s.dispose();
      c.close();
    });
    c.add('u1');
    await Future<void>.delayed(Duration.zero);
    final gate = repo.myRecipesGate = Completer<void>();
    final f = s.ensureLoaded();
    c.add('u2');
    await Future<void>.delayed(Duration.zero);
    expect(s.status, MyRecipesStatus.idle);
    gate.complete();
    await f;
    expect(s.items, isEmpty);
    expect(s.status, MyRecipesStatus.idle);
  });

  test('lỗi tải → error', () async {
    repo.failOnce['myRecipes'] = const NetworkFailure();
    await store.ensureLoaded();
    expect(store.status, MyRecipesStatus.error);
  });

  test('S4 refresh lỗi khi đã có danh sách: giữ items, status ready, refreshFailed', () async {
    repo.mine = [MyRecipe(id: 'a', title: 'Món A', status: RecipeStatus.pending)];
    await store.refresh();
    repo.failOnce['myRecipes'] = const NetworkFailure();
    await store.refresh();
    expect(store.status, MyRecipesStatus.ready);
    expect(store.items.single.id, 'a');
    expect(store.refreshFailed, isTrue);
    await store.refresh();
    expect(store.refreshFailed, isFalse);
  });
}
