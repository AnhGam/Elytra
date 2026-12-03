import 'dart:async';
import 'dart:io';

import 'package:elytra/features/community/community_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('E1 hint → bước', () {
    final f = mapCommunityError(const PostgrestException(
        message: 'VALIDATION_ERROR', hint: 'servings')) as FieldFailure;
    expect(f.step, 0);
    expect(f.field, 'servings');
    expect(stepForField('ingredients'), 1);
    expect(stepForField('instructions'), 2);
    expect(stepForField('lạ'), isNull);
  });

  test('E2 mã riêng', () {
    expect(
        mapCommunityError(const PostgrestException(
            message: 'INGREDIENT_NOT_FOUND', hint: 'ingredients')),
        isA<IngredientUnavailable>());
    expect(
        mapCommunityError(const PostgrestException(
            message: 'RATE_LIMITED', hint: 'Tối đa 5 công thức mỗi ngày')),
        isA<RateLimited>());
    expect(
        mapCommunityError(const PostgrestException(
            message: 'RECIPE_CHANGED', hint: 'submitted_at')),
        isA<RecipeChanged>());
    expect(mapCommunityError(const PostgrestException(message: 'FORBIDDEN')),
        isA<Forbidden>());
    expect(mapCommunityError(const PostgrestException(message: 'RECIPE_LOCKED')),
        isA<RecipeLocked>());
    expect(
        mapCommunityError(const PostgrestException(message: 'RECIPE_NOT_FOUND')),
        isA<RecipeNotFound>());
    expect(
        mapCommunityError(const PostgrestException(message: 'RECIPE_NOT_PENDING')),
        isA<RecipeNotPending>());
  });

  test('E3 lỗi mạng và message lạ', () {
    expect(mapCommunityError(const SocketException('x')), isA<NetworkFailure>());
    expect(mapCommunityError(TimeoutException('t')), isA<NetworkFailure>());
    expect(mapCommunityError(const PostgrestException(message: 'boom')),
        isA<UnknownFailure>());
    expect(mapCommunityError(StateError('?')), isA<UnknownFailure>());
  });

  test('E5 401 và UNAUTHORIZED → UnknownFailure(UNAUTHORIZED)', () {
    final a = mapCommunityError(const PostgrestException(
        message: 'permission denied for function', code: '401'));
    expect((a as UnknownFailure).code, 'UNAUTHORIZED');
    final b = mapCommunityError(const PostgrestException(message: 'UNAUTHORIZED'));
    expect((b as UnknownFailure).code, 'UNAUTHORIZED');
  });

  test('E6 failureMessage', () {
    expect(failureMessage(RateLimited()),
        'Bạn đã gửi 5 món hôm nay, quay lại vào ngày mai');
    expect(failureMessage(NetworkFailure()), isNotEmpty);
  });
}
