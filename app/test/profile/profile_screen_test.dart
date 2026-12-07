import 'dart:async';
import 'dart:io';

import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/my_recipes_store.dart';
import 'package:elytra/features/meal_logs/diary_store.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_community_repository.dart';
import '../helpers/fake_meal_log_repository.dart';
import '../helpers/fake_profile_repository.dart';
import '../helpers/fake_recipe_repository.dart';
import '../helpers/meal_log_fixtures.dart';
import '../helpers/profile_fixtures.dart';
import '../helpers/test_app.dart';

MyRecipe mine(String id, RecipeStatus s) => MyRecipe(id: id, title: 'Món $id', status: s);

void main() {
  late FakeRecipeRepository recipes;
  late FakeProfileRepository profiles;
  late FakeCommunityRepository community;

  setUp(() {
    recipes = FakeRecipeRepository()
      ..profile = lanAnh
      ..allergens = const [
        Allergen(id: 1, nameVi: 'Trứng'),
        Allergen(id: 2, nameVi: 'Sữa'),
        Allergen(id: 3, nameVi: 'Hải sản'),
      ]
      ..userAllergenIds = {1, 3};
    profiles = FakeProfileRepository();
    community = FakeCommunityRepository();
  });

  Future<GoRouter> pumpProfile(
    WidgetTester t, {
    AdminGate? admin,
    DiaryStore? store,
    Future<void> Function()? signOut,
    bool settle = true,
  }) async {
    t.view.physicalSize = const Size(390, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final myRecipes = MyRecipesStore(repo: community);
    addTearDown(myRecipes.dispose);
    final r = await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: RecipeCatalog(repo: recipes),
        admin: admin,
        myRecipes: myRecipes,
        store: store,
        profileRepo: profiles,
        signOut: signOut,
        initialLocation: '/profile');
    if (settle) await t.pumpAndSettle();
    return r;
  }

  String path(GoRouter r) => r.routerDelegate.currentConfiguration.uri.path;

  Future<AdminGate> adminGate({int pending = 3}) async {
    final g = AdminGate(check: () async => true, countPending: () async => pending);
    addTearDown(g.dispose);
    await g.refresh();
    return g;
  }

  testWidgets('P1 user thường: thẻ thể trạng, ăn uống, badge Món của tôi, không có Quản trị',
      (t) async {
    community.mine = [
      mine('a', RecipeStatus.pending),
      mine('b', RecipeStatus.rejected),
      mine('c', RecipeStatus.approved),
    ];
    final gate = AdminGate(check: () async => false);
    addTearDown(gate.dispose);
    await gate.refresh();
    await pumpProfile(t, admin: gate);

    expect(find.text('LA'), findsOneWidget);
    expect(find.text('Lan Anh'), findsOneWidget);
    expect(find.text('lananh@example.com'), findsOneWidget);
    expect(find.text('Quản trị viên'), findsNothing);
    expect(find.text('20,3'), findsOneWidget);
    expect(find.text('Bình thường'), findsOneWidget);
    expect(find.text('Nữ · 22 tuổi · 160 cm · 52 kg'), findsOneWidget);
    expect(find.text('Duy trì cân nặng · Vận động vừa (3–5 buổi/tuần)'), findsOneWidget);
    expect(find.text('1.936 kcal'), findsOneWidget);
    expect(find.text('P 83,2 g'), findsOneWidget);
    expect(find.text('C 279,8 g'), findsOneWidget);
    expect(find.text('F 53,8 g'), findsOneWidget);
    expect(find.text('Trứng, Hải sản'), findsOneWidget);
    expect(find.text('Ăn chay'), findsOneWidget);
    expect(find.text('1 chờ duyệt · 1 bị từ chối'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('0 món'), findsOneWidget);
    expect(find.text('Quản trị nội dung'), findsNothing);
    expect(find.text('Đổi mật khẩu'), findsOneWidget);
    expect(find.text('Đăng xuất'), findsOneWidget);
    expect(find.textContaining('Elytra 1.0.0'), findsOneWidget);
  });

  testWidgets('P2 admin chưa có tên: "Thêm tên của bạn", chip Quản trị viên, badge hàng chờ',
      (t) async {
    recipes.profile = const UserNutritionProfile(targetKcal: 1936, fullName: 'lananh@example.com');
    recipes.userAllergenIds = {};
    await pumpProfile(t, admin: await adminGate());
    expect(find.text('Thêm tên của bạn'), findsOneWidget);
    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(find.text('Quản trị viên'), findsOneWidget);
    expect(find.text('Quản trị nội dung'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Chưa chọn'), findsOneWidget);
    await t.tap(find.text('Quản trị nội dung'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Quản trị nội dung'), findsOneWidget);
  });

  testWidgets('P3 mất quyền admin (FORBIDDEN) thì dòng Quản trị biến mất', (t) async {
    final gate = await adminGate();
    await pumpProfile(t, admin: gate);
    expect(find.text('Quản trị nội dung'), findsOneWidget);
    gate.markNotAdmin();
    await t.pumpAndSettle();
    expect(find.text('Quản trị nội dung'), findsNothing);
    expect(find.text('Quản trị viên'), findsNothing);
  });

  testWidgets('P4 sheet sửa tên: có @ thì báo lỗi, không gọi repo; hợp lệ thì lưu và làm mới',
      (t) async {
    await pumpProfile(t);
    await t.tap(find.text('Lan Anh'));
    await t.pumpAndSettle();
    expect(find.text('Tên của bạn'), findsOneWidget);
    expect(find.text('7 / 50'), findsOneWidget);
    expect(find.text('Tên hiện trên món bạn đóng góp. Không dùng email.'), findsOneWidget);

    await t.enterText(find.byKey(const Key('name')), 'lan@x');
    await t.tap(find.text('Lưu'));
    await t.pumpAndSettle();
    expect(find.text('Tên không được chứa @'), findsOneWidget);
    expect(profiles.calls, isEmpty);

    final before = recipes.fetchProfileCalls;
    recipes.profile = const UserNutritionProfile(fullName: 'Lan Chi', targetKcal: 1936);
    await t.enterText(find.byKey(const Key('name')), '  Lan Chi ');
    await t.tap(find.text('Lưu'));
    await t.pumpAndSettle();
    expect(profiles.calls, [('updateName', 'Lan Chi')]);
    expect(recipes.fetchProfileCalls, before + 1);
    expect(find.text('Tên của bạn'), findsNothing);
    expect(find.text('Lan Chi'), findsOneWidget);
  });

  testWidgets('P5 sửa tên lỗi mạng: giữ sheet, báo lỗi', (t) async {
    profiles.failOnce['updateName'] = const SocketException('x');
    await pumpProfile(t);
    await t.tap(find.text('Lan Anh'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('name')), 'Lan Chi');
    await t.tap(find.text('Lưu'));
    await t.pumpAndSettle();
    expect(find.text('Tên của bạn'), findsOneWidget);
    expect(find.text('Chưa lưu được, thử lại'), findsOneWidget);
  });

  testWidgets('P6 đang tải: skeleton tĩnh', (t) async {
    recipes.profileGate = Completer<void>();
    await pumpProfile(t, settle: false);
    await t.pump();
    expect(find.byKey(const Key('profile-skeleton')), findsOneWidget);
    expect(find.text('Thể trạng & mục tiêu'), findsNothing);
    recipes.profileGate!.complete();
    await t.pumpAndSettle();
    expect(find.byKey(const Key('profile-skeleton')), findsNothing);
    expect(find.text('Thể trạng & mục tiêu'), findsOneWidget);
  });

  testWidgets('P7 lỗi tải thể trạng: thẻ lỗi, mục khác vẫn hiện; Thử lại tải lại', (t) async {
    recipes.failCatalogWith = const SocketException('x');
    await pumpProfile(t);
    expect(find.text('Không tải được thể trạng'), findsOneWidget);
    expect(find.text('Kiểm tra kết nối rồi thử lại. Các mục khác vẫn dùng được.'),
        findsOneWidget);
    expect(find.text('lananh@example.com'), findsOneWidget);
    // Chưa biết tên hiện tại thì không mời thêm tên
    expect(find.text('Thêm tên của bạn'), findsNothing);
    expect(find.text('Món của tôi'), findsOneWidget);
    expect(find.text('Đăng xuất'), findsOneWidget);

    recipes.failCatalogWith = null;
    await t.tap(find.text('Thử lại'));
    await t.pumpAndSettle();
    expect(find.text('Không tải được thể trạng'), findsNothing);
    expect(find.text('1.936 kcal'), findsOneWidget);
  });

  testWidgets('P7b mất mạng nhưng còn hồ sơ lưu trên máy: vẫn hiện số thể trạng', (t) async {
    recipes.cached = recipes.profile;
    recipes.failCatalogWith = const SocketException('x');
    await pumpProfile(t);
    expect(find.text('Không tải được thể trạng'), findsNothing);
    expect(find.text('1.936 kcal'), findsOneWidget);
  });

  testWidgets('P8 Chỉnh sửa mở /profile/body; Món yêu thích mở segment Yêu thích', (t) async {
    final r = await pumpProfile(t);
    await t.tap(find.text('Chỉnh sửa'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Sửa thể trạng'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('Món yêu thích'));
    await t.pumpAndSettle();
    expect(path(r), '/recipes');
    expect(find.text('Tìm trong món yêu thích'), findsOneWidget);
  });

  Switch vegSwitch(WidgetTester t) => t.widget<Switch>(find.byType(Switch));

  testWidgets('V1 bật ăn chay lỗi mạng → trả lại, snackbar', (t) async {
    profiles.failOnce['setVegetarian'] = const SocketException('x');
    profiles.holds['setVegetarian'] = Completer<void>();
    await pumpProfile(t);
    await t.tap(find.byType(Switch));
    await t.pump();
    expect(vegSwitch(t).value, isTrue); // optimistic
    profiles.holds['setVegetarian']!.complete();
    await t.pumpAndSettle();
    expect(vegSwitch(t).value, isFalse);
    expect(find.text('Chưa lưu được, thử lại'), findsOneWidget);
  });

  testWidgets('V2 bật ăn chay thành công: ghi, làm mới hồ sơ, giữ bật; đang ghi thì bỏ qua',
      (t) async {
    profiles.holds['setVegetarian'] = Completer<void>();
    await pumpProfile(t);
    final before = recipes.fetchProfileCalls;
    await t.tap(find.byType(Switch));
    await t.pump();
    await t.tap(find.byType(Switch)); // bấm lại khi đang ghi
    await t.pump();
    expect(vegSwitch(t).value, isTrue);
    expect(profiles.calls, [('setVegetarian', 'true')]);

    recipes.profile = const UserNutritionProfile(
      fullName: 'Lan Anh',
      targetKcal: 1936,
      vegetarian: true,
    );
    profiles.holds['setVegetarian']!.complete();
    await t.pumpAndSettle();
    expect(recipes.fetchProfileCalls, before + 1);
    expect(vegSwitch(t).value, isTrue);
    expect(find.text('Chưa lưu được, thử lại'), findsNothing);
  });

  testWidgets('V3 lỗi tải hồ sơ thì khoá switch Ăn chay, ẩn giá trị Dị ứng', (t) async {
    recipes.failCatalogWith = const SocketException('x');
    await pumpProfile(t);
    expect(vegSwitch(t).onChanged, isNull);
    expect(find.text('Chưa chọn'), findsNothing);
  });

  testWidgets('V4 Dị ứng mở sheet; lưu thì dòng hiện danh sách mới', (t) async {
    await pumpProfile(t);
    expect(find.text('Trứng, Hải sản'), findsOneWidget);
    await t.tap(find.text('Dị ứng'));
    await t.pumpAndSettle();
    await t.tap(find.text('Sữa'));
    await t.pump();
    await t.tap(find.text('Lưu'));
    await t.pumpAndSettle();
    expect(recipes.userAllergenIds, {1, 2, 3});
    expect(find.text('Trứng, Sữa, Hải sản'), findsOneWidget);
  });

  testWidgets('V5 Đổi mật khẩu mở màn đổi mật khẩu', (t) async {
    await pumpProfile(t);
    await t.tap(find.text('Đổi mật khẩu'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Đổi mật khẩu'), findsOneWidget);
    expect(find.text('Tối thiểu 8 ký tự'), findsOneWidget);
  });

  testWidgets('V6 đổi mật khẩu thành công: màn bị pop, snackbar ở tab Cá nhân', (t) async {
    await pumpProfile(t);
    await t.tap(find.text('Đổi mật khẩu'));
    await t.pumpAndSettle();
    for (final k in ['new-password', 'confirm-password']) {
      await t.enterText(
        find.descendant(of: find.byKey(Key(k)), matching: find.byType(TextField)),
        'matkhau-moi',
      );
    }
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Đổi mật khẩu'));
    await t.pumpAndSettle();
    expect(profiles.calls, [('changePassword', 'matkhau-moi')]);
    expect(find.widgetWithText(AppBar, 'Đổi mật khẩu'), findsNothing);
    expect(find.text('Thể trạng & mục tiêu'), findsOneWidget);
    expect(find.text('Đã đổi mật khẩu'), findsOneWidget);
  });

  testWidgets('P9 Đăng xuất gửi DELETE treo trước signOut', (t) async {
    final order = <String>[];
    final repo = FakeMealLogRepository();
    final store = DiaryStore(repo: repo, scheduleMidnight: false);
    addTearDown(store.dispose);
    store.deleteDeferred(item(id: 'a'), date: store.today);
    repo.onDelete = (_) => order.add('delete');
    await pumpProfile(t, store: store, signOut: () async => order.add('signOut'));
    await t.tap(find.text('Đăng xuất'));
    await t.pumpAndSettle();
    expect(order, ['delete', 'signOut']);
  });

  testWidgets('P10 đang đăng xuất thì không bấm lại được', (t) async {
    var calls = 0;
    final hold = Completer<void>();
    await pumpProfile(t, signOut: () async {
      calls++;
      await hold.future;
    });
    await t.tap(find.text('Đăng xuất'));
    await t.pump();
    await t.tap(find.text('Đăng xuất'));
    await t.pump();
    expect(calls, 1);
    hold.complete();
    await t.pumpAndSettle();
  });

  group('badge Quản trị tự cập nhật', () {
    String top(GoRouter r) => r.routerDelegate.currentConfiguration.last.matchedLocation;

    late int pending;
    late int calls;
    late AdminGate gate;

    setUp(() async {
      pending = 3;
      calls = 0;
      gate = AdminGate(
          check: () async => true,
          countPending: () async {
            calls++;
            return pending;
          });
      await gate.refresh();
    });
    tearDown(() => gate.dispose());

    testWidgets('P-B1 chọn tab Cá nhân (từ tab khác, và bấm lại) → đếm lại', (t) async {
      final r = await pumpProfile(t, admin: gate);
      final tab = find.descendant(of: find.byType(NavigationBar), matching: find.text('Cá nhân'));
      expect(find.text('3'), findsOneWidget);
      r.go('/recipes');
      await t.pumpAndSettle();
      pending = 7;
      calls = 0;
      await t.tap(tab);
      await t.pumpAndSettle();
      expect(path(r), '/profile');
      expect(calls, 1);
      expect(find.text('7'), findsOneWidget);

      pending = 8;
      await t.tap(tab);
      await t.pumpAndSettle();
      expect(calls, 2);
      expect(find.text('8'), findsOneWidget);
    });

    testWidgets('P-B2 quay về Cá nhân từ màn đẩy lên (Món của tôi) → đếm lại', (t) async {
      final r = await pumpProfile(t, admin: gate);
      await t.tap(find.text('Món của tôi'));
      await t.pumpAndSettle();
      expect(top(r), '/my-recipes');
      pending = 4;
      calls = 0;
      await t.pageBack();
      await t.pumpAndSettle();
      // Badge đổi số không làm router dựng lại màn vừa đóng
      expect(top(r), '/profile');
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(calls, 1);
      expect(find.text('4'), findsOneWidget);
    });
  });

  testWidgets('P-B4 kiểm quyền lúc mất mạng: mở Cá nhân / chọn tab thì kiểm lại, dòng Quản trị hiện',
      (t) async {
    var offline = true;
    final gate = AdminGate(
        check: () async => offline ? throw const SocketException('x') : true,
        countPending: () async => 2);
    addTearDown(gate.dispose);
    await gate.refresh();
    expect(gate.failed, isTrue);
    final r = await pumpProfile(t, admin: gate);
    // Vẫn mất mạng: không có dòng Quản trị
    expect(find.text('Quản trị nội dung'), findsNothing);
    r.go('/recipes');
    await t.pumpAndSettle();
    offline = false;
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Cá nhân')));
    await t.pumpAndSettle();
    expect(gate.isAdmin, isTrue);
    expect(find.text('Quản trị nội dung'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('P-B5 mở đường không tồn tại sau khi đã có tab Cá nhân: không ném lỗi', (t) async {
    final r = await pumpProfile(t);
    r.go('/khong-co-trang-nay');
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
