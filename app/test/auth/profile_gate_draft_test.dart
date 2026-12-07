import 'dart:async';
import 'dart:io';

import 'package:elytra/core/pending_onboarding.dart';
import 'package:elytra/features/auth/profile_gate.dart';
import 'package:elytra/features/onboarding/body_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _info = BodyInfo(
  gender: Gender.male,
  age: 30,
  heightCm: 170,
  weightKg: 70,
  activity: ActivityLevel.light,
  goal: Goal.maintain,
);

void main() {
  tearDown(() => pendingBodyInfo.value = null);

  Future<void> pumpGate(WidgetTester t,
      {required Future<bool> Function() hasProfile,
      required Future<void> Function(BodyInfo) save}) async {
    final r = GoRouter(initialLocation: '/gate', routes: [
      GoRoute(path: '/gate', builder: (_, _) => ProfileGate(hasProfile: hasProfile, save: save)),
      GoRoute(path: '/home', builder: (_, _) => const Text('HOME')),
      GoRoute(path: '/onboarding', builder: (_, _) => const Text('ONBOARDING')),
    ]);
    addTearDown(r.dispose);
    await t.pumpWidget(MaterialApp.router(routerConfig: r));
    await t.pumpAndSettle();
  }

  testWidgets('tài khoản chưa có hồ sơ: lưu bản nháp 1 lần, xoá nháp, vào Home', (t) async {
    pendingBodyInfo.value = _info;
    final saved = <BodyInfo>[];
    await pumpGate(t, hasProfile: () async => false, save: (i) async => saved.add(i));
    expect(saved, [_info]);
    expect(pendingBodyInfo.value, isNull);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('tài khoản đã có hồ sơ: không ghi đè, chỉ xoá nháp', (t) async {
    pendingBodyInfo.value = _info;
    var saves = 0;
    await pumpGate(t, hasProfile: () async => true, save: (_) async => saves++);
    expect(saves, 0);
    expect(pendingBodyInfo.value, isNull);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('mất mạng khi lưu: giữ nháp, báo lỗi; Thử lại khi đang lưu thì ẩn nút, chỉ lưu 1 lần', (t) async {
    pendingBodyInfo.value = _info;
    var fail = true;
    var saves = 0;
    final gate = Completer<void>();
    await pumpGate(t, hasProfile: () async => false, save: (_) async {
      if (fail) throw const SocketException('x');
      saves++;
      await gate.future;
    });
    expect(pendingBodyInfo.value, _info);
    expect(find.text('Thử lại'), findsOneWidget);

    fail = false;
    await t.tap(find.text('Thử lại'));
    await t.pump();
    // Lượt đang chạy: nút đã ẩn (đang tải), gọi lại _decide cũng bị bỏ qua
    expect(find.text('Thử lại'), findsNothing);
    gate.complete();
    await t.pumpAndSettle();
    expect(saves, 1);
    expect(pendingBodyInfo.value, isNull);
    expect(find.text('HOME'), findsOneWidget);
  });
}
