import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/admin/ingredient_list.dart';
import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/community_fixtures.dart';
import '../helpers/fake_admin_repository.dart';
import '../helpers/fake_recipe_repository.dart';
import '../helpers/test_app.dart';

AdminIngredient ing(String id, String code, String vi, {String? en, bool active = true}) =>
    AdminIngredient.fromRow({
      'id': id,
      'code': code,
      'name_vi': vi,
      'name_en': en,
      'category_id': 3,
      'calories_per_100g': 100,
      'is_active': active,
    });

void main() {
  final all = [
    ing('1', 'A00001', 'Đậu phụ', en: 'Tofu'),
    ing('2', 'A00012', 'Dầu đậu nành', active: false),
    ing('3', '05011', 'Trứng gà', en: 'Chicken egg'),
  ];

  test('L1 filterIngredients: không dấu, theo mã, theo tên Anh, theo trạng thái', () {
    List<String> names(String q, {bool active = true}) =>
        filterIngredients(all, query: q, active: active).map((i) => i.nameVi).toList();
    expect(names('dau phu'), ['Đậu phụ']);
    expect(names('ĐẬU'), ['Đậu phụ']);
    expect(names('A00012', active: false), ['Dầu đậu nành']);
    expect(names('a00012'), isEmpty);
    expect(names('egg'), ['Trứng gà']);
    expect(names(''), ['Đậu phụ', 'Trứng gà']);
    expect(names('', active: false), ['Dầu đậu nành']);
  });

  group('màn', () {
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
      catalog = RecipeCatalog(repo: FakeRecipeRepository());
    });

    tearDown(() {
      gate.dispose();
      catalog.dispose();
    });

    Future<void> pumpList(WidgetTester t) async {
      t.view.physicalSize = const Size(390, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await gate.refresh();
      await pumpTestApp(t,
          auth: FakeAuth(isLoggedIn: true),
          catalog: catalog,
          admin: gate,
          adminRepository: admin,
          initialLocation: '/admin');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('admin-segment-1')));
      await t.pumpAndSettle();
    }

    Switch switchOf(WidgetTester t, String id) => t.widget<Switch>(find.descendant(
        of: find.byKey(ValueKey(id)), matching: find.byType(Switch)));

    testWidgets('L0 danh sách: chip đếm, dòng "mã · nhóm", kcal/100 g, lọc Đã tắt', (t) async {
      await pumpList(t);
      expect(find.text('Đang dùng (1)'), findsOneWidget);
      expect(find.text('Đã tắt (1)'), findsOneWidget);
      expect(find.text('Đậu phụ'), findsOneWidget);
      expect(find.text('A00001 · Hạt, quả giàu đạm, béo'), findsOneWidget);
      expect(find.text('95'), findsOneWidget);
      expect(find.text('Tôm'), findsNothing);
      await t.tap(find.byKey(const Key('filter-inactive')));
      await t.pumpAndSettle();
      expect(find.text('Tôm'), findsOneWidget);
      expect(find.text('Đậu phụ'), findsNothing);
      expect(switchOf(t, 'i2').value, isFalse);
    });

    testWidgets('L0b tìm không dấu', (t) async {
      await pumpList(t);
      await t.enterText(find.byKey(const Key('ingredient-search')), 'dau');
      await t.pumpAndSettle();
      expect(find.text('Đậu phụ'), findsOneWidget);
      await t.enterText(find.byKey(const Key('ingredient-search')), 'xyz');
      await t.pumpAndSettle();
      expect(find.text('Không tìm thấy nguyên liệu'), findsOneWidget);
    });

    testWidgets('L2 switch đổi ngay; lỗi → trả lại + snackbar', (t) async {
      await pumpList(t);
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      expect(admin.setActiveCalls, [('i1', false)]);
      // Vẫn hiện trong "Đang dùng" (vừa đổi), chip đếm cập nhật
      expect(switchOf(t, 'i1').value, isFalse);
      expect(find.text('Đã tắt (2)'), findsOneWidget);

      admin.failOnce['setActive'] = const NetworkFailure();
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      expect(admin.setActiveCalls.last, ('i1', true));
      expect(switchOf(t, 'i1').value, isFalse);
      expect(find.text('Không bật được “Đậu phụ”. Thử lại sau'), findsOneWidget);
    });

    testWidgets('L2b FORBIDDEN khi tải nguyên liệu → về Cá nhân', (t) async {
      admin.failOnce['ingredients'] = const Forbidden();
      await pumpList(t);
      expect(gate.status, AdminStatus.notAdmin);
      expect(find.text('Quản trị nội dung'), findsNothing);
    });
  });
}
