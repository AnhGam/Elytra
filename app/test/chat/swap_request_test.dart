import 'package:elytra/features/chat/swap_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nhận câu đổi món: có dấu, không dấu, viết hoa', () {
    for (final t in [
      'Đổi món khác đi',
      'doi mon khac di',
      'MÓN KHÁC',
      'đổi sang món gì nhẹ hơn',
      'Không thích món này',
      'ăn món khác được không?',
      'khác đi',
      'đổi cái khác',
      'đổi sang món khác',
    ]) {
      expect(isSwapRequest(t), isTrue, reason: t);
    }
  });

  test('câu không phải đổi món', () {
    for (final t in [
      'món nước ít dầu',
      'cách nấu món này',
      'món này bao nhiêu kcal',
      'đổi sang bữa trưa',
      '',
    ]) {
      expect(isSwapRequest(t), isFalse, reason: t);
    }
  });
}
