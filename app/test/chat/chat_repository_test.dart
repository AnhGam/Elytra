import 'dart:async';
import 'dart:convert';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/chat/chat_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/chat_fixtures.dart';

FunctionException fx(Object details, [int s = 400]) =>
    FunctionException(status: s, details: details);

void main() {
  test('429 đọc retry_after_seconds trong error, ở gốc, thiếu thì 60 s', () {
    expect(
        (mapChatError(fx({'error': {'code': 'RATE_LIMITED', 'retry_after_seconds': 720}}, 429))
                as ChatRateLimited)
            .retryAfter,
        const Duration(seconds: 720));
    expect(
        (mapChatError(fx({'error': {'code': 'RATE_LIMITED'}, 'retry_after_seconds': '30'}, 429))
                as ChatRateLimited)
            .retryAfter,
        const Duration(seconds: 30));
    expect(
        (mapChatError(fx(jsonEncode({'error': {'code': 'RATE_LIMITED'}}), 429))
                as ChatRateLimited)
            .retryAfter,
        const Duration(seconds: 60));
    expect(
        (mapChatError(fx({'error': {'code': 'RATE_LIMITED', 'retry_after_seconds': 0}}, 429))
                as ChatRateLimited)
            .retryAfter,
        const Duration(seconds: 60));
  });

  test('map mã lỗi', () {
    expect(mapChatError(fx({'error': {'code': 'PROFILE_NOT_FOUND'}}, 404)),
        isA<ChatProfileMissing>());
    expect(
        mapChatError(fx({'error': {'code': 'RECIPE_NOT_FOUND', 'field': 'recipe_id'}}, 404)),
        isA<ChatRecipeNotFound>());
    expect(mapChatError(fx({'error': {'code': 'UNAUTHORIZED'}}, 401)),
        isA<ChatUnauthorized>());
    expect(mapChatError(fx('x', 401)), isA<ChatUnauthorized>());
    expect(mapChatError(fx({'error': {'code': 'FORBIDDEN'}}, 401)), isA<ChatUnauthorized>());
    expect(
        (mapChatError(fx({'error': {'code': 'VALIDATION_ERROR', 'field': 'message'}}))
                as ChatInvalid)
            .field,
        'message');
    expect(
        (mapChatError(fx({'error': {'code': 'IDEMPOTENCY_CONFLICT'}}, 422)) as ChatFailed)
            .code,
        'IDEMPOTENCY_CONFLICT');
  });

  test('mất mạng và body lạ không crash', () {
    expect(mapChatError(const FunctionsFetchException(details: 'x')), isA<ChatOffline>());
    expect(mapChatError(TimeoutException('x')), isA<ChatOffline>());
    expect(mapChatError(fx('<html>', 502)), isA<ChatFailed>());
    expect(mapChatError(fx({'error': {'code': 42}}, 500)), isA<ChatFailed>());
    expect(mapChatError(const FormatException('x')), isA<ChatFailed>());
    expect((mapChatError(const FormatException('x')) as ChatFailed).code, 'BAD_RESPONSE');
    expect(mapChatError(Exception('ClientException: boom')), isA<ChatOffline>());
  });

  test('send gửi body đúng, timeout thành ChatOffline', () async {
    Map<String, Object>? captured;
    final ok = SupabaseChatRepository(
        invoke: (p, {required method, body, query}) async {
      captured = body;
      return FunctionResponse(data: recommendOk, status: 200);
    });
    final reply = await ok.send(const ChatRequest(meal: MealType.lunch));
    expect(reply, isA<RecommendReply>());
    expect(captured, {'meal_type': 'lunch'});
    final slow = SupabaseChatRepository(
        invoke: (p, {required method, body, query}) => Completer<FunctionResponse>().future,
        timeout: const Duration(milliseconds: 10));
    await expectLater(
        slow.send(const ChatRequest(meal: MealType.lunch)), throwsA(isA<ChatOffline>()));
  });

  test('send: body hỏng thành ChatException, không lộ lỗi thô', () async {
    SupabaseChatRepository repo(Object? data) => SupabaseChatRepository(
        invoke: (p, {required method, body, query}) async =>
            FunctionResponse(data: data, status: 200));
    const req = ChatRequest(meal: MealType.lunch);
    await expectLater(repo('x').send(req), throwsA(isA<ChatFailed>()));
    await expectLater(
        repo({'status': 'logged', 'logged': 'x'}).send(req), throwsA(isA<ChatFailed>()));
  });

  test('mealBudget gọi RPC với p_meal_type', () async {
    String? fn;
    Map<String, Object>? params;
    final r = SupabaseChatRepository(rpc: (f, p) async {
      fn = f;
      params = p;
      return {
        'meal_type': 'dinner',
        'status': 'ok',
        'target_kcal': 612,
        'base_kcal': 590,
        'remaining_kcal': 816,
        'daily_kcal': 1968
      };
    });
    final b = await r.mealBudget(MealType.dinner);
    expect(fn, 'meal_calorie_budget');
    expect(params, {'p_meal_type': 'dinner'});
    expect(b.targetKcal, 612);
    expect(b.remainingKcal, 816);
  });

  test('mealBudget: lỗi RPC và body hỏng', () async {
    final noProfile = SupabaseChatRepository(
        rpc: (f, p) async => throw const PostgrestException(message: 'PROFILE_NOT_FOUND'));
    await expectLater(
        noProfile.mealBudget(MealType.lunch), throwsA(isA<ChatProfileMissing>()));
    final inDetails = SupabaseChatRepository(
        rpc: (f, p) async =>
            throw const PostgrestException(message: 'x', details: 'PROFILE_NOT_FOUND'));
    await expectLater(
        inDetails.mealBudget(MealType.lunch), throwsA(isA<ChatProfileMissing>()));
    final other = SupabaseChatRepository(
        rpc: (f, p) async => throw const PostgrestException(message: 'boom'));
    await expectLater(other.mealBudget(MealType.lunch), throwsA(isA<ChatFailed>()));
    final bad = SupabaseChatRepository(rpc: (f, p) async => 'x');
    await expectLater(
        bad.mealBudget(MealType.lunch),
        throwsA(isA<ChatFailed>().having((e) => e.code, 'code', 'BAD_RESPONSE')));
  });
}
