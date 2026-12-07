import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

import 'package:elytra/main.dart';

/// Bỏ lỗi trong stream auth, giữ nguyên các sự kiện.
///
/// gotrue đẩy lỗi làm mới phiên (vd. `AuthRetryableFetchException` khi mất mạng / DNS)
/// vào `onAuthStateChange`. Nơi nghe không có `onError` thì lỗi thành uncaught:
/// debugger dừng, app đứng (ANR). Lỗi làm mới tạm thời không phải là đăng xuất:
/// gotrue tự thử lại, phiên vẫn còn, nên ở đây chỉ bỏ lỗi đi (bản debug in log).
/// Không có sự kiện nào phát ra, nên trạng thái đăng nhập, router và cache giữ nguyên.
Stream<T> withoutAuthErrors<T>(Stream<T> source) =>
    source.handleError((Object e, StackTrace st) {
      if (kDebugMode) debugPrint('Lỗi stream auth (bỏ qua): $e');
    });

/// Id người dùng theo từng sự kiện auth (null = đã đăng xuất), đã bỏ lỗi.
Stream<String?> userIdsOf(Stream<AuthState> events) =>
    withoutAuthErrors(events).map((s) => s.session?.user.id);

/// `supabase.auth.onAuthStateChange` đã bỏ lỗi. Mọi chỗ nghe auth trong app dùng cái này.
///
/// Mỗi lần `listen` là một lần nghe riêng vào stream gốc (như gọi thẳng
/// `onAuthStateChange`), nên vẫn nhận sự kiện phiên ban đầu.
Stream<AuthState> get authEvents => withoutAuthErrors(supabase.auth.onAuthStateChange);

/// Id người dùng hiện tại theo sự kiện auth, đã bỏ lỗi (cho các store và AdminGate).
Stream<String?> get authUserIds => userIdsOf(supabase.auth.onAuthStateChange);
