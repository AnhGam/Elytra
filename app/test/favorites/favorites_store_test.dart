import 'dart:async';

import 'package:elytra/features/favorites/favorites_repository.dart';
import 'package:elytra/features/favorites/favorites_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_favorites_repository.dart';

void main() {
  late FakeFavoritesRepository repo;
  late FavoritesStore s;

  setUp(() {
    repo = FakeFavoritesRepository();
    s = FavoritesStore(repo: repo);
  });
  tearDown(() => s.dispose());

  test('tải: thứ tự mới thích trước, gọi trùng 1 request', () async {
    repo.rows = [FavoriteRow(recipeId: 'b'), FavoriteRow(recipeId: 'a')];
    await Future.wait([s.ensureLoaded(), s.ensureLoaded()]);
    expect(repo.calls.where((c) => c.$1 == 'fetch'), hasLength(1));
    expect(s.ids, ['b', 'a']);
    expect(s.count, 2);
    expect(s.status, FavoritesStatus.ready);
  });

  test('tải lỗi: offline/failed, giữ ids cũ khi refresh lỗi', () async {
    repo.failOnce['fetch'] = const FavoriteOffline();
    await s.ensureLoaded();
    expect(s.status, FavoritesStatus.offline);
    repo.rows = [FavoriteRow(recipeId: 'a')];
    await s.ensureLoaded();
    expect(s.status, FavoritesStatus.ready);
    repo.failOnce['fetch'] = StateError('x');
    await s.refresh();
    expect(s.status, FavoritesStatus.failed);
    expect(s.ids, ['a']);
  });

  test('refresh xong trước toggle: id đang busy giữ trạng thái lạc quan (thành công)', () async {
    await s.ensureLoaded();
    repo.gates['add'] = Completer();
    final f = s.toggle('x');
    await s.refresh(); // fetch trả rỗng, không chứa x
    expect(s.isFavorite('x'), isTrue);
    repo.gates['add']!.complete();
    await f;
    expect(s.isFavorite('x'), isTrue);
    expect(s.isBusy('x'), isFalse);
  });

  test('refresh xong trước toggle: toggle lỗi thì hoàn tác về trước đó', () async {
    await s.ensureLoaded();
    repo.gates['add'] = Completer();
    repo.failOnce['add'] = const FavoriteOffline();
    final f = s.toggle('x');
    final err = expectLater(f, throwsA(isA<FavoriteOffline>()));
    await s.refresh();
    expect(s.isFavorite('x'), isTrue);
    repo.gates['add']!.complete();
    await err;
    expect(s.isFavorite('x'), isFalse);
  });

  test('lượt tải về muộn không ghi đè lần bấm tim đã xong trong lúc tải', () async {
    repo.rows = [FavoriteRow(recipeId: 'a')];
    await s.ensureLoaded();
    repo.gates['fetch'] = Completer();
    final f = s.refresh(); // ảnh chụp server lúc này: chỉ có a
    await s.toggle('x'); // thích x xong trong lúc tải
    await s.toggle('a'); // bỏ thích a xong trong lúc tải
    repo.gates['fetch']!.complete();
    await f;
    expect(s.ids, ['x']);
    // Lần tải sau (bắt đầu sau khi bấm) lại theo server như thường.
    repo.rows = [FavoriteRow(recipeId: 'b')];
    await s.refresh();
    expect(s.ids, ['b']);
  });

  test('toggle lạc quan; lỗi thì rollback và ném', () async {
    await s.ensureLoaded();
    repo.failOnce['add'] = const FavoriteOffline();
    final f = s.toggle('x');
    expect(s.isFavorite('x'), isTrue);
    await expectLater(f, throwsA(isA<FavoriteOffline>()));
    expect(s.isFavorite('x'), isFalse);
    expect(s.isBusy('x'), isFalse);
  });

  test('thêm vào đầu danh sách; bỏ thích lỗi thì trả lại đúng vị trí', () async {
    repo.rows = [FavoriteRow(recipeId: 'b'), FavoriteRow(recipeId: 'a')];
    await s.ensureLoaded();
    await s.toggle('x');
    expect(s.ids, ['x', 'b', 'a']);
    repo.failOnce['remove'] = StateError('x');
    await expectLater(s.toggle('b'), throwsA(isA<FavoriteFailed>()));
    expect(s.ids, ['x', 'b', 'a']);
  });

  test('bấm nhanh 2 lần chỉ 1 request', () async {
    await s.ensureLoaded();
    repo.gate = Completer();
    final f1 = s.toggle('x');
    final f2 = s.toggle('x');
    repo.gate!.complete();
    await Future.wait([f1, f2]);
    expect(repo.calls.where((c) => c.$1 == 'add'), hasLength(1));
    expect(s.isFavorite('x'), isTrue);
  });

  test('toggle trước lần tải đầu vẫn chạy trên tập hiện có', () async {
    await s.toggle('x');
    expect(s.ids, ['x']);
    expect(repo.calls, [('add', 'x')]);
  });

  test('seed bỏ qua id đang busy', () async {
    await s.ensureLoaded();
    repo.gate = Completer();
    final f = s.toggle('x');
    s.seed({'x': false, 'y': true});
    expect(s.isFavorite('x'), isTrue);
    expect(s.isFavorite('y'), isTrue);
    repo.gate!.complete();
    await f;
  });

  test('seed chỉ báo khi có thay đổi; lần tải sau ghi đè hoàn toàn', () async {
    var n = 0;
    s.addListener(() => n++);
    s.seed({'a': false});
    expect(n, 0);
    s.seed({'a': true});
    expect(n, 1);
    repo.rows = [FavoriteRow(recipeId: 'b')];
    await s.ensureLoaded();
    expect(s.ids, ['b']);
  });

  test('đổi user: clear và bỏ kết quả về muộn', () async {
    final users = StreamController<String?>();
    final st = FavoritesStore(repo: repo, userIdChanges: users.stream);
    users.add('u1');
    await pumpEventQueue();
    repo.rows = [FavoriteRow(recipeId: 'a')];
    repo.gate = Completer();
    final f = st.ensureLoaded();
    users.add('u2');
    await pumpEventQueue();
    repo.gate!.complete();
    await f;
    expect(st.ids, isEmpty);
    expect(st.status, FavoritesStatus.idle);
    st.dispose();
    await users.close();
  });

  test('user đầu tiên không làm huỷ lượt tải đang chạy', () async {
    final users = StreamController<String?>();
    final st = FavoritesStore(repo: repo, userIdChanges: users.stream);
    repo.rows = [FavoriteRow(recipeId: 'a')];
    repo.gate = Completer();
    final f = st.ensureLoaded();
    users.add('u1');
    // Sự kiện user tới trong lúc fetch còn chờ
    await pumpEventQueue();
    expect(st.status, FavoritesStatus.loading);
    repo.gate!.complete();
    await f;
    expect(st.ids, ['a']);
    st.dispose();
    await users.close();
  });

  test('ids không cho sửa từ bên ngoài', () async {
    final repo = FakeFavoritesRepository()
      ..rows = [const FavoriteRow(recipeId: 'a')];
    final store = FavoritesStore(repo: repo);
    addTearDown(store.dispose);
    await store.ensureLoaded();
    expect(() => store.ids.add('x'), throwsUnsupportedError);
    await store.toggle('b');
    expect(() => store.ids.remove('a'), throwsUnsupportedError);
    expect(store.ids, ['b', 'a']);
  });

  test('đăng xuất (user null): xoá sạch', () async {
    final users = StreamController<String?>();
    final st = FavoritesStore(repo: repo, userIdChanges: users.stream);
    users.add('u1');
    repo.rows = [FavoriteRow(recipeId: 'a')];
    await st.ensureLoaded();
    expect(st.ids, ['a']);
    users.add(null);
    await pumpEventQueue();
    expect(st.ids, isEmpty);
    expect(st.status, FavoritesStatus.idle);
    st.dispose();
    await users.close();
  });

  test('clear khi toggle đang chờ: lỗi về sau không hoàn tác, không ném', () async {
    await s.ensureLoaded();
    repo.gate = Completer();
    repo.failOnce['add'] = const FavoriteOffline();
    final f = s.toggle('a');
    expect(s.isFavorite('a'), isTrue);
    s.clear();
    repo.gate!.complete();
    await f; // không ném
    expect(s.ids, isEmpty);
    expect(s.isBusy('a'), isFalse);
  });

  test('clear khi toggle đang chờ: thành công về sau không thêm lại', () async {
    await s.ensureLoaded();
    repo.gate = Completer();
    final f = s.toggle('a');
    s.clear();
    repo.gate!.complete();
    await f;
    expect(s.ids, isEmpty);
  });
}
