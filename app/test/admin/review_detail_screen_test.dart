import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/my_recipes_store.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:elytra/features/recipes/widgets/recipe_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/community_fixtures.dart';
import '../helpers/fake_admin_repository.dart';
import '../helpers/fake_community_repository.dart';
import '../helpers/fake_recipe_repository.dart';
import '../helpers/test_app.dart';

ReviewDetail detail({String? submittedAt, String? rejectReason, String status = 'pending'}) =>
    ReviewDetail.fromRow({
      ...reviewDetailRow,
      'submitted_at': ?submittedAt ?? reviewDetailRow['submitted_at'],
      'reject_reason': rejectReason,
      'status': status,
    });

void main() {
  late FakeAdminRepository admin;
  late AdminGate gate;
  late FakeRecipeRepository recipes;
  late RecipeCatalog catalog;
  late FakeCommunityRepository community;
  late MyRecipesStore mine;

  setUp(() {
    admin = FakeAdminRepository()
      ..pendingRows = [
        for (final r in pendingRows) {...r, 'total_count': 2},
      ]
      ..details['p1'] = detail();
    gate = AdminGate(check: () async => true, countPending: () async => 2);
    recipes = FakeRecipeRepository();
    catalog = RecipeCatalog(repo: recipes);
    community = FakeCommunityRepository();
    mine = MyRecipesStore(repo: community);
  });

  tearDown(() {
    gate.dispose();
    catalog.dispose();
    mine.dispose();
  });

  Future<GoRouter> pump(WidgetTester t, {String location = '/admin'}) async {
    t.view.physicalSize = const Size(390, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await gate.refresh();
    final router = await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: catalog,
        admin: gate,
        adminRepository: admin,
        community: community,
        myRecipes: mine,
        initialLocation: location);
    await t.pumpAndSettle();
    return router;
  }

  String loc(GoRouter r) => r.routerDelegate.currentConfiguration.last.matchedLocation;

  Future<void> openP1(WidgetTester t) async {
    await t.tap(find.text('Gà xào sả'));
    await t.pumpAndSettle();
    expect(find.text('Duyệt món'), findsOneWidget);
  }

  Future<void> approve(WidgetTester t) async {
    await t.tap(find.widgetWithText(FilledButton, 'Duyệt'));
    await t.pumpAndSettle();
    expect(find.text('Duyệt món này?'), findsOneWidget);
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Duyệt')));
    await t.pumpAndSettle();
  }

  testWidgets('R2 hàng chờ: chip "Gửi lại" và "AI: n cảnh báo", số món ở segment', (t) async {
    await pump(t);
    expect(find.text('Quản trị nội dung'), findsOneWidget);
    expect(find.text('Duyệt món (2)'), findsOneWidget);
    expect(find.text('2 món chờ duyệt · gửi trước hiện trước'), findsOneWidget);
    final p1 = find.byKey(const ValueKey('p1'));
    expect(find.descendant(of: p1, matching: find.text('Gửi lại')), findsOneWidget);
    expect(find.descendant(of: p1, matching: find.text('AI: 2 cảnh báo')), findsOneWidget);
    expect(find.descendant(of: p1, matching: find.textContaining('bởi Hà · gửi')), findsOneWidget);
    final p2 = find.byKey(const ValueKey('p2'));
    expect(find.descendant(of: p2, matching: find.text('Gửi lại')), findsNothing);
    expect(find.descendant(of: p2, matching: find.text('AI: 1 cảnh báo')), findsOneWidget);
  });

  testWidgets('R2b hàng chờ trống', (t) async {
    admin.pendingRows = [];
    await pump(t);
    expect(find.text('Duyệt món (0)'), findsOneWidget);
    expect(find.text('Không còn món chờ duyệt'), findsOneWidget);
    expect(gate.pendingCount, 0);
  });

  testWidgets(
      'R3 duyệt: xác nhận → review(approve, submitted_at nguyên văn, reason null) → '
      'snackbar, món mất khỏi hàng chờ, badge giảm, catalog.refresh', (t) async {
    await pump(t);
    final fetchBefore = recipes.fetchAllCalls;
    await openP1(t);
    expect(find.text('Lý do lần trước'), findsNothing);
    await approve(t);

    final call = admin.reviewCalls.single;
    expect(call.$1, 'p1');
    expect(call.$2, isTrue);
    expect(call.$3, '2026-12-01T03:04:05.123456+00:00');
    expect(call.$4, isNull);
    expect(find.text('Đã duyệt “Gà xào sả”'), findsOneWidget);
    expect(find.byKey(const ValueKey('p1')), findsNothing);
    expect(find.text('Duyệt món (1)'), findsOneWidget);
    expect(gate.pendingCount, 1);
    expect(recipes.fetchAllCalls, fetchBefore + 1);
    // Món không phải của mình: không tải lại Món của tôi
    expect(community.myRecipesCalls, 0);
  });

  testWidgets('R3b huỷ hộp thoại Duyệt: không gọi review', (t) async {
    await pump(t);
    await openP1(t);
    await t.tap(find.widgetWithText(FilledButton, 'Duyệt'));
    await t.pumpAndSettle();
    await t.tap(find.text('Huỷ'));
    await t.pumpAndSettle();
    expect(admin.reviewCalls, isEmpty);
  });

  testWidgets('R3c món của chính admin: duyệt xong tải lại Món của tôi', (t) async {
    community.mine = [
      MyRecipe(id: 'p1', title: 'Gà xào sả', status: RecipeStatus.pending, kcal: 320),
    ];
    await mine.ensureLoaded();
    await pump(t);
    final before = community.myRecipesCalls;
    await openP1(t);
    await approve(t);
    expect(community.myRecipesCalls, before + 1);
  });

  testWidgets('R4 RECIPE_CHANGED: banner, đọc lại chi tiết, lần Duyệt sau gửi submitted_at mới',
      (t) async {
    await pump(t);
    await openP1(t);
    admin.failOnce['review'] = const RecipeChanged();
    admin.details['p1'] = detail(submittedAt: '2026-12-01T05:00:00.5+00:00');
    await approve(t);
    expect(find.byKey(const Key('changed-banner')), findsOneWidget);
    expect(find.text('Người gửi vừa cập nhật món'), findsOneWidget);
    expect(find.text('Đã tải bản mới nhất. Xem lại trước khi duyệt.'), findsOneWidget);

    await approve(t);
    expect(admin.reviewCalls.length, 2);
    expect(admin.reviewCalls.last.$3, '2026-12-01T05:00:00.5+00:00');
    expect(find.byKey(const ValueKey('p1')), findsNothing);
  });

  testWidgets('R4b RECIPE_CHANGED rồi quay lại: hàng chờ cập nhật bản mới', (t) async {
    await pump(t);
    await openP1(t);
    admin.failOnce['review'] = const RecipeChanged();
    admin.details['p1'] = ReviewDetail.fromRow({
      ...reviewDetailRow,
      'title': 'Gà xào sả ớt',
      'submitted_at': '2026-12-01T05:00:00.5+00:00',
    });
    await approve(t);
    await t.tap(find.byTooltip('Quay lại'));
    await t.pumpAndSettle();
    expect(find.text('Gà xào sả ớt'), findsOneWidget);
    expect(find.descendant(
        of: find.byKey(const ValueKey('p1')), matching: find.textContaining('bởi Hà')),
        findsOneWidget);
  });

  testWidgets('R5 RECIPE_NOT_PENDING: snackbar "Món đã được xử lý", bỏ khỏi hàng chờ',
      (t) async {
    await pump(t);
    await openP1(t);
    admin.failOnce['review'] = const RecipeNotPending();
    await approve(t);
    expect(find.text('Món đã được xử lý'), findsOneWidget);
    expect(find.text('Quản trị nội dung'), findsOneWidget);
    expect(find.byKey(const ValueKey('p1')), findsNothing);
    expect(find.text('Duyệt món (1)'), findsOneWidget);
  });

  testWidgets('R6 FORBIDDEN → gate.markNotAdmin, về Cá nhân', (t) async {
    final router = await pump(t);
    await openP1(t);
    admin.failOnce['review'] = const Forbidden();
    await approve(t);
    expect(gate.status, AdminStatus.notAdmin);
    expect(loc(router), '/profile');
  });

  testWidgets('R6b FORBIDDEN khi tải hàng chờ → về Cá nhân', (t) async {
    admin.failOnce['pending'] = const Forbidden();
    final router = await pump(t);
    expect(gate.status, AdminStatus.notAdmin);
    expect(loc(router), '/profile');
  });

  testWidgets('R7 có reject_reason thì hiện "Lý do lần trước"; deep link ẩn tác giả',
      (t) async {
    admin.details['p1'] = detail(rejectReason: 'Thiếu lượng muối');
    await pump(t, location: '/admin/review/p1');
    expect(find.text('Lý do lần trước'), findsOneWidget);
    expect(find.text('Thiếu lượng muối'), findsOneWidget);
    expect(find.textContaining('bởi '), findsNothing);
    expect(find.textContaining('Gửi '), findsOneWidget);
    // Nguyên liệu theo order_index, kèm lượng + đơn vị
    expect(find.text('Nước mắm'), findsOneWidget);
    expect(find.text('20 ml'), findsOneWidget);
    expect(find.text('300 g'), findsOneWidget);
    expect(find.text('2 bước'), findsOneWidget);
  });

  testWidgets('R7b mở từ hàng chờ: có tác giả ở phụ đề', (t) async {
    await pump(t);
    await openP1(t);
    expect(find.textContaining('· bởi Hà'), findsOneWidget);
  });

  testWidgets('R8 từ chối: sheet → review(approve false, lý do) → snackbar "Đã từ chối"',
      (t) async {
    final fetchBefore = recipes.fetchAllCalls;
    await pump(t);
    final afterLoad = recipes.fetchAllCalls;
    await openP1(t);
    await t.tap(find.widgetWithText(OutlinedButton, 'Từ chối'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ảnh không phù hợp'));
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Từ chối món'));
    await t.pumpAndSettle();
    final call = admin.reviewCalls.single;
    expect(call.$2, isFalse);
    expect(call.$4, 'Ảnh không phù hợp');
    expect(find.text('Đã từ chối “Gà xào sả”'), findsOneWidget);
    expect(find.byKey(const ValueKey('p1')), findsNothing);
    // Từ chối không cần tải lại catalog
    expect(recipes.fetchAllCalls, afterLoad);
    expect(afterLoad, greaterThanOrEqualTo(fetchBefore));
  });

  testWidgets('R9 lỗi mạng khi duyệt: snackbar, ở lại màn, nút dùng lại được', (t) async {
    await pump(t);
    await openP1(t);
    admin.failOnce['review'] = const NetworkFailure();
    await approve(t);
    expect(find.text('Không có kết nối mạng, thử lại sau'), findsOneWidget);
    expect(find.text('Duyệt món'), findsOneWidget);
    expect(
        t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Duyệt')).onPressed, isNotNull);
  });

  testWidgets('R-img không có ảnh: ô "Món chưa có ảnh"', (t) async {
    await pump(t);
    await openP1(t);
    expect(find.byKey(const Key('no-image')), findsOneWidget);
    expect(find.text('Món chưa có ảnh'), findsOneWidget);
  });

  testWidgets('R-img2 có ảnh: ảnh tràn viền, không có ô placeholder', (t) async {
    admin.details['p1'] = ReviewDetail.fromRow({...reviewDetailRow, 'image_url': 'https://x/1.jpg'});
    await pump(t);
    await openP1(t);
    expect(find.byKey(const Key('no-image')), findsNothing);
    expect(find.byType(RecipeImage), findsOneWidget);
  });
}
