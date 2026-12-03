import 'package:intl/intl.dart';

import 'package:elytra/features/onboarding/body_info.dart';

/// Số kiểu VN: "52", "52,5", "1.936".
final profileDecimal = NumberFormat('#,##0.#', 'vi');
final profileInt = NumberFormat('#,##0', 'vi');

/// BMI một chữ số thập phân: "20,3".
final profileBmi = NumberFormat('0.0', 'vi');

String genderLabel(Gender g) => switch (g) {
      Gender.male => 'Nam',
      Gender.female => 'Nữ',
    };

String goalLabel(Goal g) => switch (g) {
      Goal.loseWeight => 'Giảm cân',
      Goal.maintain => 'Duy trì cân nặng',
      Goal.gainWeight => 'Tăng cân',
    };

/// Mức vận động trên thẻ Thể trạng: "Vận động vừa (3–5 buổi/tuần)".
String activitySummary(ActivityLevel a) => switch (a) {
      ActivityLevel.sedentary => 'Ít vận động',
      ActivityLevel.light => 'Vận động nhẹ (1–3 buổi/tuần)',
      ActivityLevel.moderate => 'Vận động vừa (3–5 buổi/tuần)',
      ActivityLevel.active => 'Năng động (6–7 buổi/tuần)',
      ActivityLevel.veryActive => 'Rất năng động',
    };

/// Tên và mô tả ở ô chọn mức vận động (giống bước 3 onboarding).
(String, String) activityOption(ActivityLevel a) => switch (a) {
      ActivityLevel.sedentary => ('Ít vận động', 'Ngồi nhiều, hầu như không tập'),
      ActivityLevel.light => ('Nhẹ · 1–3 buổi/tuần', 'Tập nhẹ hoặc đi bộ nhanh'),
      ActivityLevel.moderate => ('Vừa · 3–5 buổi/tuần', 'Gym, chạy bộ, thể thao đều đặn'),
      ActivityLevel.active => ('Năng động · 6–7 buổi/tuần', 'Tập cường độ cao gần mỗi ngày'),
      ActivityLevel.veryActive => ('Rất năng động', 'Lao động nặng, tập 2 lần/ngày'),
    };

/// Chữ trên avatar: chữ đầu của từ đầu và từ cuối ("Lan Anh" → "LA").
String nameInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '';
  final first = parts.first.substring(0, 1);
  final last = parts.length > 1 ? parts.last.substring(0, 1) : '';
  return (first + last).toUpperCase();
}
