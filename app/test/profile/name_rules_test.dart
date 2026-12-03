import 'package:elytra/features/profile/name_rules.dart';
import 'package:elytra/features/profile/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('N1 tên: @, 1/2/50/51 ký tự, trim', () {
    expect(validateDisplayName('lan@x'), 'Tên không được chứa @');
    expect(validateDisplayName(' A '), 'Tên từ 2 đến 50 ký tự');
    expect(validateDisplayName('An'), isNull);
    expect(validateDisplayName('a' * 50), isNull);
    expect(validateDisplayName('a' * 51), 'Tên từ 2 đến 50 ký tự');
    expect(validateDisplayName('  An  '), isNull);
  });

  test('N2 updateName chặn ở app, không gọi mạng', () async {
    final repo = SupabaseProfileRepository();
    expect(() => repo.updateName('a@b'), throwsArgumentError);
    expect(() => repo.updateName('A'), throwsArgumentError);
  });
}
