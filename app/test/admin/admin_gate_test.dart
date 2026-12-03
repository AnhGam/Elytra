import 'dart:async';
import 'dart:io';

import 'package:elytra/features/admin/admin_gate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StreamController<String?> users;
  setUp(() => users = StreamController<String?>.broadcast());
  tearDown(() => users.close());

  test('G1 đăng nhập admin → admin + pendingCount', () async {
    final g = AdminGate(
        check: () async => true,
        countPending: () async => 3,
        userIdChanges: users.stream);
    users.add('u1');
    await pumpEventQueue();
    expect(g.status, AdminStatus.admin);
    expect(g.isAdmin, isTrue);
    expect(g.pendingCount, 3);
    g.dispose();
  });

  test('G2 đăng xuất xoá cache', () async {
    final g = AdminGate(
        check: () async => true,
        countPending: () async => 3,
        userIdChanges: users.stream);
    users.add('u1');
    await pumpEventQueue();
    users.add(null);
    await pumpEventQueue();
    expect(g.status, AdminStatus.notAdmin);
    expect(g.pendingCount, isNull);
    g.dispose();
  });

  test('G3 markNotAdmin (FORBIDDEN)', () async {
    final g = AdminGate(check: () async => true, countPending: () async => 2);
    await g.refresh();
    var n = 0;
    g.addListener(() => n++);
    g.markNotAdmin();
    expect(g.status, AdminStatus.notAdmin);
    expect(g.pendingCount, isNull);
    expect(n, 1);
    g.dispose();
  });

  test('G4 đổi tài khoản: kết quả muộn của user cũ bị bỏ', () async {
    final hold = Completer<void>();
    var calls = 0;
    final g = AdminGate(
      check: () async {
        calls++;
        if (calls == 1) {
          await hold.future;
          return true;
        }
        return false;
      },
      countPending: () async => 5,
      userIdChanges: users.stream,
    );
    users.add('u1');
    await pumpEventQueue();
    users.add('u2');
    await pumpEventQueue();
    expect(g.status, AdminStatus.notAdmin);
    hold.complete();
    await pumpEventQueue();
    expect(g.status, AdminStatus.notAdmin);
    expect(g.pendingCount, isNull);
    g.dispose();
  });

  test('G5 lỗi mạng: unknown + failed; refresh lại thành công thì xoá failed',
      () async {
    var fail = true;
    final g = AdminGate(check: () async {
      if (fail) throw const SocketException('x');
      return true;
    });
    await g.refresh();
    expect(g.status, AdminStatus.unknown);
    expect(g.failed, isTrue);
    fail = false;
    await g.refresh();
    expect(g.status, AdminStatus.admin);
    expect(g.failed, isFalse);
    g.dispose();
  });

  test('G6 countPending lỗi: vẫn admin, pendingCount null', () async {
    final g = AdminGate(
        check: () async => true,
        countPending: () async => throw StateError('x'));
    await g.refresh();
    expect(g.isAdmin, isTrue);
    expect(g.pendingCount, isNull);
    g.dispose();
  });

  test('G7 markNotAdmin khi refresh đang chờ: kết quả về sau không đặt lại admin',
      () async {
    final gate = Completer<bool>();
    final g = AdminGate(check: () => gate.future);
    final pending = g.refresh();
    g.markNotAdmin();
    gate.complete(true);
    await pending;
    expect(g.status, AdminStatus.notAdmin);
    g.dispose();
  });
}
