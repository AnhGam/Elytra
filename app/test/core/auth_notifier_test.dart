import 'dart:async';

import 'package:elytra/core/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent, AuthState;

void main() {
  late StreamController<AuthState> events;
  late bool session;
  late AuthNotifier auth;
  late int notified;

  setUp(() {
    events = StreamController<AuthState>();
    session = true;
    auth = AuthNotifier(events: events.stream, hasSession: () => session);
    notified = 0;
    auth.addListener(() => notified++);
  });
  tearDown(() async {
    auth.dispose();
    await events.close();
  });

  Future<void> emit(AuthChangeEvent e) async {
    events.add(AuthState(e, null));
    await Future<void>.delayed(Duration.zero);
  }

  test('A1 userUpdated / tokenRefreshed / initialSession không báo router', () async {
    await emit(AuthChangeEvent.initialSession);
    await emit(AuthChangeEvent.userUpdated);
    await emit(AuthChangeEvent.tokenRefreshed);
    // signedIn lặp lại khi đã đăng nhập (vd. app quay lại foreground) cũng bỏ qua
    await emit(AuthChangeEvent.signedIn);
    expect(notified, 0);
    expect(auth.isLoggedIn, isTrue);
  });

  test('A2 signedOut rồi signedIn: mỗi lần đổi trạng thái báo 1 lần', () async {
    session = false;
    await emit(AuthChangeEvent.signedOut);
    expect(notified, 1);
    expect(auth.isLoggedIn, isFalse);
    session = true;
    await emit(AuthChangeEvent.signedIn);
    expect(notified, 2);
    expect(auth.isLoggedIn, isTrue);
  });

  test('A3 passwordRecovery bật recovering và báo; finishRecovery tắt và báo', () async {
    await emit(AuthChangeEvent.passwordRecovery);
    expect(auth.recovering, isTrue);
    expect(notified, 1);
    // Đổi mật khẩu trong lúc đặt lại phát userUpdated: không báo, vẫn giữ cờ
    await emit(AuthChangeEvent.userUpdated);
    expect(notified, 1);
    expect(auth.recovering, isTrue);
    auth.finishRecovery();
    expect(auth.recovering, isFalse);
    expect(notified, 2);
    // Gọi lại khi đã tắt thì không báo thừa
    auth.finishRecovery();
    expect(notified, 2);
  });

  test('A4 passwordRecovery khi chưa có phiên: báo 1 lần cho cả 2 thay đổi', () async {
    session = false;
    await emit(AuthChangeEvent.signedOut);
    notified = 0;
    session = true;
    await emit(AuthChangeEvent.passwordRecovery);
    expect(notified, 1);
    expect(auth.recovering, isTrue);
    expect(auth.isLoggedIn, isTrue);
  });
}
