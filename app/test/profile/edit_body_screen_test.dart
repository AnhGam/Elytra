import 'dart:io';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/meal_logs/diary_scope.dart';
import 'package:elytra/features/meal_logs/diary_store.dart';
import 'package:elytra/features/nutrition/nutrition_calculator.dart';
import 'package:elytra/features/onboarding/body_info.dart';
import 'package:elytra/features/profile/edit_body_screen.dart';
import 'package:elytra/features/profile/profile_labels.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../helpers/fake_meal_log_repository.dart';
import '../helpers/fake_recipe_repository.dart';
import '../helpers/profile_fixtures.dart';

String kcalVi(double v) => NumberFormat('#,##0', 'vi').format(v.round());

void main() {
  late FakeRecipeRepository recipes;
  late RecipeCatalog catalog;
  late FakeMealLogRepository logs;
  late DiaryStore diary;
  late List<BodyInfo> saved;
  Object? saveError;

  setUp(() {
    recipes = FakeRecipeRepository()..profile = lanAnh;
    catalog = RecipeCatalog(repo: recipes);
    logs = FakeMealLogRepository();
    diary = DiaryStore(
      repo: logs,
      now: () => DateTime(2026, 12, 3, 10),
      scheduleMidnight: false,
    );
    saved = [];
    saveError = null;
  });
  tearDown(() {
    diary.dispose();
    catalog.dispose();
  });

  /// Trang gốc có nút mở màn Sửa thể trạng (để kiểm tra pop + snackbar).
  Future<void> pumpEditBody(
    WidgetTester t, {
    UserNutritionProfile? profile,
  }) async {
    t.view.physicalSize = const Size(390, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    if (profile != null) recipes.profile = profile;
    await catalog.refresh();
    await t.pumpWidget(
      MaterialApp(
        // Scope bọc cả Navigator để màn được push vẫn thấy
        builder: (_, child) => DiaryScope(
          store: diary,
          child: RecipeScope(catalog: catalog, child: child!),
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EditBodyScreen(
                      now: () => DateTime(2026, 12, 3, 10),
                      save: (info) async {
                        saved.add(info);
                        final e = saveError;
                        if (e != null) throw e;
                      },
                    ),
                  ),
                ),
                child: const Text('MỞ'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('MỞ'));
    await t.pumpAndSettle();
  }

  FilledButton saveButton(WidgetTester t) =>
      t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Lưu thay đổi'));

  testWidgets('B1 điền sẵn từ hồ sơ; đổi cân nặng thì thẻ so sánh cũ → mới', (
    t,
  ) async {
    await pumpEditBody(t);
    expect(find.text('Nam'), findsOneWidget);
    expect(find.text('Nữ'), findsOneWidget);
    expect(find.text('Khác'), findsNothing);
    expect(find.text('22'), findsOneWidget);
    expect(find.text('160'), findsOneWidget);
    expect(find.text('52'), findsOneWidget);
    expect(find.text('Vừa · 3–5 buổi/tuần'), findsOneWidget);
    expect(find.text('Gym, chạy bộ, thể thao đều đặn'), findsOneWidget);
    // Chưa đổi gì thì khoá Lưu
    expect(saveButton(t).onPressed, isNull);

    await t.enterText(find.byKey(const Key('weight')), '55');
    await t.tap(find.text('Giảm cân'));
    await t.pump();
    final next = NutritionCalculator.compute(
      const BodyInfo(
        gender: Gender.female,
        age: 22,
        heightCm: 160,
        weightKg: 55,
        activity: ActivityLevel.moderate,
        goal: Goal.loseWeight,
      ),
    );
    expect(find.text('1.936'), findsOneWidget);
    expect(find.text('${kcalVi(next.targetKcal)} kcal'), findsOneWidget);
    expect(
      find.textContaining(
        'TDEE ${kcalVi(next.tdee)} kcal · giảm 500 kcal/ngày',
      ),
      findsOneWidget,
    );
    expect(saveButton(t).onPressed, isNotNull);
    expect(
      find.text(
        'Mục tiêu mới áp dụng từ hôm nay. Biểu đồ các ngày trước giữ '
        'mục tiêu lúc đó.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('B2 hồ sơ gender other: không chọn sẵn, Lưu khoá tới khi chọn', (
    t,
  ) async {
    await pumpEditBody(
      t,
      profile: const UserNutritionProfile(
        fullName: 'Lan Anh',
        targetKcal: 1936,
        age: 22,
        heightCm: 160,
        weightKg: 52,
        activity: ActivityLevel.moderate,
        goal: Goal.maintain,
      ),
    );
    expect(find.byKey(const Key('compare-card')), findsNothing);
    expect(saveButton(t).onPressed, isNull);
    await t.tap(find.text('Nữ'));
    await t.pump();
    expect(find.byKey(const Key('compare-card')), findsOneWidget);
    expect(saveButton(t).onPressed, isNotNull);
  });

  testWidgets(
    'B3 lưu: gọi save rồi làm mới hồ sơ, hôm nay và lịch sử đang cache',
    (t) async {
      await diary.ensureHistory('2026-11-27', '2026-12-03');
      await pumpEditBody(t);
      final profileCalls = recipes.fetchProfileCalls;
      logs.calls.clear();

      await t.enterText(find.byKey(const Key('weight')), '55');
      await t.pump();
      await t.tap(find.text('Lưu thay đổi'));
      await t.pumpAndSettle();

      expect(saved.single.weightKg, 55);
      expect(saved.single.gender, Gender.female);
      expect(saved.single.targetWeightKg, isNull);
      expect(recipes.fetchProfileCalls, profileCalls + 1);
      expect(logs.calls, contains(('getDay', '2026-12-03')));
      expect(
        logs.calls,
        contains(('getHistory', ('2026-11-27', '2026-12-03'))),
      );
      // Đã đóng màn và báo
      expect(find.text('Sửa thể trạng'), findsNothing);
      expect(find.text('Đã cập nhật mục tiêu'), findsOneWidget);
    },
  );

  testWidgets('B4 lưu lỗi: giữ form, snackbar, không làm mới', (t) async {
    saveError = const SocketException('x');
    await pumpEditBody(t);
    final profileCalls = recipes.fetchProfileCalls;
    await t.enterText(find.byKey(const Key('weight')), '55');
    await t.pump();
    await t.tap(find.text('Lưu thay đổi'));
    await t.pumpAndSettle();
    expect(find.text('Sửa thể trạng'), findsOneWidget);
    expect(find.text('Chưa lưu được, thử lại'), findsOneWidget);
    expect(recipes.fetchProfileCalls, profileCalls);
    expect(saveButton(t).onPressed, isNotNull);
  });

  testWidgets('B5 ngoài giới hạn: báo lỗi, khoá Lưu, ẩn thẻ so sánh', (
    t,
  ) async {
    await pumpEditBody(t);
    await t.enterText(find.byKey(const Key('age')), '10');
    await t.pump();
    expect(find.text('Tuổi từ 18 đến 100'), findsOneWidget);
    expect(find.byKey(const Key('compare-card')), findsNothing);
    expect(saveButton(t).onPressed, isNull);
  });

  testWidgets('B6 cân nặng làm BMI dưới 18,5: cảnh báo, vẫn cho lưu', (
    t,
  ) async {
    await pumpEditBody(t);
    await t.enterText(find.byKey(const Key('weight')), '45');
    await t.pump();
    expect(
      find.textContaining('thấp hơn mức bình thường (18,5)'),
      findsOneWidget,
    );
    expect(saveButton(t).onPressed, isNotNull);
  });

  testWidgets('B8 3 chip Mục tiêu cùng 1 hàng ở bề ngang 390, canh trái', (
    t,
  ) async {
    await pumpEditBody(t);
    for (final selected in Goal.values) {
      await t.tap(find.text(goalLabel(selected)));
      await t.pump();
      final ys = [
        for (final g in Goal.values) t.getCenter(find.text(goalLabel(g))).dy,
      ];
      expect(ys.toSet(), hasLength(1), reason: 'đang chọn $selected');
      expect(t.getTopLeft(find.byKey(const Key('goal-pills'))).dx, 24);
    }
  });

  testWidgets('B9 Lưu: đổi 1 ô thì bật (nền primaryDark), trả về cũ thì khoá', (
    t,
  ) async {
    await pumpEditBody(
      t,
      profile: const UserNutritionProfile(
        fullName: 'Lan Anh',
        targetKcal: 2000,
        gender: Gender.female,
        age: 22,
        heightCm: 165,
        weightKg: 65,
        activity: ActivityLevel.moderate,
        goal: Goal.maintain,
      ),
    );
    expect(find.text('65'), findsOneWidget);
    expect(saveButton(t).onPressed, isNull);

    await t.enterText(find.byKey(const Key('weight')), '60');
    await t.pump();
    final on = saveButton(t);
    expect(on.onPressed, isNotNull);
    expect(on.style!.backgroundColor!.resolve({}), AppColors.primaryDark);
    expect(on.style!.foregroundColor!.resolve({}), AppColors.surface);

    await t.enterText(find.byKey(const Key('weight')), '65');
    await t.pump();
    expect(saveButton(t).onPressed, isNull);

    // Ô khác cũng vậy
    await t.enterText(find.byKey(const Key('age')), '23');
    await t.pump();
    expect(saveButton(t).onPressed, isNotNull);
    await t.enterText(find.byKey(const Key('age')), '22');
    await t.pump();
    expect(saveButton(t).onPressed, isNull);
  });

  testWidgets('B7 nhập số thập phân bằng dấu phẩy', (t) async {
    await pumpEditBody(t);
    await t.enterText(find.byKey(const Key('weight')), '52,5');
    await t.pump();
    await t.tap(find.text('Lưu thay đổi'));
    await t.pumpAndSettle();
    expect(saved.single.weightKg, 52.5);
  });
}
