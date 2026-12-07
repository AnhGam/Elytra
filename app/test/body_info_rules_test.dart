import 'package:flutter_test/flutter_test.dart';

import 'package:elytra/features/onboarding/body_info.dart';
import 'package:elytra/features/onboarding/body_info_rules.dart';

void main() {
  group('targetWeightRange (người 170 cm, 65 kg)', () {
    test('Giảm cân: 48–64 kg, mặc định 60', () {
      final r = targetWeightRange(Goal.loseWeight, 170, 65);
      expect(r.min, 48);
      expect(r.max, 64);
      expect(r.initial, 60);
    });

    test('Tăng cân: 66–80 kg, mặc định 70', () {
      final r = targetWeightRange(Goal.gainWeight, 170, 65);
      expect(r.min, 66);
      expect(r.max, 80);
      expect(r.initial, 70);
    });
  });

  group('weeksToTarget', () {
    BodyInfo info(Goal goal, double? target) => BodyInfo(
      gender: Gender.male,
      age: 25,
      heightCm: 170,
      weightKg: 65,
      activity: ActivityLevel.moderate,
      goal: goal,
      targetWeightKg: target,
    );

    test(
      'Giảm 5 kg → 12 tuần (5 ÷ 0,45 = 11,1 → làm tròn lên)',
      () => expect(info(Goal.loseWeight, 60).weeksToTarget, 12),
    );
    test(
      'Tăng 5 kg → 17 tuần',
      () => expect(info(Goal.gainWeight, 70).weeksToTarget, 17),
    );

    test(
      'Giảm 4,5 kg → đúng 10 tuần (không bị sai số số thực thành 11)',
      () => expect(estimateWeeks(Goal.loseWeight, 65, 60.5), 10),
    );
    test(
      'Duy trì → không có lộ trình',
      () => expect(info(Goal.maintain, null).weeksToTarget, isNull),
    );
  });

  test('BMI người mẫu = 22,5, Bình thường', () {
    final v = bmi(170, 65);
    expect(v, closeTo(22.5, 0.05));
    expect(bmiCategory(v), 'Bình thường');
  });

  test(
    'Cảnh báo BMI thấp: 170 cm, mục tiêu 48 kg → BMI 16,6; nên từ 54 kg',
    () {
      expect(bmi(170, 48), lessThan(healthyBmiMin));
      expect(minHealthyWeightKg(170), 54);
      expect(bmi(170, 54), greaterThanOrEqualTo(healthyBmiMin));
    },
  );

  group('Mục tiêu không đạt được (không ném lỗi)', () {
    test('170 cm, 45 kg: không cho Giảm cân, khoảng = cân nặng hiện tại', () {
      expect(goalBlockedReason(Goal.loseWeight, 170, 45), isNotNull);
      final r = targetWeightRange(Goal.loseWeight, 170, 45);
      expect((r.min, r.max, r.initial), (45, 45, 45));
      expect(goalBlockedReason(Goal.gainWeight, 170, 45), isNull);
      expect(goalBlockedReason(Goal.maintain, 170, 45), isNull);
    });

    test('300 kg: không cho Tăng cân', () {
      expect(goalBlockedReason(Goal.gainWeight, 170, 300), isNotNull);
      expect(targetWeightRange(Goal.gainWeight, 170, 300).max, 300);
      expect(goalBlockedReason(Goal.loseWeight, 170, 300), isNull);
    });

    test('Biên: 170 cm, 49 kg vẫn giảm được về 48 kg', () {
      expect(goalBlockedReason(Goal.loseWeight, 170, 49), isNull);
      expect(goalBlockedReason(Goal.loseWeight, 170, 48.5), isNotNull);
    });
  });
}
