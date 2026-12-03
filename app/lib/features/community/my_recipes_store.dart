import 'dart:async';

import 'package:flutter/widgets.dart';

import 'community_errors.dart';
import 'community_models.dart';
import 'community_repository.dart';

enum MyRecipesStatus { idle, loading, ready, error }

/// Nguồn dữ liệu duy nhất cho "Món của tôi"; xoá sạch khi đăng xuất / đổi user.
class MyRecipesStore extends ChangeNotifier {
  MyRecipesStore({required this.repo, Stream<String?>? userIdChanges, this.onSubmissionsChanged}) {
    _sub = userIdChanges?.listen((id) {
      if (id == null || (_lastUserId != null && id != _lastUserId)) _clear();
      _lastUserId = id;
    });
  }

  final CommunityRepository repo;

  /// Gọi sau khi gửi / gửi lại ([upsert]) hoặc xoá món thành công: hàng chờ
  /// duyệt có thể đã đổi (app nối vào `AdminGate.refreshPendingCount`).
  final VoidCallback? onSubmissionsChanged;
  StreamSubscription<String?>? _sub;
  String? _lastUserId;
  bool _disposed = false;

  MyRecipesStatus _status = MyRecipesStatus.idle;
  List<MyRecipe> _items = const [];
  Future<void>? _flight;
  int _generation = 0;

  bool _refreshFailed = false;

  MyRecipesStatus get status => _status;

  /// Lần tải lại gần nhất lỗi trong khi đã có danh sách: [status] vẫn `ready`,
  /// [items] giữ bản cũ. Xoá khi lần tải sau thành công.
  bool get refreshFailed => _refreshFailed;
  List<MyRecipe> get items => List.unmodifiable(_items);
  int get pendingCount =>
      _items.where((r) => r.status == RecipeStatus.pending).length;
  int get rejectedCount =>
      _items.where((r) => r.status == RecipeStatus.rejected).length;
  Set<String> get ids => {for (final r in _items) r.id};

  /// Chỉ tải khi chưa có dữ liệu (idle / error); gọi trùng dùng chung Future.
  Future<void> ensureLoaded() {
    final running = _flight;
    if (running != null) return running;
    if (_status == MyRecipesStatus.ready) return Future.value();
    return _load();
  }

  /// Tải lại; không ném lỗi (lỗi ghi vào [status], giữ [items] cũ).
  ///
  /// Mặc định dùng chung lần tải đang chạy. [force]: luôn gửi request mới và bỏ
  /// kết quả của lần đang chạy (có thể đã đọc trước một thay đổi vừa xảy ra), dùng
  /// khi cần chắc chắn đọc danh sách mới nhất (đối chiếu sau lỗi mạng khi gửi món).
  Future<void> refresh({bool force = false}) {
    if (!force) return _flight ?? _load();
    if (_flight != null) {
      _generation++;
      _flight = null;
    }
    return _load();
  }

  Future<void> _load() {
    final gen = _generation;
    if (_status != MyRecipesStatus.ready) {
      _status = MyRecipesStatus.loading;
      _notify();
    }
    late final Future<void> f;
    f = () async {
      try {
        final rows = await repo.myRecipes();
        if (gen != _generation) return;
        _items = rows;
        _status = MyRecipesStatus.ready;
        _refreshFailed = false;
      } catch (_) {
        if (gen != _generation) return;
        if (_status == MyRecipesStatus.ready) {
          _refreshFailed = true;
        } else {
          _status = MyRecipesStatus.error;
        }
      }
      _notify();
    }()
        .whenComplete(() {
      if (identical(_flight, f)) _flight = null;
    });
    _flight = f;
    return f;
  }

  /// Thêm vào đầu, hoặc thay dòng cùng id.
  void upsert(MyRecipe r) {
    final i = _items.indexWhere((x) => x.id == r.id);
    if (i >= 0) {
      _items = [..._items]..[i] = r;
    } else {
      _items = [r, ..._items];
    }
    _notify();
    onSubmissionsChanged?.call();
  }

  /// Thành công thì bỏ dòng. `RECIPE_LOCKED` thì tải lại rồi ném tiếp.
  Future<void> delete(String id) async {
    final gen = _generation;
    try {
      await repo.deleteMine(id);
    } on RecipeLocked {
      await refresh();
      rethrow;
    }
    if (gen != _generation) return;
    _items = [for (final r in _items) if (r.id != id) r];
    _notify();
    onSubmissionsChanged?.call();
  }

  void _clear() {
    _generation++;
    _items = const [];
    _flight = null;
    _status = MyRecipesStatus.idle;
    _refreshFailed = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}

/// Chia sẻ [MyRecipesStore] cho cây widget bên dưới.
class MyRecipesScope extends InheritedNotifier<MyRecipesStore> {
  const MyRecipesScope({super.key, required MyRecipesStore store, required super.child})
      : super(notifier: store);

  static MyRecipesStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MyRecipesScope>()?.notifier;

  static MyRecipesStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<MyRecipesScope>();
    if (scope == null) {
      throw FlutterError('MyRecipesScope.of() được gọi khi không có MyRecipesScope phía trên.');
    }
    return scope.notifier!;
  }
}
