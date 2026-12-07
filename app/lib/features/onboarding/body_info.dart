import 'dart:convert';

enum Gender {
  male,
  female;

  /// Ngược với `toJson`; 'other' và giá trị lạ -> null.
  static Gender? fromApi(String? v) => switch (v) {
        'male' => Gender.male,
        'female' => Gender.female,
        _ => null,
      };
}

enum ActivityLevel {
  sedentary,
  light,
  moderate,
  active,
  veryActive;

  /// Ngược với `BodyInfo.toJson`; giá trị lạ -> null.
  static ActivityLevel? fromApi(String? v) => switch (v) {
        'sedentary' => ActivityLevel.sedentary,
        'light' => ActivityLevel.light,
        'moderate' => ActivityLevel.moderate,
        'active' => ActivityLevel.active,
        'very_active' => ActivityLevel.veryActive,
        _ => null,
      };
}

/// Giảm cân · Duy trì · Tăng cân (khớp cột `goal` của bảng `profiles`:
/// lose_weight / maintain / gain_weight)
enum Goal {
  loseWeight,
  maintain,
  gainWeight;

  /// Ngược với `BodyInfo.toJson`; giá trị lạ -> null.
  static Goal? fromApi(String? v) => switch (v) {
        'lose_weight' => Goal.loseWeight,
        'maintain' => Goal.maintain,
        'gain_weight' => Goal.gainWeight,
        _ => null,
      };
}

/// Số tuần ước tính để đi từ cân nặng hiện tại tới mục tiêu, làm tròn lên.
/// Giảm 0,45 kg/tuần (≈ thâm hụt 500 kcal/ngày × 7 ÷ 7.700 kcal mỗi kg mỡ),
/// tăng 0,3 kg/tuần. Tính bằng số nguyên (đơn vị 0,1 kg) để tránh sai số
/// số thực, vd. 4,5 ÷ 0,45 phải ra đúng 10 tuần.
int estimateWeeks(Goal goal, double currentKg, double targetKg) {
  final diff10 = ((targetKg - currentKg).abs() * 10).round(); // chênh lệch × 10
  return goal == Goal.loseWeight
      ? (diff10 * 10 + 44) ~/
            45 // ⌈diff ÷ 0,45⌉
      : (diff10 + 2) ~/ 3; // ⌈diff ÷ 0,3⌉
}

class BodyInfo {
  final Gender gender;
  final int age;
  final double heightCm;
  final double weightKg;
  final ActivityLevel activity;
  final Goal goal;
  final double? targetWeightKg;
  final int? workoutHoursPerDay;
  final bool preferGymCutting;
  final bool preferHealthyEating;

  const BodyInfo({
    required this.gender,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.activity,
    required this.goal,
    this.targetWeightKg,
    this.workoutHoursPerDay,
    this.preferGymCutting = false,
    this.preferHealthyEating = false,
  });

  /// Ngược với `jsonEncode(toJson())` (bản nháp lưu trên máy); hỏng / thiếu trường → null.
  static BodyInfo? tryDecode(String raw) {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final gender = Gender.fromApi(j['gender'] as String?);
      final activity = ActivityLevel.fromApi(j['activity_level'] as String?);
      final goal = Goal.fromApi(j['goal'] as String?);
      if (gender == null || activity == null || goal == null) return null;
      return BodyInfo(
        gender: gender,
        age: (j['age'] as num).toInt(),
        heightCm: (j['height_cm'] as num).toDouble(),
        weightKg: (j['weight_kg'] as num).toDouble(),
        activity: activity,
        goal: goal,
        targetWeightKg: (j['target_weight_kg'] as num?)?.toDouble(),
        workoutHoursPerDay: (j['workout_hours_per_day'] as num?)?.toInt(),
        preferGymCutting: j['prefer_gym_cutting'] == true,
        preferHealthyEating: j['prefer_healthy_eating'] == true,
      );
    } catch (_) {
      return null;
    }
  }

  bool get hasGoalPlan => goal != Goal.maintain;
  int get totalSteps => hasGoalPlan ? 6 : 4;
  int get birthYear => DateTime.now().year - age;

  int? get weeksToTarget {
    if (!hasGoalPlan || targetWeightKg == null) return null;
    return estimateWeeks(goal, weightKg, targetWeightKg!);
  }

  Map<String, dynamic> toJson({bool save = false}) => {
    'gender': gender.name,
    'age': age,
    'height_cm': heightCm,
    'weight_kg': weightKg,
    'activity_level': const {
      ActivityLevel.sedentary: 'sedentary',
      ActivityLevel.light: 'light',
      ActivityLevel.moderate: 'moderate',
      ActivityLevel.active: 'active',
      ActivityLevel.veryActive: 'very_active',
    }[activity],
    'goal': const {
      Goal.loseWeight: 'lose_weight',
      Goal.maintain: 'maintain',
      Goal.gainWeight: 'gain_weight',
    }[goal],
    'target_weight_kg': hasGoalPlan ? targetWeightKg : null,
    'workout_hours_per_day': hasGoalPlan ? workoutHoursPerDay : null,
    'prefer_gym_cutting': hasGoalPlan && preferGymCutting,
    'prefer_healthy_eating': hasGoalPlan && preferHealthyEating,
    'save': save,
  };
}
