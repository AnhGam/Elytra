import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:elytra/features/profile/name_rules.dart';
import 'package:elytra/features/recipes/recipe_repository.dart';
import 'package:elytra/main.dart';

/// Mọi lệnh gọi Supabase Auth của app đi qua đây.
/// Màn hình chỉ gọi các hàm này rồi hiện lỗi; việc chuyển màn do router lo.
class AuthRepository {
  Future<void> signIn(String email, String password) =>
      supabase.auth.signInWithPassword(email: email.trim(), password: password);

  /// Tạo tài khoản. Trả về `true` nếu người dùng phải xác nhận email trước
  /// khi đăng nhập (khi bật "Confirm email" trên Supabase).
  /// Lưu thời điểm đồng ý điều khoản vào user_metadata (ô tick ở màn Đăng ký).
  /// Tên hiển thị gửi vào user_metadata.full_name để trigger tạo profile lưu lại
  /// (server không lấy email làm tên).
  Future<bool> signUp(String email, String password, String fullName) async {
    final nameError = validateDisplayName(fullName);
    if (nameError != null) throw ArgumentError(nameError);
    final res = await supabase.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'full_name': fullName.trim(),
        'terms_accepted_at': DateTime.now().toUtc().toIso8601String(),
      },
    );
    // Khi bật xác nhận email, Supabase không báo "email đã tồn tại" mà trả về
    // một user có danh sách identities rỗng
    if (res.user?.identities?.isEmpty ?? false) {
      throw const AuthException('User already registered', code: 'user_already_exists');
    }
    return res.session == null;
  }

  Future<void> signOut() async {
    // Hồ sơ lưu trên máy là của user này: xoá để người dùng sau không thấy
    await (await SharedPreferences.getInstance()).remove(profileCacheKey);
    await supabase.auth.signOut();
  }

  /// Email của phiên hiện tại (chỉ hiện nhỏ ở tab Cá nhân, không dùng làm tên).
  String? get currentEmail => supabase.auth.currentUser?.email;

  // Quên mật khẩu (4.6)
  Future<void> sendResetEmail(String email) => supabase.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: 'vn.edu.uit.elytra://reset-callback',
      );

  Future<void> updatePassword(String password) =>
      supabase.auth.updateUser(UserAttributes(password: password));
}

final authRepo = AuthRepository();

/// Thao tác Auth đang làm; quyết định câu chung khi gặp lỗi lạ.
enum AuthAction { signIn, signUp, sendResetEmail, updatePassword }

const _genericByAction = {
  AuthAction.signIn: 'Đăng nhập không thành công. Thử lại sau.',
  AuthAction.signUp: 'Đăng ký không thành công. Thử lại sau.',
  AuthAction.sendResetEmail: 'Không gửi được email. Thử lại sau.',
  AuthAction.updatePassword: 'Không đổi được mật khẩu. Thử lại sau.',
};

const _offline = 'Không kết nối được máy chủ. Kiểm tra mạng và thử lại.';
const _wrongCredentials = 'Email hoặc mật khẩu không đúng.';
const _alreadyExists = 'Email này đã có tài khoản. Hãy đăng nhập.';
const _notConfirmed = 'Bạn chưa xác nhận email. Hãy kiểm tra hộp thư.';
const _rateLimited = 'Vui lòng chờ 1 phút rồi thử lại.';
const _samePassword = 'Mật khẩu mới phải khác mật khẩu cũ.';

/// Câu tiếng Việt theo [AuthException.code] (danh sách mã: ErrorCode của gotrue).
const _byCode = {
  'invalid_credentials': _wrongCredentials,
  'email_not_confirmed': _notConfirmed,
  'user_already_exists': _alreadyExists,
  'email_exists': _alreadyExists,
  'over_request_rate_limit': _rateLimited,
  'over_email_send_rate_limit': 'Đã gửi quá nhiều email. Chờ một lát rồi thử lại.',
  'same_password': _samePassword,
  'reauthentication_needed': 'Vì bảo mật, hãy đăng xuất rồi đăng nhập lại trước khi đổi mật khẩu.',
  'reauthentication_not_valid': 'Mã xác thực không đúng. Hãy đăng nhập lại.',
  'user_banned': 'Tài khoản đang bị tạm khoá.',
  'session_not_found': 'Phiên đăng nhập đã hết hạn. Hãy đăng nhập lại.',
  'session_expired': 'Phiên đăng nhập đã hết hạn. Hãy đăng nhập lại.',
  'otp_expired': 'Liên kết đã hết hạn. Hãy gửi lại email.',
  'signup_disabled': 'Hiện chưa mở đăng ký tài khoản mới.',
};

/// Lý do mật khẩu yếu Supabase trả về (AuthWeakPasswordException.reasons).
const _weakReasons = {
  'pwned': 'Mật khẩu này từng bị lộ, hãy chọn mật khẩu khác.',
  'length': 'Mật khẩu quá ngắn.',
  'characters': 'Hãy dùng thêm chữ hoa, chữ thường, số hoặc ký tự đặc biệt.',
};

/// Đổi lỗi của Supabase sang câu tiếng Việt.
///
/// Map theo [AuthException.code]; chỉ khi không có mã (lỗi kiểu cũ, lỗi tự ném)
/// mới dò theo message. Không đoán theo chữ "password" trong message: lỗi mạng
/// có URL ".../token?grant_type=password" cũng chứa chữ đó.
/// Lỗi lạ: câu chung theo [action]; bản debug in mã + message gốc.
String authErrorMessage(Object e, {required AuthAction action}) {
  if (e is AuthRetryableFetchException) {
    // Không có mã HTTP: mất mạng / không tới được máy chủ. 5xx: máy chủ lỗi.
    if (e.statusCode == null) return _offline;
    return _unknown(e, action);
  }
  if (e is! AuthException) return _offline;

  if (e is AuthWeakPasswordException || e.code == 'weak_password') {
    final reasons = e is AuthWeakPasswordException ? e.reasons : const <String>[];
    final details = [
      for (final r in reasons)
        if (_weakReasons[r] != null) _weakReasons[r]!,
    ];
    return ['Mật khẩu chưa đủ mạnh.', ...details].join(' ');
  }
  if (e is AuthSessionMissingException) return _byCode['session_not_found']!;
  final byCode = _byCode[e.code];
  if (byCode != null) return byCode;

  // Dự phòng theo message (lỗi không có mã hoặc mã chưa biết)
  final m = e.message.toLowerCase();
  if (m.contains('invalid login credentials')) return _wrongCredentials;
  if (m.contains('already registered')) return _alreadyExists;
  if (m.contains('email not confirmed')) return _notConfirmed;
  if (m.contains('for security purposes') || m.contains('rate limit')) return _rateLimited;
  if (m.contains('different from the old')) return _samePassword;
  return _unknown(e, action);
}

String _unknown(AuthException e, AuthAction action) {
  if (kDebugMode) {
    debugPrint('authErrorMessage(${action.name}): ${e.runtimeType} '
        'code=${e.code} status=${e.statusCode} message=${e.message}');
  }
  return _genericByAction[action]!;
}
