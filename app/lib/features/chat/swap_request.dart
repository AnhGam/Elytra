import '../recipes/recipe_text.dart';

/// Cụm (đã bỏ dấu, chữ thường) cho biết người dùng muốn đổi món đang gợi ý.
/// Bổ sung cụm mới vào đây.
const kSwapPhrases = [
  'doi mon',
  'mon khac',
  'doi sang mon', // không dùng 'doi sang': khớp nhầm "đổi sang bữa trưa"
  'cai khac',
  'khong thich mon nay',
  'an mon khac',
  'khac di',
];

/// Câu gõ tự do có phải yêu cầu đổi món không. So theo từ trọn vẹn trên chữ đã bỏ
/// dấu, để "Đổi món khác đi", "doi mon khac di", "MÓN KHÁC" đều nhận ra.
bool isSwapRequest(String text) {
  final words = removeDiacritics(composeVietnamese(text))
      .split(RegExp(r'[^a-z0-9]+'))
      .where((w) => w.isNotEmpty)
      .join(' ');
  if (words.isEmpty) return false;
  final padded = ' $words ';
  return kSwapPhrases.any((p) => padded.contains(' $p '));
}
