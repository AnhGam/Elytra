import 'dart:io';

import 'package:elytra/features/admin/admin_repository.dart';
import 'package:elytra/features/community/community_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('A1 mapAiError', () {
    expect(mapAiError(FunctionException(status: 403)), isA<Forbidden>());
    expect(mapAiError(FunctionException(status: 404)), isA<RecipeNotFound>());
    expect(mapAiError(FunctionException(status: 409)), isA<RecipeNotPending>());
    expect(mapAiError(const SocketException('x')), isA<NetworkFailure>());
    expect(mapAiError(FunctionException(status: 500)), isA<UnknownFailure>());
  });

  test('A2 401 → UNAUTHORIZED', () {
    final f = mapAiError(FunctionException(status: 401));
    expect(f, isA<UnknownFailure>());
    expect((f as UnknownFailure).code, 'UNAUTHORIZED');
  });

  test('A3 constructor không chạm supabase', () {
    expect(SupabaseAdminRepository.new, returnsNormally);
  });
}
