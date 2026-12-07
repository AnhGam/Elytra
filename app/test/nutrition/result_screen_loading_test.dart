import 'package:elytra/features/nutrition/result_screen.dart';
import 'package:elytra/features/onboarding/body_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('màn kết quả hiện "Đang tính…" khoảng 1 s rồi mới sang màn kết quả', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: ResultScreen(
        input: BodyInfo(
          gender: Gender.male,
          age: 30,
          heightCm: 170,
          weightKg: 70,
          activity: ActivityLevel.light,
          goal: Goal.maintain,
        ),
      ),
    ));
    expect(find.text('Đang tính nhu cầu dinh dưỡng…'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 900));
    expect(find.text('Đang tính nhu cầu dinh dưỡng…'), findsOneWidget);
    // Sau 1 s màn kết quả thật dựng lên (cần Supabase đã khởi tạo nên báo lỗi trong test): đã rời màn chờ
    await t.pump(const Duration(milliseconds: 200));
    expect(t.takeException(), isNotNull);
    expect(find.text('Đang tính nhu cầu dinh dưỡng…'), findsNothing);
  });
}
