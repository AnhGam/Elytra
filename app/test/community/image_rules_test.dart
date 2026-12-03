import 'package:elytra/features/community/image_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('I1 ảnh: đuôi, mime, 5 MB', () {
    expect(checkImage(name: 'a.JPEG', bytes: 10), isNull);
    expect(checkImage(name: 'a.heic', bytes: 10), 'Chỉ nhận ảnh JPG, PNG hoặc WebP');
    expect(checkImage(name: 'blob', bytes: 10, mimeType: 'image/webp'), isNull);
    expect(checkImage(name: 'blob', bytes: 10), isNotNull);
    expect(checkImage(name: 'a.png', bytes: kMaxImageBytes), isNull);
    expect(checkImage(name: 'a.png', bytes: kMaxImageBytes + 1), 'Ảnh lớn hơn 5 MB');
    expect(imagePath('u1', 1731400000, 'jpg'), 'u1/1731400000.jpg');
    expect(imageExt('x.JPG'), 'jpg');
    expect(imageExt('x.jpeg'), 'jpg');
    expect(contentTypeFor('jpg'), 'image/jpeg');
    expect(contentTypeFor('png'), 'image/png');
    expect(contentTypeFor('webp'), 'image/webp');
  });
}
