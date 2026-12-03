import 'dart:async';

import 'package:elytra/features/profile/profile_repository.dart';

/// Bản giả của [ProfileRepository] dùng trong test.
class FakeProfileRepository implements ProfileRepository {
  /// Các lời gọi đã nhận: (thao tác, đối số dạng chuỗi).
  final List<(String op, String arg)> calls = [];

  /// Lỗi ném một lần cho thao tác tương ứng (`updateName` / `setVegetarian` / `changePassword`).
  final Map<String, Object> failOnce = {};

  /// Giữ lời gọi tương ứng tới khi complete (kiểm tra trạng thái đang ghi).
  final Map<String, Completer<void>> holds = {};

  Future<void> _run(String op, String arg) async {
    calls.add((op, arg));
    final hold = holds[op];
    if (hold != null) await hold.future;
    final err = failOnce.remove(op);
    if (err != null) throw err;
  }

  @override
  Future<void> updateName(String name) => _run('updateName', name);

  @override
  Future<void> setVegetarian(bool on) => _run('setVegetarian', '$on');

  @override
  Future<void> changePassword(String password) => _run('changePassword', password);
}
