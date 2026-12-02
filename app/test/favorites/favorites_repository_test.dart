import 'dart:io';

import 'package:elytra/features/favorites/favorites_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('lỗi trùng (23505 / 409) coi như thành công', () {
    expect(mapFavoriteError(const PostgrestException(message: 'dup', code: '23505')), isNull);
    expect(mapFavoriteError(const PostgrestException(message: 'x', code: '409')), isNull);
  });

  test('409 chỉ so đúng mã, không khớp chuỗi con (UUID, details)', () {
    const uuidDetails = 'Key (recipe_id)=(3f2a4091-0000-4000-8000-000000000409) is not present';
    expect(mapFavoriteError(const PostgrestException(message: 'fk', code: '23503', details: uuidDetails)),
        isA<FavoriteFailed>());
    expect(mapFavoriteError(const PostgrestException(message: 'x', code: 'P0409')), isA<FavoriteFailed>());
    expect(mapFavoriteError(const PostgrestException(message: 'x', details: 'status 409')),
        isA<FavoriteFailed>());
    expect(mapFavoriteError(const SocketException('x')), isA<FavoriteOffline>());
    expect(mapFavoriteError(StateError('x')), isA<FavoriteFailed>());
  });

  test('ClientException (http) nhận là mất mạng', () {
    expect(mapFavoriteError(_ClientException()), isA<FavoriteOffline>());
  });
}

/// Giả lập ClientException của gói http (chỉ nhận diện qua toString).
class _ClientException implements Exception {
  @override
  String toString() => 'ClientException: Connection closed before full header was received';
}
