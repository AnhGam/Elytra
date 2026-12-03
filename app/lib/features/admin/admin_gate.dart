import 'dart:async';

import 'package:flutter/widgets.dart';

enum AdminStatus { unknown, admin, notAdmin }

/// Cho biết tài khoản hiện tại có phải admin không (hiện tab Admin, chặn `/admin…`).
class AdminGate extends ChangeNotifier {
  AdminGate({
    required this.check,
    this.countPending,
    Stream<String?>? userIdChanges,
    bool refreshOnResume = false,
  }) {
    // App quay lại từ nền: đếm lại số món chờ duyệt (badge ở Cá nhân)
    if (refreshOnResume) {
      _lifecycle = AppLifecycleListener(onResume: refreshPendingCount);
    }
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
  AppLifecycleListener? _lifecycle;
  Future<void>? _countFlight;
  String? _lastUserId;
  int _generation = 0;
  bool _disposed = false;

  final ValueNotifier<AdminStatus> _statusNotifier = ValueNotifier(AdminStatus.unknown);
  bool _failed = false;
  int? _pendingCount;

  AdminStatus get _status => _statusNotifier.value;
  set _status(AdminStatus v) => _statusNotifier.value = v;

  AdminStatus get status => _status;

  /// Chỉ báo khi [status] đổi (không báo khi [pendingCount] / [failed] đổi).
  /// Router nghe cái này: mỗi lần router được báo, go_router chạy lại redirect và
  /// có thể dựng lại màn vừa `push` / vừa `pop`.
  Listenable get statusListenable => _statusNotifier;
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

  /// Đếm lại số món chờ duyệt. Chỉ chạy khi đang là admin; lỗi thì giữ số cũ;
  /// gọi trùng lúc đang đếm thì dùng chung lần đang chạy.
  ///
  /// Lần kiểm quyền trước bị lỗi (vd. mở app lúc mất mạng) thì kiểm lại quyền
  /// (kèm đếm), để dòng Quản trị không bị ẩn suốt phiên.
  Future<void> refreshPendingCount() {
    if (_failed && _status == AdminStatus.unknown) return refresh();
    final count = countPending;
    if (!isAdmin || count == null) return Future.value();
    final running = _countFlight;
    if (running != null) return running;
    final gen = _generation;
    late final Future<void> f;
    f = () async {
      try {
        final n = await count();
        if (gen != _generation) return;
        setPendingCount(n);
      } catch (_) {
        // Giữ số cũ
      }
    }()
        .whenComplete(() {
      if (identical(_countFlight, f)) _countFlight = null;
    });
    _countFlight = f;
    return f;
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
    // Bỏ kết quả kiểm quyền / đếm về muộn (không ghi vào notifier đã dispose)
    _generation++;
    _sub?.cancel();
    _lifecycle?.dispose();
    _statusNotifier.dispose();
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
