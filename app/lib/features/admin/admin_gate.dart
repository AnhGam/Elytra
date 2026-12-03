import 'dart:async';

import 'package:flutter/widgets.dart';

enum AdminStatus { unknown, admin, notAdmin }

/// Cho biết tài khoản hiện tại có phải admin không (hiện tab Admin, chặn `/admin…`).
class AdminGate extends ChangeNotifier {
  AdminGate({
    required this.check,
    this.countPending,
    Stream<String?>? userIdChanges,
  }) {
    _sub = userIdChanges?.listen((id) {
      if (id == _lastUserId) return;
      _lastUserId = id;
      _generation++;
      _pendingCount = null;
      _failed = false;
      if (id == null) {
        _status = AdminStatus.notAdmin;
        _notify();
      } else {
        _status = AdminStatus.unknown;
        _notify();
        refresh();
      }
    });
  }

  final Future<bool> Function() check;
  final Future<int> Function()? countPending;
  StreamSubscription<String?>? _sub;
  String? _lastUserId;
  int _generation = 0;
  bool _disposed = false;

  AdminStatus _status = AdminStatus.unknown;
  bool _failed = false;
  int? _pendingCount;

  AdminStatus get status => _status;
  bool get isAdmin => _status == AdminStatus.admin;

  /// Lần kiểm gần nhất lỗi (trạng thái vẫn là [AdminStatus.unknown]).
  bool get failed => _failed;
  int? get pendingCount => _pendingCount;

  /// Kiểm lại quyền; không ném lỗi. Kết quả về muộn của user cũ bị bỏ.
  Future<void> refresh() async {
    final gen = _generation;
    bool admin;
    try {
      admin = await check();
    } catch (_) {
      if (gen != _generation) return;
      _failed = true;
      _notify();
      return;
    }
    if (gen != _generation) return;
    _failed = false;
    if (!admin) {
      _status = AdminStatus.notAdmin;
      _pendingCount = null;
      _notify();
      return;
    }
    _status = AdminStatus.admin;
    _notify();
    final count = countPending;
    if (count == null) return;
    int? n;
    try {
      n = await count();
    } catch (_) {
      n = null;
    }
    if (gen != _generation) return;
    _pendingCount = n;
    _notify();
  }

  /// Hàng chờ vừa tải / vừa duyệt xong: cập nhật số món chờ (badge ở Cá nhân).
  void setPendingCount(int n) {
    if (!isAdmin || _pendingCount == n) return;
    _pendingCount = n;
    _notify();
  }

  /// DB trả FORBIDDEN: quyền đã mất.
  void markNotAdmin() {
    // Bỏ kết quả của lần kiểm đang chạy dở, để nó không đặt lại admin
    _generation++;
    _status = AdminStatus.notAdmin;
    _pendingCount = null;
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

/// Chia sẻ [AdminGate] cho cây widget bên dưới.
class AdminScope extends InheritedNotifier<AdminGate> {
  const AdminScope({super.key, required AdminGate gate, required super.child})
      : super(notifier: gate);

  static AdminGate? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AdminScope>()?.notifier;

  static AdminGate of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AdminScope>();
    if (scope == null) {
      throw FlutterError('AdminScope.of() được gọi khi không có AdminScope phía trên.');
    }
    return scope.notifier!;
  }
}
