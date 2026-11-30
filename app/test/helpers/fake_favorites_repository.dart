import 'dart:async';

import 'package:elytra/features/favorites/favorites_repository.dart';

/// Bản giả của [FavoritesRepository] dùng trong test.
class FakeFavoritesRepository implements FavoritesRepository {
  /// Dữ liệu `fetch` trả về (mới thích trước).
  List<FavoriteRow> rows = [];

  /// Các lời gọi đã nhận: (thao tác, id); `fetch` có id rỗng.
  final List<(String op, String id)> calls = [];

  /// Lỗi ném một lần cho thao tác tương ứng (khoá `fetch` / `add` / `remove`).
  final Map<String, Object> failOnce = {};

  /// Nếu đặt, mọi lời gọi chờ đến khi gate hoàn tất.
  Completer<void>? gate;

  /// Gate riêng theo thao tác (khoá `fetch` / `add` / `remove`); ưu tiên hơn [gate].
  final Map<String, Completer<void>> gates = {};

  Future<void> _run(String op, String id) async {
    calls.add((op, id));
    final g = gates[op] ?? gate;
    if (g != null) await g.future;
    final err = failOnce.remove(op);
    if (err != null) throw err;
  }

  @override
  Future<List<FavoriteRow>> fetch() async {
    await _run('fetch', '');
    return List.of(rows);
  }

  @override
  Future<void> add(String id) => _run('add', id);

  @override
  Future<void> remove(String id) => _run('remove', id);
}
