import 'package:flutter/foundation.dart';

import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/admin/admin_repository.dart';

enum QueueStatus { loading, ready, empty, error }

/// Kết quả màn chi tiết trả về hàng chờ qua `context.pop(...)`.
/// Back thường (null): hàng chờ không đổi.
sealed class ReviewOutcome {
  const ReviewOutcome();
}

/// Đã duyệt / từ chối: bỏ món khỏi hàng chờ, hiện snackbar.
class Reviewed extends ReviewOutcome {
  const Reviewed(this.id, this.approved, this.title);
  final String id;
  final bool approved;
  final String title;
}

/// Món không còn chờ duyệt (người khác đã xử lý, hoặc đã bị xoá): bỏ khỏi hàng chờ.
class Gone extends ReviewOutcome {
  const Gone(this.id);
  final String id;
}

/// Món đã đổi (người gửi vừa gửi bản mới): thay dòng trong hàng chờ.
class Updated extends ReviewOutcome {
  const Updated(this.recipe);
  final PendingRecipe recipe;
}

/// Dòng hàng chờ dựng lại từ bản chi tiết mới đọc; tác giả lấy từ [base].
PendingRecipe pendingFromDetail(ReviewDetail d, PendingRecipe base) => PendingRecipe(
      id: d.id,
      title: d.title,
      category: d.category,
      servings: d.servings,
      imageUrl: d.imageUrl,
      kcal: d.kcal,
      proteinG: d.proteinG,
      fatG: d.fatG,
      carbsG: d.carbsG,
      authorName: base.authorName,
      submittedAtRaw: d.submittedAtRaw,
      submittedAt: base.copyWith(submittedAtRaw: d.submittedAtRaw).submittedAt,
      rejectReason: d.rejectReason,
      aiReview: d.aiReview,
    );

/// Hàng chờ duyệt: gửi trước hiện trước, phân trang theo `total_count`.
///
/// Bỏ món tại chỗ ([remove]) làm các trang sau trên server dịch lên, nên
/// [_consumed] (vị trí trên server của món kế tiếp chưa tải) giảm theo và
/// [loadMore] tải trang chứa vị trí đó, bỏ món trùng.
class ReviewQueue extends ChangeNotifier {
  ReviewQueue({required this.repo, this.pageSize = 20});

  final AdminRepository repo;
  final int pageSize;

  QueueStatus _status = QueueStatus.loading;
  List<PendingRecipe> _items = const [];
  int _total = 0;
  int _consumed = 0;
  bool _loadingMore = false;
  bool _moreFailed = false;
  bool _refreshFailed = false;
  bool _disposed = false;
  int _seq = 0;

  QueueStatus get status => _status;
  List<PendingRecipe> get items => List.unmodifiable(_items);
  int get totalCount => _total;
  bool get hasMore => _items.length < _total;
  bool get loadingMore => _loadingMore;
  bool get moreFailed => _moreFailed;

  /// Lần tải lại gần nhất lỗi trong khi đã có danh sách (danh sách giữ nguyên).
  bool get refreshFailed => _refreshFailed;

  /// Lỗi của lần tải gần nhất (để màn hình nhận ra FORBIDDEN).
  Object? lastError;

  Future<void> loadFirst() {
    _status = QueueStatus.loading;
    _items = const [];
    _total = 0;
    _consumed = 0;
    _moreFailed = false;
    _notify();
    return _fetchFirst();
  }

  /// Tải lại trang 1, giữ danh sách cũ nếu lỗi.
  Future<void> refresh() => _fetchFirst();

  Future<void> _fetchFirst() async {
    final seq = ++_seq;
    _loadingMore = false;
    try {
      final p = await repo.pending(page: 1, pageSize: pageSize);
      if (seq != _seq) return;
      _items = p.items;
      _total = p.totalCount;
      _consumed = pageSize;
      _moreFailed = false;
      _refreshFailed = false;
      lastError = null;
      _status = _items.isEmpty ? QueueStatus.empty : QueueStatus.ready;
    } catch (e) {
      if (seq != _seq) return;
      lastError = e;
      if (_items.isEmpty) {
        _status = QueueStatus.error;
      } else {
        _refreshFailed = true;
      }
    }
    _notify();
  }

  Future<void> loadMore() async {
    if (_loadingMore || !hasMore || _status != QueueStatus.ready) return;
    final seq = _seq;
    final page = _consumed ~/ pageSize + 1;
    _loadingMore = true;
    _moreFailed = false;
    _notify();
    try {
      final p = await repo.pending(page: page, pageSize: pageSize);
      if (seq != _seq) return;
      final seen = {for (final r in _items) r.id};
      _items = [
        ..._items,
        for (final r in p.items)
          if (seen.add(r.id)) r,
      ];
      _total = p.totalCount;
      _consumed = page * pageSize;
      // Trang rỗng mà vẫn thiếu so với total_count: dừng để khỏi gọi lặp.
      if (p.items.isEmpty) _total = _items.length;
    } catch (e) {
      if (seq != _seq) return;
      lastError = e;
      _moreFailed = true;
    }
    _loadingMore = false;
    _notify();
  }

  /// Bỏ món đã xử lý khỏi danh sách, giảm [totalCount].
  void remove(String id) {
    final before = _items.length;
    _items = [for (final r in _items) if (r.id != id) r];
    if (_items.length == before) return;
    if (_total > 0) _total--;
    if (_consumed > 0) _consumed--;
    if (_items.isEmpty && !hasMore) _status = QueueStatus.empty;
    _notify();
  }

  /// Thay dòng có cùng id (giữ vị trí).
  void replace(PendingRecipe p) {
    if (!_items.any((r) => r.id == p.id)) return;
    _items = [for (final r in _items) r.id == p.id ? p : r];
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
