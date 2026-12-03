import 'package:flutter/foundation.dart';

import 'community_models.dart';
import 'community_repository.dart';

enum FeedStatus { loading, ready, empty, error }

/// Danh sách công thức cộng đồng, phân trang theo `total_count`.
class CommunityFeed extends ChangeNotifier {
  CommunityFeed({required this.repo, this.pageSize = 20});

  final CommunityRepository repo;
  final int pageSize;

  FeedStatus _status = FeedStatus.loading;
  List<CommunityRecipe> _items = const [];
  int _total = 0;
  int _page = 0; // trang đã tải xong gần nhất
  bool _loadingMore = false;
  bool _moreFailed = false;
  bool _disposed = false;
  int _seq = 0; // bỏ kết quả của lượt tải đầu đã bị lượt mới thay

  FeedStatus get status => _status;
  List<CommunityRecipe> get items => List.unmodifiable(_items);
  bool get hasMore => _items.length < _total;
  bool get loadingMore => _loadingMore;
  bool get moreFailed => _moreFailed;

  /// Tải trang 1; hiện trạng thái loading (xoá danh sách cũ).
  Future<void> loadFirst() {
    _status = FeedStatus.loading;
    _items = const [];
    _total = 0;
    _page = 0;
    _moreFailed = false;
    _notify();
    return _fetchFirst();
  }

  /// Tải lại trang 1, giữ danh sách cũ tới khi có kết quả.
  Future<void> refresh() => _fetchFirst();

  Future<void> _fetchFirst() async {
    final seq = ++_seq;
    _loadingMore = false; // loadMore đang chạy sẽ bị bỏ kết quả, không còn ai reset cờ
    try {
      final p = await repo.listCommunity(page: 1, pageSize: pageSize);
      if (seq != _seq) return;
      _items = p.items;
      _total = p.totalCount;
      _page = 1;
      _moreFailed = false;
      _loadingMore = false;
      _status = _items.isEmpty ? FeedStatus.empty : FeedStatus.ready;
    } catch (_) {
      if (seq != _seq) return;
      // refresh lỗi khi đã có dữ liệu: giữ danh sách, không chuyển sang lỗi
      if (_items.isEmpty) _status = FeedStatus.error;
    }
    _notify();
  }

  /// Bỏ qua nếu đang tải hoặc hết trang. Lỗi: `moreFailed`, giữ danh sách.
  Future<void> loadMore() async {
    if (_loadingMore || !hasMore || _status != FeedStatus.ready) return;
    final seq = _seq;
    _loadingMore = true;
    _moreFailed = false;
    _notify();
    try {
      final p = await repo.listCommunity(page: _page + 1, pageSize: pageSize);
      if (seq != _seq) return;
      final seen = {for (final r in _items) r.id};
      _items = [
        ..._items,
        for (final r in p.items)
          if (seen.add(r.id)) r,
      ];
      _total = p.totalCount;
      _page++;
      // Trang trả rỗng mà vẫn thiếu so với total_count: dừng để khỏi gọi lặp.
      if (p.items.isEmpty) _total = _items.length;
    } catch (_) {
      if (seq != _seq) return;
      _moreFailed = true;
    }
    _loadingMore = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
