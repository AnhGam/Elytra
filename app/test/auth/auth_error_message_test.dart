import 'package:elytra/features/auth/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  String msg(Object e, [AuthAction action = AuthAction.signIn]) =>
      authErrorMessage(e, action: action);

  AuthApiException api(String code, [String message = 'x']) =>
      AuthApiException(message, statusCode: '400', code: code);

  group('map theo code', () {
    final cases = {
      'invalid_credentials': 'Email hoặc mật khẩu không đúng.',
      'email_not_confirmed': 'Bạn chưa xác nhận email. Hãy kiểm tra hộp thư.',
      'user_already_exists': 'Email này đã có tài khoản. Hãy đăng nhập.',
      'email_exists': 'Email này đã có tài khoản. Hãy đăng nhập.',
      'over_request_rate_limit': 'Vui lòng chờ 1 phút rồi thử lại.',
      'over_email_send_rate_limit': 'Đã gửi quá nhiều email. Chờ một lát rồi thử lại.',
      'same_password': 'Mật khẩu mới phải khác mật khẩu cũ.',
      'reauthentication_needed':
          'Vì bảo mật, hãy đăng xuất rồi đăng nhập lại trước khi đổi mật khẩu.',
      'reauthentication_not_valid': 'Mã xác thực không đúng. Hãy đăng nhập lại.',
      'user_banned': 'Tài khoản đang bị tạm khoá.',
      'session_not_found': 'Phiên đăng nhập đã hết hạn. Hãy đăng nhập lại.',
      'session_expired': 'Phiên đăng nhập đã hết hạn. Hãy đăng nhập lại.',
      'otp_expired': 'Liên kết đã hết hạn. Hãy gửi lại email.',
      'signup_disabled': 'Hiện chưa mở đăng ký tài khoản mới.',
    };
    for (final c in cases.entries) {
      test(c.key, () => expect(msg(api(c.key, 'Some password text')), c.value));
    }
  });

  group('weak_password', () {
    test('pwned', () {
      final e = AuthWeakPasswordException(
          message: 'Password is known to be weak', statusCode: '422', reasons: ['pwned']);
      expect(msg(e, AuthAction.signUp),
          'Mật khẩu chưa đủ mạnh. Mật khẩu này từng bị lộ, hãy chọn mật khẩu khác.');
    });

    test('nhiều lý do, bỏ lý do lạ', () {
      final e = AuthWeakPasswordException(
          message: 'x', statusCode: '422', reasons: ['length', 'characters', 'abc']);
      expect(
          msg(e, AuthAction.updatePassword),
          'Mật khẩu chưa đủ mạnh. Mật khẩu quá ngắn. '
          'Hãy dùng thêm chữ hoa, chữ thường, số hoặc ký tự đặc biệt.');
    });

    test('code weak_password không kèm lý do', () {
      expect(msg(api('weak_password')), 'Mật khẩu chưa đủ mạnh.');
    });
  });

  group('dự phòng theo message (không có code)', () {
    final cases = {
      'Invalid login credentials': 'Email hoặc mật khẩu không đúng.',
      'User already registered': 'Email này đã có tài khoản. Hãy đăng nhập.',
      'Email not confirmed': 'Bạn chưa xác nhận email. Hãy kiểm tra hộp thư.',
      'For security purposes, you can only request this after 42 seconds.':
          'Vui lòng chờ 1 phút rồi thử lại.',
      'Email rate limit exceeded': 'Vui lòng chờ 1 phút rồi thử lại.',
      'New password should be different from the old password.':
          'Mật khẩu mới phải khác mật khẩu cũ.',
    };
    for (final c in cases.entries) {
      test(c.key, () => expect(msg(AuthException(c.key)), c.value));
    }

    test('mã lạ vẫn dò được theo message', () {
      expect(msg(api('some_new_code', 'Invalid login credentials')),
          'Email hoặc mật khẩu không đúng.');
    });
  });

  group('lỗi lạ: câu chung theo thao tác, không bao giờ "tối thiểu 8 ký tự"', () {
    test('message có chữ password ở màn Đăng nhập', () {
      final r = msg(api('validation_failed', 'Password is required'));
      expect(r, 'Đăng nhập không thành công. Thử lại sau.');
      expect(r, isNot(contains('8 ký tự')));
    });

    test('câu chung từng thao tác', () {
      final e = api('unexpected_failure');
      expect(msg(e, AuthAction.signIn), 'Đăng nhập không thành công. Thử lại sau.');
      expect(msg(e, AuthAction.signUp), 'Đăng ký không thành công. Thử lại sau.');
      expect(msg(e, AuthAction.sendResetEmail), 'Không gửi được email. Thử lại sau.');
      expect(msg(e, AuthAction.updatePassword), 'Không đổi được mật khẩu. Thử lại sau.');
    });

    test('máy chủ 5xx', () {
      final e = AuthRetryableFetchException(
          message: '{"code":500,"msg":"Database error querying schema"}', statusCode: '500');
      expect(msg(e), 'Đăng nhập không thành công. Thử lại sau.');
    });
  });

  group('mạng và phiên', () {
    test('mất mạng: URL chứa grant_type=password không bị coi là lỗi mật khẩu', () {
      final e = AuthRetryableFetchException(
          message: 'ClientException with SocketException: Failed host lookup, '
              'uri=https://x.supabase.co/auth/v1/token?grant_type=password');
      expect(msg(e), 'Không kết nối được máy chủ. Kiểm tra mạng và thử lại.');
    });

    test('lỗi không phải AuthException', () {
      expect(msg(Exception('boom')), 'Không kết nối được máy chủ. Kiểm tra mạng và thử lại.');
    });

    test('thiếu phiên', () {
      expect(msg(AuthSessionMissingException(), AuthAction.updatePassword),
          'Phiên đăng nhập đã hết hạn. Hãy đăng nhập lại.');
    });
  });
}
