import 'package:elytra/features/auth/auth_repository.dart';
import 'package:elytra/features/profile/name_rules.dart';
import 'package:elytra/main.dart';

abstract class ProfileRepository {
  /// Đổi tên hiển thị. Ném [ArgumentError] nếu tên không hợp lệ (không gọi mạng).
  Future<void> updateName(String name);

  /// Bật/tắt chế độ ăn chay (`profiles.dietary_preference`).
  Future<void> setVegetarian(bool on);

  Future<void> changePassword(String password);
}

class SupabaseProfileRepository implements ProfileRepository {
  static const _timeout = Duration(seconds: 15);

  @override
  Future<void> updateName(String name) async {
    final error = validateDisplayName(name);
    if (error != null) throw ArgumentError(error);
    await _update({'full_name': name.trim()});
  }

  @override
  Future<void> setVegetarian(bool on) =>
      _update({'dietary_preference': on ? 'vegetarian' : 'none'});

  @override
  Future<void> changePassword(String password) =>
      authRepo.updatePassword(password).timeout(_timeout);

  Future<void> _update(Map<String, dynamic> values) async {
    await supabase
        .from('profiles')
        .update(values)
        .eq('id', supabase.auth.currentUser!.id)
        .timeout(_timeout);
  }
}

final ProfileRepository profileRepo = SupabaseProfileRepository();
