import 'dart:io';

import 'package:elytra/features/favorites/favorites_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('lỗi trùng (23505 / 409) coi như thành công', () {
    expect(mapFavoriteError(const PostgrestException(message: 'dup', code: '23505')), isNull);
    expect(mapFavoriteError(const PostgrestException(message: 'x', code: '409')), isNull);
    expect(mapFavoriteError(const PostgrestException(message: 'x', details: 'status 409')), isNull);
    expect(mapFavoriteError(const SocketException('x')), isA<FavoriteOffline>());
    expect(mapFavoriteError(StateError('x')), isA<FavoriteFailed>());
  });
}
