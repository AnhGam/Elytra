import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Kho mã hoá trên máy (Android Keystore) cho dữ liệu sức khoẻ: bản khai báo thể trạng, hồ sơ dinh dưỡng.
/// Lỗi kho (vd. khoá hỏng sau khi khôi phục bản sao lưu) coi như không có dữ liệu, không làm app dừng.
const _storage = FlutterSecureStorage();

Future<String?> secureRead(String key) async {
  try {
    return await _storage.read(key: key);
  } catch (_) {
    return null;
  }
}

Future<void> secureWrite(String key, String value) async {
  try {
    await _storage.write(key: key, value: value);
  } catch (_) {}
}

Future<void> secureDelete(String key) async {
  try {
    await _storage.delete(key: key);
  } catch (_) {}
}
