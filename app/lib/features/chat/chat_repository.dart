import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/meal_logs/meal_log_repository.dart';
import 'package:elytra/main.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Lỗi khi gọi chat AI.
sealed class ChatException implements Exception {
  const ChatException();
}

/// Mất mạng / quá thời gian chờ.
class ChatOffline extends ChatException {
  const ChatOffline();
}

/// Bị giới hạn tần suất; thử lại sau [retryAfter].
class ChatRateLimited extends ChatException {
  final Duration retryAfter;
  const ChatRateLimited(this.retryAfter);
}

/// Chưa có hồ sơ mục tiêu dinh dưỡng.
class ChatProfileMissing extends ChatException {
  const ChatProfileMissing();
}

/// Món không còn tồn tại.
class ChatRecipeNotFound extends ChatException {
  const ChatRecipeNotFound();
}

/// Phiên đăng nhập không hợp lệ.
class ChatUnauthorized extends ChatException {
  const ChatUnauthorized();
}

/// Dữ liệu gửi lên không hợp lệ; [field] là trường bị lỗi nếu server báo.
class ChatInvalid extends ChatException {
  final String? field;
  const ChatInvalid([this.field]);
}

/// Lỗi khác, kèm mã/thông điệp từ server nếu có.
class ChatFailed extends ChatException {
  final String? code;
  final String? message;
  const ChatFailed([this.code, this.message]);
}

const _defaultRetryAfter = Duration(seconds: 60);

/// Giải mã body lỗi (Map hoặc chuỗi JSON) thành Map gốc, hoặc null.
Map<String, dynamic>? _rootBody(dynamic details) {
  try {
    final d = details is String ? jsonDecode(details) : details;
    if (d is Map) return Map<String, dynamic>.from(d);
  } catch (_) {}
  return null;
}

/// `retry_after_seconds` ở `error` rồi ở gốc; số hoặc chuỗi số; thiếu/≤ 0 -> 60 s.
Duration _retryAfter(Map<String, dynamic>? err, Map<String, dynamic>? root) {
  for (final v in [err?['retry_after_seconds'], root?['retry_after_seconds']]) {
    final n = v is num ? v : (v is String ? num.tryParse(v.trim()) : null);
    if (n != null && n.isFinite && n > 0) return Duration(seconds: n.round());
  }
  return _defaultRetryAfter;
}

ChatException mapChatError(Object e) {
  if (e is ChatException) return e;
  if (e is FunctionsFetchException ||
      e is SocketException ||
      e is TimeoutException) {
    return const ChatOffline();
  }
  if (e is FormatException) return const ChatFailed('BAD_RESPONSE');
  if (e is FunctionException) {
    final root = _rootBody(e.details);
    final err = root?['error'] is Map
        ? Map<String, dynamic>.from(root!['error'] as Map)
        : null;
    // Kiểm tra kiểu thay vì ép kiểu: body lỗi lạ không được làm văng TypeError
    final code = err?['code'] is String ? err!['code'] as String : null;
    final message = err?['message'] is String ? err!['message'] as String : null;
    final field = err?['field'] is String ? err!['field'] as String : null;
    // Mọi 401 đều là chưa đăng nhập / phiên hết hạn, bất kể error.code.
    if (e.status == 401) return const ChatUnauthorized();
    switch (code) {
      case 'RATE_LIMITED':
        return ChatRateLimited(_retryAfter(err, root));
      case 'PROFILE_NOT_FOUND':
        return const ChatProfileMissing();
      case 'RECIPE_NOT_FOUND':
        return const ChatRecipeNotFound();
      case 'UNAUTHORIZED':
        return const ChatUnauthorized();
      case 'VALIDATION_ERROR':
        return ChatInvalid(field);
    }
    return ChatFailed(code, message);
  }
  // ClientException (http) nhận diện qua tên để khỏi import thêm gói.
  final s = e.toString();
  if (s.contains('SocketException') || s.contains('ClientException')) {
    return const ChatOffline();
  }
  return const ChatFailed();
}

/// Hàm gọi RPC (mặc định `supabase.rpc`), tiêm vào để test.
typedef RpcInvoker = Future<Object?> Function(String fn, Map<String, Object> params);

abstract class ChatRepository {
  Future<ChatReply> send(ChatRequest r);
  Future<MealBudget> mealBudget(MealType m);
}

Future<FunctionResponse> _invokeRecommend(
  String path, {
  required HttpMethod method,
  Map<String, Object>? body,
  Map<String, String>? query,
}) =>
    supabase.functions.invoke(path, method: method, body: body, queryParameters: query);

Future<Object?> _supabaseRpc(String fn, Map<String, Object> params) =>
    supabase.rpc(fn, params: params).then<Object?>((v) => v);

/// Bản gọi Edge Function `recommend-ai` và RPC `meal_calorie_budget`.
/// Constructor không chạm `supabase`.
class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository({
    FunctionInvoker? invoke,
    RpcInvoker? rpc,
    this.timeout = const Duration(seconds: 20),
  })  : _invoke = invoke ?? _invokeRecommend,
        _rpc = rpc ?? _supabaseRpc;

  final FunctionInvoker _invoke;
  final RpcInvoker _rpc;
  final Duration timeout;

  @override
  Future<ChatReply> send(ChatRequest r) async {
    try {
      final res = await _invoke('recommend-ai',
              method: HttpMethod.post, body: r.toBody())
          .timeout(timeout);
      return ChatReply.fromJson(res.data, meal: r.meal);
    } catch (e) {
      throw mapChatError(e);
    }
  }

  @override
  Future<MealBudget> mealBudget(MealType m) async {
    try {
      final data = await _rpc('meal_calorie_budget', {'p_meal_type': m.apiValue})
          .timeout(timeout);
      final b = MealBudget.fromJson(data, fallbackMeal: m);
      if (b == null) throw const ChatFailed('BAD_RESPONSE');
      return b;
    } on PostgrestException catch (e) {
      if ('${e.message} ${e.details}'.contains('PROFILE_NOT_FOUND')) {
        throw const ChatProfileMissing();
      }
      throw mapChatError(e);
    } catch (e) {
      throw mapChatError(e);
    }
  }
}

final chatRepo = SupabaseChatRepository();
