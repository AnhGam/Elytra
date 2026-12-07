import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/community_fixtures.dart';
import '../helpers/fake_admin_repository.dart';
import '../helpers/fake_recipe_repository.dart';
import '../helpers/test_app.dart';

void main() {
  late FakeAdminRepository admin;
  late AdminGate gate;
  late RecipeCatalog catalog;

  setUp(() {
    admin = FakeAdminRepository()
      ..ingredientRows = [for (final r in ingredientRows) AdminIngredient.fromRow(r)]
      ..categoriesList = const [
        IngredientCategory(id: 3, name: 'Hạt, quả giàu đạm, béo'),
        IngredientCategory(id: 7, name: 'Thuỷ sản'),
      ];
    gate = AdminGate(check: () async => true);
    catalog = RecipeCatalog(
      repo: FakeRecipeRepository()
        ..allergens = const [
          Allergen(id: 2, nameVi: 'Trứng'),
          Allergen(id: 4, nameVi: 'Đậu phộng'),
        ],
    );
  });

  tearDown(() {
    gate.dispose();
    catalog.dispose();
  });

  String loc(GoRouter r) => r.routerDelegate.currentConfiguration.last.matchedLocation;

  /// Mở danh sách nguyên liệu rồi chạm [name] (hoặc nút Thêm khi null).
  Future<GoRouter> openForm(WidgetTester t, [String? name = 'Đậu phụ']) async {
    t.view.physicalSize = const Size(390, 2600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await gate.refresh();
    await catalog.ensureLoaded();
    final router = await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: catalog,
        admin: gate,
        adminRepository: admin,
        initialLocation: '/admin');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('admin-segment-1')));
    await t.pumpAndSettle();
    await t.tap(name == null ? find.text('Thêm') : find.text(name));
    await t.pumpAndSettle();
    return router;
  }

  Future<void> save(WidgetTester t) async {
    await t.tap(find.widgetWithText(FilledButton, 'Lưu'));
    await t.pumpAndSettle();
  }

  String? errorOf(WidgetTester t, String key) =>
      t.widget<TextField>(find.byKey(Key(key))).decoration?.errorText;

  testWidgets('L3 tổng macro > 100: dòng tổng đỏ, banner, chặn gửi', (t) async {
    await openForm(t);
    expect(find.text('Sửa nguyên liệu'), findsOneWidget);
    expect(find.text('A00001'), findsOneWidget);
    // 10,5 + 5 + 2 + 0,5 = 18
    expect(find.text('Đạm + Béo + Bột + Xơ = 18 / 100 g'), findsOneWidget);
    await t.enterText(find.byKey(const Key('field-carbs')), '85,5');
    await t.pump();
    expect(find.text('Đạm + Béo + Bột + Xơ = 101,5 / 100 g'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    await save(t);
    expect(admin.savedForms, isEmpty);
    expect(find.text('Chưa lưu được'), findsOneWidget);
    expect(find.text('Tổng đạm, béo, bột đường và xơ không được vượt 100 g.'), findsOneWidget);
  });

  testWidgets('L3b lỗi app theo ô: tên ngắn, calo ngoài khoảng', (t) async {
    await openForm(t);
    await t.enterText(find.byKey(const Key('field-name-vi')), 'Đ');
    await t.enterText(find.byKey(const Key('field-kcal')), '950');
    await save(t);
    expect(errorOf(t, 'field-name-vi'), 'Tên từ 2 đến 150 ký tự');
    expect(errorOf(t, 'field-kcal'), 'Từ 0 đến 900 kcal');
    expect(admin.savedForms, isEmpty);
    // Sửa lại thì lỗi mất ngay
    await t.enterText(find.byKey(const Key('field-kcal')), '95');
    await t.pump();
    expect(errorOf(t, 'field-kcal'), isNull);
  });

  testWidgets('L4 lỗi server hint=name_vi hiện dưới ô Tên', (t) async {
    await openForm(t);
    admin.failOnce['saveIngredient'] = const FieldFailure(field: 'name_vi', step: null);
    await save(t);
    expect(errorOf(t, 'field-name-vi'),
        'Tên tiếng Việt 2–150 ký tự, tên tiếng Anh tối đa 150 ký tự');
    expect(find.text('Chưa lưu được'), findsOneWidget);
  });

  testWidgets('L4b lỗi server hint=macros hiện ở dòng tổng', (t) async {
    await openForm(t);
    admin.failOnce['saveIngredient'] = const FieldFailure(field: 'macros', step: null);
    await save(t);
    expect(
        find.descendant(
            of: find.byKey(const Key('macro-sum')),
            matching: find.text('Đạm, béo, bột, xơ mỗi chất 0–100 g và tổng không quá 100 g')),
        findsOneWidget);
  });

  testWidgets('L4c lưu: gửi đúng số (phẩy thập phân), dị ứng, về danh sách + snackbar',
      (t) async {
    await openForm(t);
    await t.enterText(find.byKey(const Key('field-protein')), '12,25');
    await t.tap(find.text('Trứng'));
    await t.pump();
    await save(t);
    final f = admin.savedForms.single;
    expect(f.id, 'i1');
    expect(f.proteinG, 12.25);
    expect(f.densityGPerMl, 1);
    expect(f.allergenIds, {2, 4});
    expect(find.text('Đã lưu “Đậu phụ”'), findsOneWidget);
  });

  testWidgets('L5 xoá nguyên liệu đã dùng → deactivated → dòng thành Đã tắt + câu báo',
      (t) async {
    final router = await openForm(t);
    admin.deleteOutcome = DeleteOutcome.deactivated;
    await t.tap(find.text('Xoá nguyên liệu'));
    await t.pumpAndSettle();
    expect(find.text('Xoá “Đậu phụ”?'), findsOneWidget);
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Xoá')));
    await t.pumpAndSettle();
    expect(admin.deleteCalls, ['i1']);
    expect(loc(router), '/admin');
    expect(find.text('Đậu phụ đang được dùng nên đã chuyển sang tắt'), findsOneWidget);
    // Dòng vẫn hiện, công tắc tắt
    final sw = t.widget<Switch>(
        find.descendant(of: find.byKey(const ValueKey('i1')), matching: find.byType(Switch)));
    expect(sw.value, isFalse);
  });

  testWidgets('L6 xoá chưa dùng → "Đã xoá", về danh sách', (t) async {
    final router = await openForm(t);
    admin.deleteOutcome = DeleteOutcome.deleted;
    await t.tap(find.text('Xoá nguyên liệu'));
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Xoá')));
    await t.pumpAndSettle();
    expect(loc(router), '/admin');
    expect(find.text('Đã xoá “Đậu phụ”'), findsOneWidget);
  });

  testWidgets('L6b huỷ hộp thoại xoá: không gọi', (t) async {
    await openForm(t);
    await t.tap(find.text('Xoá nguyên liệu'));
    await t.pumpAndSettle();
    await t.tap(find.text('Huỷ'));
    await t.pumpAndSettle();
    expect(admin.deleteCalls, isEmpty);
  });

  testWidgets('L7 dropdown nhóm chỉ có nhóm từ categories() (không có nhóm 15); thêm mới',
      (t) async {
    await openForm(t, null);
    expect(find.text('Thêm nguyên liệu'), findsOneWidget);
    expect(find.text('Xoá nguyên liệu'), findsNothing);
    await t.tap(find.byKey(const Key('field-category')));
    await t.pumpAndSettle();
    expect(find.text('Thuỷ sản'), findsWidgets);
    expect(find.text('Món ăn sẵn'), findsNothing);
    await t.tap(find.text('Thuỷ sản').last);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('field-name-vi')), 'Mực ống');
    await t.enterText(find.byKey(const Key('field-kcal')), '73');
    await t.enterText(find.byKey(const Key('field-protein')), '15');
    await t.enterText(find.byKey(const Key('field-fat')), '1');
    await t.enterText(find.byKey(const Key('field-carbs')), '0');
    await save(t);
    final f = admin.savedForms.single;
    expect(f.id, isNull);
    expect(f.categoryId, 7);
    expect(f.fiberG, 0);
    expect(f.sodiumMg, 0);
    expect(f.ediblePct, 100);
  });
}
