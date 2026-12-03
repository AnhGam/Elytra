import 'dart:async';
import 'dart:io';

import 'package:elytra/features/admin/admin_gate.dart';
import 'package:flutter/widgets.dart';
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

  test('G-D dispose trong lúc kiểm quyền: kết quả về muộn bị bỏ, không lỗi', () async {
    final answer = Completer<bool>();
    final count = Completer<int>();
    final g = AdminGate(check: () => answer.future, countPending: () => count.future);
    final f = g.refresh();
    g.dispose();
    answer.complete(true);
    count.complete(3);
    await f;
    expect(g.status, AdminStatus.unknown);
  });

  group('refreshPendingCount', () {
    test('G7b lần kiểm quyền trước lỗi → refreshPendingCount kiểm lại quyền', () async {
      var offline = true;
      final g = AdminGate(
          check: () async => offline ? throw const SocketException('x') : true,
          countPending: () async => 3);
      addTearDown(g.dispose);
      await g.refresh();
      expect(g.failed, isTrue);
      expect(g.status, AdminStatus.unknown);
      offline = false;
      await g.refreshPendingCount();
      expect(g.failed, isFalse);
      expect(g.isAdmin, isTrue);
      expect(g.pendingCount, 3);
    });

    test('G7 admin: đếm lại và báo; user thường: không gọi', () async {
      var n = 3;
      var calls = 0;
      final g = AdminGate(
          check: () async => true,
          countPending: () async {
            calls++;
            return n;
          });
      addTearDown(g.dispose);
      await g.refresh();
      expect(g.pendingCount, 3);
      n = 5;
      var notified = 0;
      g.addListener(() => notified++);
      await g.refreshPendingCount();
      expect(g.pendingCount, 5);
      expect(notified, 1);

      g.markNotAdmin();
      final before = calls;
      await g.refreshPendingCount();
      expect(calls, before);
      expect(g.pendingCount, isNull);
    });

    test('G8 lỗi thì giữ số cũ', () async {
      var fail = false;
      final g = AdminGate(
          check: () async => true,
          countPending: () async => fail ? throw const SocketException('x') : 4);
      addTearDown(g.dispose);
      await g.refresh();
      fail = true;
      await g.refreshPendingCount();
      expect(g.pendingCount, 4);
      expect(g.isAdmin, isTrue);
    });

    test('G9 gọi trùng lúc đang đếm: chỉ 1 request', () async {
      var calls = 0;
      final g = AdminGate(
          check: () async => true,
          countPending: () async {
            calls++;
            return 2;
          });
      addTearDown(g.dispose);
      await g.refresh();
      calls = 0;
      await Future.wait([g.refreshPendingCount(), g.refreshPendingCount()]);
      expect(calls, 1);
    });

    test('G10 đổi tài khoản trong lúc đếm: kết quả muộn bị bỏ', () async {
      final hold = Completer<int>();
      var first = true;
      final g = AdminGate(
          check: () async => true,
          countPending: () {
            if (first) return Future.value(1);
            return hold.future;
          },
          userIdChanges: users.stream);
      addTearDown(g.dispose);
      users.add('u1');
      await pumpEventQueue();
      first = false;
      final f = g.refreshPendingCount();
      users.add('u2');
      await pumpEventQueue();
      hold.complete(9);
      await f;
      expect(g.pendingCount, isNot(9));
    });
  });

  testWidgets('G11 app quay lại từ nền (refreshOnResume) → đếm lại', (t) async {
    var n = 1;
    final g = AdminGate(
        check: () async => true, countPending: () async => n, refreshOnResume: true);
    addTearDown(g.dispose);
    await t.runAsync(g.refresh);
    expect(g.pendingCount, 1);
    n = 6;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(g.pendingCount, 6);
  });
}
