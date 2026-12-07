import 'dart:convert';

import 'package:elytra/core/pending_onboarding.dart';
import 'package:elytra/features/onboarding/body_info.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _info = BodyInfo(
  gender: Gender.female,
  age: 25,
  heightCm: 160,
  weightKg: 55.5,
  activity: ActivityLevel.moderate,
  goal: Goal.loseWeight,
  targetWeightKg: 50,
  workoutHoursPerDay: 1,
  preferGymCutting: true,
);

void main() {
  tearDown(() => pendingBodyInfo.value = null);

  test('tryDecode đọc lại đúng bản toJson; JSON hỏng / thiếu trường → null', () {
    final back = BodyInfo.tryDecode(jsonEncode(_info.toJson()))!;
    expect(back.toJson(), _info.toJson());
    expect(BodyInfo.tryDecode('{oops'), isNull);
    expect(BodyInfo.tryDecode('{"gender":"male"}'), isNull);
    expect(BodyInfo.tryDecode('[]'), isNull);
  });

  test('bản nháp trên máy được nạp lúc mở app, đổi thì ghi, xoá thì xoá', () async {
    FlutterSecureStorage.setMockInitialValues({pendingBodyInfoKey: jsonEncode(_info.toJson())});
    await loadPendingBodyInfo();
    expect(pendingBodyInfo.value?.weightKg, 55.5);

    const store = FlutterSecureStorage();
    pendingBodyInfo.value = null;
    await Future<void>.delayed(Duration.zero);
    expect(await store.read(key: pendingBodyInfoKey), isNull);

    pendingBodyInfo.value = _info;
    await Future<void>.delayed(Duration.zero);
    expect(BodyInfo.tryDecode((await store.read(key: pendingBodyInfoKey))!)?.age, 25);
  });

  test('bản nháp hỏng → bỏ qua và xoá khỏi máy', () async {
    FlutterSecureStorage.setMockInitialValues({pendingBodyInfoKey: 'không phải json'});
    await loadPendingBodyInfo();
    expect(pendingBodyInfo.value, isNull);
    expect(await const FlutterSecureStorage().read(key: pendingBodyInfoKey), isNull);
  });
}
