// Luật ảnh món: định dạng, dung lượng, đường dẫn lưu trữ.
const kMaxImageBytes = 5 * 1024 * 1024;

/// Đuôi chuẩn hoá (jpg/png/webp) theo tên file, không có đuôi thì đoán theo mime; không hợp lệ -> null.
String? imageExt(String name, {String? mimeType}) {
  final dot = name.lastIndexOf('.');
  if (dot >= 0 && dot < name.length - 1) {
    return switch (name.substring(dot + 1).toLowerCase()) {
      'jpg' || 'jpeg' => 'jpg',
      'png' => 'png',
      'webp' => 'webp',
      _ => null,
    };
  }
  return switch (mimeType?.toLowerCase()) {
    'image/jpeg' => 'jpg',
    'image/png' => 'png',
    'image/webp' => 'webp',
    _ => null,
  };
}

String? checkImage({required String name, required int bytes, String? mimeType}) {
  if (imageExt(name, mimeType: mimeType) == null) {
    return 'Chỉ nhận ảnh JPG, PNG hoặc WebP';
  }
  if (bytes > kMaxImageBytes) return 'Ảnh lớn hơn 5 MB';
  return null;
}

String imagePath(String uid, int millis, String ext) => '$uid/$millis.$ext';

String contentTypeFor(String ext) => switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
