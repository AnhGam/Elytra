import 'dart:math' as math;

import 'package:elytra/features/onboarding/body_info.dart';

/// Bước 5.1: các khoảng hợp lệ và giá trị mặc định của wizard thể trạng.
/// Mọi màn trong wizard đọc số từ đây, không tự gõ số riêng.
class BodyInfoLimits {
  const BodyInfoLimits._();

  // Bước 1: tuổi
  static const minAge = 18;
  static const maxAge = 100;
  static const defaultAge = 25;

  // Bước 2: chiều cao, cân nặng
  static const minHeightCm = 50.0;
  static const maxHeightCm = 250.0;
  static const defaultHeightCm = 170.0;
  static const minWeightKg = 20.0;
  static const maxWeightKg = 300.0;
  static const defaultWeightKg = 65.0;

  // Bước 6: số giờ tập mỗi ngày
  static const minWorkoutHours = 0;
  static const maxWorkoutHours = 4;
  static const defaultWorkoutHours = 1;
}

/// Khoảng cân nặng mục tiêu ở bước 5 (chỉ dùng khi Giảm cân / Tăng cân).
/// Ví dụ người 170 cm, 65 kg: giảm 48–64 kg (mặc định 60), tăng 66–80 kg (mặc định 70).
/// Không ném lỗi: mục tiêu không đạt được (xem [goalBlockedReason]) thì trả khoảng 1 điểm = cân nặng hiện tại.
({double min, double max, double initial}) targetWeightRange(
    Goal goal, double heightCm, double weightKg) {
  final r = _rawRange(goal, heightCm, weightKg);
  if (r.min > r.max) return (min: weightKg, max: weightKg, initial: weightKg);
  final initial = goal == Goal.loseWeight ? weightKg - 5 : weightKg + 5;
  return (min: r.min, max: r.max, initial: initial.clamp(r.min, r.max).toDouble());
}

({double min, double max}) _rawRange(Goal goal, double heightCm, double weightKg) {
  final h = heightCm / 100;
  if (goal == Goal.loseWeight) {
    // Thấp nhất: ứng với BMI 16,5 (không thấp hơn minWeightKg); cao nhất: nhẹ hơn hiện tại 1 kg
    return (
      min: math.max(BodyInfoLimits.minWeightKg, (16.5 * h * h).ceilToDouble()),
      max: weightKg - 1,
    );
  }
  // Tăng cân: từ nặng hơn 1 kg tới tối đa +15 kg (không quá maxWeightKg)
  return (min: weightKg + 1, max: math.min(BodyInfoLimits.maxWeightKg, weightKg + 15));
}

/// Lý do không chọn được mục tiêu (null = chọn được). Duy trì luôn chọn được.
/// Ví dụ 170 cm, 45 kg: không còn cân nặng nào thấp hơn mà BMI vẫn ≥ 16,5 → không cho Giảm cân.
String? goalBlockedReason(Goal goal, double heightCm, double weightKg) {
  if (goal == Goal.maintain) return null;
  final r = _rawRange(goal, heightCm, weightKg);
  if (r.min <= r.max) return null;
  return goal == Goal.loseWeight
      ? 'BMI đã thấp, không nên giảm thêm'
      : 'Cân nặng đã ở mức tối đa';
}

/// BMI = cân nặng (kg) / chiều cao (m)²
double bmi(double heightCm, double weightKg) {
  final h = heightCm / 100;
  return weightKg / (h * h);
}

/// Phân loại BMI theo ngưỡng cho người châu Á (giống hàm tính trong database)
String bmiCategory(double value) {
  if (value < 18.5) return 'Gầy';
  if (value < 23) return 'Bình thường';
  if (value < 25) return 'Thừa cân';
  return 'Béo phì';
}

/// Ngưỡng BMI thấp nhất của mức "Bình thường" (người châu Á)
const healthyBmiMin = 18.5;

/// Cân nặng thấp nhất còn ở mức BMI bình thường, làm tròn lên (170 cm → 54 kg)
double minHealthyWeightKg(double heightCm) {
  final h = heightCm / 100;
  return (healthyBmiMin * h * h).ceilToDouble();
}
