import 'dart:async';
import 'dart:io';

import 'package:elytra/features/profile/change_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../helpers/fake_profile_repository.dart';

void main() {
  late FakeProfileRepository repo;

  setUp(() => repo = FakeProfileRepository());

  /// Trang gốc có nút mở màn Đổi mật khẩu (để kiểm tra pop + snackbar).
  Future<void> pumpScreen(WidgetTester t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChangePasswordScreen(repo: repo),
                  ),
                ),
                child: const Text('MỞ'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('MỞ'));
    await t.pumpAndSettle();
  }

  Finder field(String key) =>
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField));

  FilledButton button(WidgetTester t) =>
      t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Đổi mật khẩu'));

  testWidgets('W1 < 8 ký tự hoặc không khớp thì khoá; hợp lệ gọi changePassword', (t) async {
    await pumpScreen(t);
    expect(find.text('Mật khẩu mới dùng cho lần đăng nhập sau. Bạn vẫn đăng nhập trên máy này.'),
        findsOneWidget);
    expect(find.text('Tối thiểu 8 ký tự'), findsOneWidget);
    expect(button(t).onPressed, isNull);

    await t.enterText(field('new-password'), '1234567');
    await t.enterText(field('confirm-password'), '1234567');
    await t.pump();
    expect(find.text('Mật khẩu cần tối thiểu 8 ký tự'), findsOneWidget);
    expect(button(t).onPressed, isNull);

    await t.enterText(field('new-password'), 'matkhau-moi');
    await t.enterText(field('confirm-password'), 'matkhau-moj');
    await t.pump();
    expect(find.text('Mật khẩu nhập lại chưa khớp'), findsOneWidget);
    expect(button(t).onPressed, isNull);
    expect(repo.calls, isEmpty);

    await t.enterText(field('confirm-password'), 'matkhau-moi');
    await t.pump();
    expect(find.text('Mật khẩu nhập lại chưa khớp'), findsNothing);
    expect(button(t).onPressed, isNotNull);
    await t.tap(find.widgetWithText(FilledButton, 'Đổi mật khẩu'));
    await t.pumpAndSettle();
    expect(repo.calls, [('changePassword', 'matkhau-moi')]);
    expect(find.byType(ChangePasswordScreen), findsNothing);
    expect(find.text('Đã đổi mật khẩu'), findsOneWidget);
  });

  testWidgets('W2 lỗi server: hiện câu tiếng Việt, giữ màn, bấm lại được', (t) async {
    repo.failOnce['changePassword'] =
        const AuthException('New password should be different from the old password.');
    await pumpScreen(t);
    await t.enterText(field('new-password'), 'matkhau-cu');
    await t.enterText(field('confirm-password'), 'matkhau-cu');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Đổi mật khẩu'));
    await t.pumpAndSettle();
    expect(find.text('Mật khẩu mới phải khác mật khẩu cũ.'), findsOneWidget);
    expect(find.byType(ChangePasswordScreen), findsOneWidget);
    expect(button(t).onPressed, isNotNull);
  });

  testWidgets('W3 lỗi mạng: báo không kết nối được', (t) async {
    repo.failOnce['changePassword'] = const SocketException('x');
    await pumpScreen(t);
    await t.enterText(field('new-password'), 'matkhau-moi');
    await t.enterText(field('confirm-password'), 'matkhau-moi');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Đổi mật khẩu'));
    await t.pumpAndSettle();
    expect(find.text('Không kết nối được máy chủ. Kiểm tra mạng và thử lại.'), findsOneWidget);
  });

  testWidgets('W4 đang gửi thì bấm lại không gọi thêm', (t) async {
    repo.holds['changePassword'] = Completer<void>();
    await pumpScreen(t);
    await t.enterText(field('new-password'), 'matkhau-moi');
    await t.enterText(field('confirm-password'), 'matkhau-moi');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Đổi mật khẩu'));
    await t.pump();
    expect(button(t).onPressed, isNull);
    await t.tap(find.widgetWithText(FilledButton, 'Đổi mật khẩu'));
    await t.pump();
    expect(repo.calls, hasLength(1));
    repo.holds['changePassword']!.complete();
    await t.pumpAndSettle();
  });
}
