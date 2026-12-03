import 'dart:async';

import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/my_recipes_store.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/community_fixtures.dart';
import '../helpers/fake_community_repository.dart';
import '../helpers/fake_recipe_repository.dart';
import '../helpers/test_app.dart';

final _pending = MyRecipe(
  id: 'p',
  title: 'Trứng chiên cà chua',
  status: RecipeStatus.pending,
  submittedAt: DateTime.utc(2026, 11, 30, 18), // 01/12 giờ VN
  kcal: 188,
);
final _rejected = MyRecipe(
  id: 'r',
  title: 'Bánh xèo chay',
  status: RecipeStatus.rejected,
  rejectReason: 'Khối lượng nguyên liệu chưa hợp lý: 500 g dầu cho 2 phần là quá nhiều.',
  submittedAt: DateTime.utc(2026, 11, 28, 3),
  kcal: 620,
);
final _approved = MyRecipe(
  id: 'a',
  title: 'Gỏi cuốn tôm thịt',
  status: RecipeStatus.approved,
  submittedAt: DateTime.utc(2026, 11, 27, 3),
  reviewedAt: DateTime.utc(2026, 11, 29, 3),
  kcal: 285,
);

void main() {
  late FakeCommunityRepository repo;
  late MyRecipesStore store;

  setUp(() {
    repo = FakeCommunityRepository()..mine = [_pending, _rejected, _approved];
    store = MyRecipesStore(repo: repo);
  });

  tearDown(() => store.dispose());

  Future<GoRouter> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final catalog = RecipeCatalog(repo: FakeRecipeRepository());
    addTearDown(catalog.dispose);
    final router = await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: catalog,
        community: repo,
        myRecipes: store,
        initialLocation: '/my-recipes');
    await t.pumpAndSettle();
    return router;
  }

  Finder inTile(String id, Finder f) =>
      find.descendant(of: find.byKey(ValueKey(id)), matching: f);

  testWidgets('M1 bị từ chối: lý do 2 dòng, Xoá + "Sửa và gửi lại"; chờ duyệt: Xoá + Sửa',
      (t) async {
    await pump(t);
    expect(find.text('Món của tôi'), findsOneWidget);
    expect(inTile('r', find.text('Lý do')), findsOneWidget);
    final reason = t.widget<Text>(inTile('r', find.textContaining('500 g dầu')));
    expect(reason.maxLines, 2);
    expect(inTile('r', find.text('Sửa và gửi lại')), findsOneWidget);
    expect(inTile('r', find.text('Xoá')), findsOneWidget);
    expect(inTile('r', find.text('Bị từ chối')), findsOneWidget);
    expect(inTile('r', find.text('Gửi 28/11 · 620 kcal / phần')), findsOneWidget);

    expect(inTile('p', find.text('Sửa')), findsOneWidget);
    expect(inTile('p', find.text('Xoá')), findsOneWidget);
    expect(inTile('p', find.text('Chờ duyệt')), findsOneWidget);
    // Giờ VN: 18:00 UTC 30/11 là 01/12
    expect(inTile('p', find.text('Gửi 01/12 · 188 kcal / phần')), findsOneWidget);
  });

  testWidgets('M2 đã duyệt: không có Sửa / Xoá, chạm mở /recipes/:id, có ghi chú cuối',
      (t) async {
    final router = await pump(t);
    expect(inTile('a', find.text('Sửa')), findsNothing);
    expect(inTile('a', find.text('Xoá')), findsNothing);
    expect(inTile('a', find.text('Duyệt 29/11 · 285 kcal / phần')), findsOneWidget);
    expect(find.textContaining('Món đã duyệt không sửa hay xoá được'), findsOneWidget);
    await t.tap(find.byKey(const Key('open-a')));
    await t.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.last.matchedLocation, '/recipes/a');
  });

  testWidgets('M3 chip lọc có số đếm', (t) async {
    await pump(t);
    expect(find.text('Tất cả (3)'), findsOneWidget);
    expect(find.text('Chờ duyệt (1)'), findsOneWidget);
    expect(find.text('Đã duyệt (1)'), findsOneWidget);
    await t.tap(find.text('Chờ duyệt (1)'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('p')), findsOneWidget);
    expect(find.byKey(const ValueKey('r')), findsNothing);
    expect(find.byKey(const ValueKey('a')), findsNothing);
    expect(find.textContaining('Món đã duyệt không sửa hay xoá được'), findsNothing);
    await t.scrollUntilVisible(find.byKey(const Key('filter-rejected')), 100,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(const Key('filter-rejected')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('r')), findsOneWidget);
    expect(find.byKey(const ValueKey('p')), findsNothing);
  });

  testWidgets('M4 xoá: hộp thoại có "Xoá không trả lại lượt gửi trong ngày", xác nhận thì mất dòng',
      (t) async {
    await pump(t);
    await t.tap(inTile('p', find.text('Xoá')));
    await t.pumpAndSettle();
    expect(find.text('Xoá “Trứng chiên cà chua”?'), findsOneWidget);
    expect(find.textContaining('Xoá không trả lại lượt gửi trong ngày'), findsOneWidget);
    await t.tap(find.text('Huỷ'));
    await t.pumpAndSettle();
    expect(repo.deleteCalls, isEmpty);

    await t.tap(inTile('p', find.text('Xoá')));
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Xoá')));
    await t.pumpAndSettle();
    expect(repo.deleteCalls, ['p']);
    expect(find.byKey(const ValueKey('p')), findsNothing);
    expect(find.text('Tất cả (2)'), findsOneWidget);
  });

  testWidgets('M5 xoá gặp RECIPE_LOCKED: snackbar "Món vừa được duyệt nên không xoá được"',
      (t) async {
    await pump(t);
    repo.failOnce['deleteMine'] = const RecipeLocked();
    repo.mineAfter = [
      MyRecipe(id: 'p', title: _pending.title, status: RecipeStatus.approved, kcal: 188),
      _rejected,
      _approved,
    ];
    await t.tap(inTile('p', find.text('Xoá')));
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Xoá')));
    await t.pumpAndSettle();
    expect(find.text('Món vừa được duyệt nên không xoá được'), findsOneWidget);
    // Đã tải lại: món giờ là đã duyệt, không còn nút Xoá
    expect(inTile('p', find.text('Đã duyệt')), findsOneWidget);
    expect(inTile('p', find.text('Xoá')), findsNothing);
  });

  testWidgets('M6 trống: "Đóng góp món đầu tiên" → /community/new', (t) async {
    repo.mine = [];
    final router = await pump(t);
    expect(find.text('Bạn chưa đóng góp món nào'), findsOneWidget);
    expect(find.text('Tất cả (0)'), findsOneWidget);
    await t.tap(find.text('Đóng góp món đầu tiên'));
    await t.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.last.matchedLocation, '/community/new');
    expect(find.text('Đóng góp công thức'), findsOneWidget);
  });

  testWidgets('M7 đang tải: skeleton, chip không số; lỗi khi chưa có dữ liệu: khung lỗi + Thử lại',
      (t) async {
    repo.myRecipesGate = Completer();
    repo.failOnce['myRecipes'] = const NetworkFailure();
    t.view.physicalSize = const Size(390, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final catalog = RecipeCatalog(repo: FakeRecipeRepository());
    addTearDown(catalog.dispose);
    await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: catalog,
        community: repo,
        myRecipes: store,
        initialLocation: '/my-recipes');
    await t.pump();
    await t.pump();
    expect(find.byKey(const Key('my-recipes-loading')), findsOneWidget);
    expect(find.text('Tất cả'), findsOneWidget);

    repo.myRecipesGate!.complete();
    await t.pumpAndSettle();
    expect(find.text('Không tải được Món của tôi'), findsOneWidget);
    await t.tap(find.text('Thử lại'));
    await t.pumpAndSettle();
    expect(find.text('Tất cả (3)'), findsOneWidget);
  });

  testWidgets('M8 tải lại lỗi khi đã có danh sách: giữ danh sách + snackbar', (t) async {
    await pump(t);
    repo.failOnce['myRecipes'] = const NetworkFailure();
    await t.fling(find.byKey(const Key('my-recipes-list')), const Offset(0, 400), 1000);
    await t.pumpAndSettle();
    expect(find.text('Không tải lại được. Thử lại sau'), findsOneWidget);
    expect(find.byKey(const ValueKey('p')), findsOneWidget);
    expect(find.text('Không tải được Món của tôi'), findsNothing);
  });

  testWidgets('M9 sửa món chờ duyệt: form có nháp đúng ảnh / nguyên liệu / bước; gửi lại kèm id',
      (t) async {
    repo.drafts['p'] = RecipeDraft(
      id: 'p',
      title: 'Trứng chiên cà chua',
      category: 'mon_man',
      imageUrl: 'https://x/user-recipe-images/u/goc.jpg',
      ingredients: [di('a', 150, IngredientUnit.g), di('b', 10, IngredientUnit.ml)],
      steps: const [DraftStep(key: 0, title: 'Sơ chế', description: 'Đánh trứng')],
    );
    repo.submitResult = SubmitResult.fromJson(submitResultJson);
    await pump(t);
    await t.tap(inTile('p', find.text('Sửa')));
    await t.pumpAndSettle();
    expect(find.text('Sửa công thức'), findsOneWidget);
    expect(find.text('Trứng chiên cà chua'), findsOneWidget);
    expect(find.text('Đổi ảnh'), findsOneWidget);

    await t.tap(find.byKey(const Key('step-tab-1')));
    await t.pumpAndSettle();
    expect(find.text('150 g · 150 kcal'), findsOneWidget);
    expect(find.text('10 ml · 10 kcal'), findsOneWidget);

    await t.tap(find.byKey(const Key('step-tab-2')));
    await t.pumpAndSettle();
    expect(find.text('Đánh trứng'), findsOneWidget);
    await t.tap(find.text('Gửi duyệt'));
    await t.pumpAndSettle();
    expect(repo.submitCalls.single.id, 'p');
    expect(repo.submitCalls.single.toParams()['p_recipe_id'], 'p');
    expect(repo.submitCalls.single.imageUrl, 'https://x/user-recipe-images/u/goc.jpg');
    expect(find.text('Đã gửi!'), findsOneWidget);
  });
}
