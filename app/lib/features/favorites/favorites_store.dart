import 'dart:async';

import 'package:flutter/foundation.dart';

import 'favorites_repository.dart';

enum FavoritesStatus { idle, loading, ready, offline, failed }

/// Nguồn sự thật duy nhất cho món yêu thích, dùng chung mọi màn để nút tim luôn khớp.
class FavoritesStore extends ChangeNotifier {
  FavoritesStore({required this.repo, Stream<String?>? userIdChanges}) {
    _sub = userIdChanges?.listen((id) {
      // Lần đầu thấy user (trước đó null) không xoá: tránh huỷ lượt tải đang chạy.
      if (id == null || (_lastUserId != null && id != _lastUserId)) clear();
      _lastUserId = id;
    });
  }

  final FavoritesRepository repo;
  StreamSubscription<String?>? _sub;
  String? _lastUserId;
  bool _disposed = false;

  FavoritesStatus _status = FavoritesStatus.idle;
  List<String> _ids = const []; // mới thích trước
  final Set<String> _busy = {};
  Future<void>? _flight;
  int _generation = 0; // tăng mỗi lần clear để bỏ kết quả về muộn

  FavoritesStatus get status => _status;
  /// Chỉ đọc: nơi gọi không sửa được trạng thái của store.
  List<String> get ids => List.unmodifiable(_ids);
  int get count => _ids.length;
  bool isFavorite(String id) => _ids.contains(id);
  bool isBusy(String id) => _busy.contains(id);

  /// Chỉ tải khi `idle`, `offline` hoặc `failed`; gọi trùng dùng chung Future.
  Future<void> ensureLoaded() {
    final running = _flight;
    if (running != null) return running;
    if (_status == FavoritesStatus.ready || _status == FavoritesStatus.loading) {
      return Future.value();
    }
    return _load();
  }

  /// Tải lại; không ném lỗi (lỗi ghi vào [status], giữ [ids] cũ).
  Future<void> refresh() => _flight ?? _load();

  Future<void> _load() {
    final gen = _generation;
    if (_status != FavoritesStatus.ready) {
      _status = FavoritesStatus.loading;
      _notify();
    }
    late final Future<void> f;
    f = () async {
      try {
        final rows = await repo.fetch();
        if (gen != _generation) return;
        final seen = <String>{};
        final fetched = [
          for (final r in rows)
            if (seen.add(r.recipeId)) r.recipeId,
        ];
        // Id đang busy giữ trạng thái lạc quan hiện tại, bất kể kết quả tải.
        final keepOn = [for (final id in _busy) if (_ids.contains(id)) id];
        _ids = [
          for (final id in keepOn)
            if (!seen.contains(id)) id,
          for (final id in fetched)
            if (!_busy.contains(id) || _ids.contains(id)) id,
        ];
        _status = FavoritesStatus.ready;
      } catch (e) {
        if (gen != _generation) return;
        _status = e is FavoriteOffline ? FavoritesStatus.offline : FavoritesStatus.failed;
      }
      _notify();
    }()
        .whenComplete(() {
      if (identical(_flight, f)) _flight = null;
    });
    _flight = f;
    return f;
  }

  /// Đổi trạng thái thích ngay (lạc quan) rồi gọi repo. Lỗi thì trả lại như cũ và
  /// ném [FavoriteException]. Id đang có request thì bỏ qua.
  Future<void> toggle(String id) async {
    if (_busy.contains(id)) return;
    final gen = _generation;
    final index = _ids.indexOf(id);
    final wasFavorite = index >= 0;
    _busy.add(id);
    _ids = wasFavorite
        ? [for (final x in _ids) if (x != id) x]
        : [id, ..._ids];
    _notify();
    try {
      if (wasFavorite) {
        await repo.remove(id);
      } else {
        await repo.add(id);
      }
    } catch (e) {
      if (gen != _generation) return;
      // Chỉ hoàn tác id này, không đụng các thay đổi khác (seed) trong lúc chờ.
      if (wasFavorite) {
        final next = [..._ids];
        next.insert(index.clamp(0, next.length), id);
        _ids = next;
      } else {
        _ids = [for (final x in _ids) if (x != id) x];
      }
      _busy.remove(id);
      _notify();
      final m = mapFavoriteError(e);
      throw m is FavoriteException ? m : const FavoriteFailed();
    }
    if (gen != _generation) return;
    _busy.remove(id);
    _notify();
  }

  /// Cập nhật theo `is_favorite` của server; bỏ qua id đang busy. Lần tải đầy đủ
  /// sau đó ghi đè toàn bộ.
  void seed(Map<String, bool> flags) {
    var next = _ids;
    var changed = false;
    flags.forEach((id, fav) {
      if (_busy.contains(id)) return;
      final has = next.contains(id);
      if (fav && !has) {
        next = [id, ...next];
        changed = true;
      } else if (!fav && has) {
        next = [for (final x in next) if (x != id) x];
        changed = true;
      }
    });
    if (!changed) return;
    _ids = next;
    _notify();
  }

  /// Về trạng thái ban đầu (đăng xuất / đổi user); kết quả của request cũ bị bỏ.
  void clear() {
    _generation++;
    _ids = const [];
    _busy.clear();
    _flight = null;
    _status = FavoritesStatus.idle;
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
