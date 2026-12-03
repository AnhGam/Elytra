import 'package:elytra/features/auth/register_screen.dart';
import 'package:elytra/features/auth/widgets/auth_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Luật mật khẩu dùng chung (Đăng ký, Đặt mật khẩu mới, Đổi mật khẩu)', () {
    test('tối thiểu 8 ký tự', () {
      expect(newPasswordError('1234567'), 'Mật khẩu cần tối thiểu 8 ký tự');
      expect(newPasswordError(null), 'Mật khẩu cần tối thiểu 8 ký tự');
      expect(newPasswordError('12345678'), isNull);
    });

    test('nhập lại phải khớp', () {
      expect(confirmPasswordError('abcdefgh', 'abcdefgi'), 'Mật khẩu nhập lại chưa khớp');
      expect(confirmPasswordError('abcdefgh', 'abcdefgh'), isNull);
      expect(canSubmitNewPassword('abcdefgh', 'abcdefgh'), isTrue);
      expect(canSubmitNewPassword('abcdefg', 'abcdefg'), isFalse);
      expect(canSubmitNewPassword('abcdefgh', 'abcdefgi'), isFalse);
    });
  });

  testWidgets('Đăng ký: nhập lại sai báo "Mật khẩu nhập lại chưa khớp"', (t) async {
    // Rộng 600: font test (1 em mỗi ký tự) làm dòng điều khoản tràn ở 390
    t.view.physicalSize = const Size(600, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: RegisterScreen()));
    final fields = find.byType(PasswordField);
    await t.enterText(fields.at(0), 'matkhau-moi');
    await t.enterText(fields.at(1), 'matkhau-moj');
    await t.pump();
    expect(find.text('Mật khẩu nhập lại chưa khớp'), findsOneWidget);
    expect(find.text('Mật khẩu nhập lại không khớp'), findsNothing);
  });
}
