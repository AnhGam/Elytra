import 'dart:async';
import 'dart:io';

import 'package:elytra/features/community/community_tab.dart';
import 'package:elytra/features/community/widgets/community_recipe_card.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_community_repository.dart';
import '../helpers/fake_recipe_repository.dart';
import '../helpers/test_app.dart';

/// Dòng `list_community_recipes` thứ [i] (id `c{i}`, món "Món cộng đồng {i}").
Map<String, dynamic> row(int i, {required int total, String? author = 'Lan Anh'}) => {
      'id': 'c$i',
      'title': 'Món cộng đồng $i',
      'slug': 'mon-cong-dong-$i',
      'image_url': null,
      'category': 'mon_man',
      'servings': 4,
      'prep_time_minutes': 10,
      'cook_time_minutes': 20,
      'difficulty': 'easy',
      'calories_per_serving': 285,
      'protein_g_per_serving': 18,
      'fat_g_per_serving': 7,
      'carbs_g_per_serving': 34,
      'author_name': author,
      'submitted_at': '2026-11-29T03:00:00+00:00',
      'total_count': total,
    };

List<Map<String, dynamic>> rows(int from, int to, {required int total}) =>
    [for (var i = from; i <= to; i++) row(i, total: total)];

/// Chi tiết món cộng đồng (`created_by` có giá trị).
RecipeDetail communityDetail(String id, {DateTime? reviewedAt}) => RecipeDetail(
      recipe: Recipe(
        id: id,
        title: 'Món cộng đồng 1',
        slug: 'mon-cong-dong-1',
        category: 'mon_man',
        cuisine: 'vietnamese',
        servings: 4,
        prepMinutes: 10,
        cookMinutes: 20,
        difficulty: Difficulty.easy,
        kcal: 285,
        proteinG: 18,
        carbsG: 34,
        fatG: 7,
        fiberG: 0,
        sodiumMg: 0,
        createdBy: 'user-1',
        reviewedAt: reviewedAt,
      ),
      ingredients: const [],
      steps: const [],
    );

void main() {
  late FakeCommunityRepository community;
  late FakeRecipeRepository recipes;

  setUp(() {
    community = FakeCommunityRepository();
    recipes = FakeRecipeRepository();
  });

  Future<GoRouter> pumpCommunity(WidgetTester t, {bool settle = true}) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final r = await pumpTestApp(
      t,
      auth: FakeAuth(isLoggedIn: true),
      catalog: RecipeCatalog(repo: recipes),
      community: community,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Cộng đồng'));
    if (settle) {
      await t.pumpAndSettle();
    } else {
      await t.pump();
    }
    return r;
  }

  group('C6 relativeDays (theo ngày lịch giờ VN)', () {
    final now = DateTime(2026, 12, 3, 10); // 10:00 giờ VN
    test('cùng ngày VN → hôm nay', () {
      expect(relativeDays(DateTime.utc(2026, 12, 3, 1), now), 'hôm nay');
    });
    test('23:30 UTC hôm qua = 06:30 VN hôm nay → hôm nay', () {
      expect(relativeDays(DateTime.utc(2026, 12, 2, 23, 30), now), 'hôm nay');
    });
    test('16:59 UTC hôm kia = 23:59 VN hôm qua → hôm qua', () {
      expect(relativeDays(DateTime.utc(2026, 12, 2, 16, 59), now), 'hôm qua');
    });
    test('3 ngày → 3 ngày trước; qua tháng vẫn đúng', () {
      expect(relativeDays(DateTime.utc(2026, 11, 30, 3), now), '3 ngày trước');
      expect(relativeDays(DateTime.utc(2026, 11, 26, 3), now), '7 ngày trước');
    });
    test('mốc ở tương lai (lệch giờ máy) → hôm nay', () {
      expect(relativeDays(DateTime.utc(2026, 12, 5), now), 'hôm nay');
    });
    test('authorInitials', () {
      expect(authorInitials('Lan Anh'), 'LA');
      expect(authorInitials('Người dùng Elytra'), 'E');
    });
  });

  testWidgets('C1 segment Cộng đồng: ẩn ô tìm, có banner và dòng tác giả', (t) async {
    community.communityRows = {1: rows(1, 3, total: 3)};
    await pumpCommunity(t);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Món nhanh'), findsNothing); // hàng chip ẩn
    expect(find.text('Chia sẻ công thức của bạn'), findsOneWidget);
    expect(find.text('Mới duyệt gần đây'), findsOneWidget);
    expect(find.textContaining('bởi Lan Anh · '), findsWidgets);
    expect(find.text('LA'), findsWidgets);
    expect(find.textContaining('@'), findsNothing);
    // Quay lại Tất cả thì ô tìm hiện lại
    await t.tap(find.text('Tất cả'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('recipeSearchField')), findsOneWidget);
  });

  testWidgets('C1c đổi Tất cả → Cộng đồng → Tất cả giữ nguyên từ khoá', (t) async {
    await pumpCommunity(t);
    await t.tap(find.text('Tất cả'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('recipeSearchField')), 'cá');
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Cộng đồng'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('recipeSearchField')), findsNothing);
    await t.tap(find.text('Tất cả'));
    await t.pumpAndSettle();
    expect(
      t.widget<TextField>(find.byKey(const Key('recipeSearchField'))).controller!.text,
      'cá',
    );
  });

  testWidgets('C1b tác giả thiếu tên → "Người dùng Elytra", avatar "E"', (t) async {
    community.communityRows = {
      1: [row(1, total: 1, author: null)],
    };
    await pumpCommunity(t);
    expect(find.textContaining('bởi Người dùng Elytra'), findsOneWidget);
    expect(find.text('E'), findsOneWidget);
  });

  testWidgets('C2 cuộn tới cuối tải trang 2; hết thì không gọi thêm', (t) async {
    community.communityRows = {
      1: rows(1, 20, total: 25),
      2: rows(21, 25, total: 25),
    };
    await pumpCommunity(t);
    expect(community.listCalls, 1);
    await t.scrollUntilVisible(find.text('Món cộng đồng 25'), 500,
        scrollable: find.descendant(
          of: find.byKey(const Key('community-list')),
          matching: find.byType(Scrollable),
        ));
    await t.pumpAndSettle();
    expect(community.listCalls, 2);
    expect(find.text('Đang tải thêm…'), findsNothing);
    await t.drag(find.byKey(const Key('community-list')), const Offset(0, -2000));
    await t.pumpAndSettle();
    expect(community.listCalls, 2);
  });

  testWidgets('C2b đang tải trang sau: "Đang tải thêm…"; lỗi: "Không tải được. Thử lại"',
      (t) async {
    community.communityRows = {
      1: rows(1, 20, total: 25),
      2: rows(21, 25, total: 25),
    };
    await pumpCommunity(t);
    community.listGate = Completer<void>();
    community.failOnce['listCommunity'] = const SocketException('x');
    await t.scrollUntilVisible(find.text('Đang tải thêm…'), 500,
        scrollable: find.descendant(
          of: find.byKey(const Key('community-list')),
          matching: find.byType(Scrollable),
        ));
    await t.pump();
    expect(find.text('Đang tải thêm…'), findsOneWidget);
    expect(community.listCalls, 2);
    community.listGate!.complete();
    community.listGate = null;
    await t.pump();
    await t.pump();
    expect(find.text('Không tải được. Thử lại'), findsOneWidget);
    expect(find.text('Món cộng đồng 20'), findsOneWidget); // giữ danh sách cũ
    await t.tap(find.text('Không tải được. Thử lại'));
    await t.pumpAndSettle();
    expect(community.listCalls, 3);
    await t.scrollUntilVisible(find.text('Món cộng đồng 25'), 500,
        scrollable: find.descendant(
          of: find.byKey(const Key('community-list')),
          matching: find.byType(Scrollable),
        ));
    expect(find.text('Không tải được. Thử lại'), findsNothing);
  });

  testWidgets('C3 đang tải: skeleton, banner khoá; trống: lời mời đóng góp', (t) async {
    community.listGate = Completer<void>();
    await pumpCommunity(t, settle: false);
    await t.pump();
    final contribute = t.widget<ButtonStyleButton>(
      find.ancestor(of: find.text('Đóng góp'), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)),
    );
    expect(contribute.onPressed, isNull);
    expect(find.text('Mới duyệt gần đây'), findsNothing);
    community.listGate!.complete();
    await t.pumpAndSettle();
    expect(find.text('Chưa có món nào được chia sẻ'), findsOneWidget);
    expect(
      find.text('Hãy là người đầu tiên chia sẻ công thức. Món được duyệt sẽ hiện ở đây.'),
      findsOneWidget,
    );
    // Nút Đóng góp ở banner mở form
    await t.tap(find.text('Đóng góp'));
    await t.pumpAndSettle();
    expect(find.text('Chia sẻ công thức của bạn'), findsNothing);
  });

  testWidgets('C3b mất mạng: khung lỗi, banner ẩn nút; Thử lại tải lại', (t) async {
    community.failOnce['listCommunity'] = const SocketException('x');
    community.communityRows = {1: rows(1, 2, total: 2)};
    await pumpCommunity(t);
    expect(find.text('Không có kết nối mạng'), findsOneWidget);
    expect(find.text('Đóng góp'), findsNothing);
    expect(find.text('Món của tôi'), findsNothing);
    await t.tap(find.text('Thử lại'));
    await t.pumpAndSettle();
    expect(find.text('Món cộng đồng 1'), findsOneWidget);
    expect(find.text('Đóng góp'), findsOneWidget);
  });

  testWidgets('C4 kéo để làm mới gọi lại trang 1', (t) async {
    community.communityRows = {1: rows(1, 2, total: 2)};
    await pumpCommunity(t);
    expect(community.listCalls, 1);
    community.communityRows = {1: rows(1, 3, total: 3)};
    await t.fling(find.text('Chia sẻ công thức của bạn'), const Offset(0, 400), 1000);
    await t.pumpAndSettle();
    expect(community.listCalls, 2);
    expect(find.text('Món cộng đồng 3', skipOffstage: false), findsOneWidget);
  });

  testWidgets('C5 chi tiết: mở từ Cộng đồng có chip + "Đóng góp bởi"; mở từ Tìm kiếm chỉ có chip',
      (t) async {
    community.communityRows = {1: rows(1, 1, total: 1)};
    // 17:30 UTC 28/11 = 00:30 giờ VN 29/11
    recipes.details = {
      'c1': communityDetail('c1', reviewedAt: DateTime.utc(2026, 11, 28, 17, 30)),
    };
    final r = await pumpCommunity(t);
    await t.tap(find.text('Món cộng đồng 1'));
    await t.pumpAndSettle();
    expect(find.text('Cộng đồng'), findsOneWidget);
    expect(find.text('Đóng góp bởi Lan Anh'), findsOneWidget);
    expect(find.text('Được duyệt ngày 29/11'), findsOneWidget);
    expect(find.textContaining('Đăng ngày'), findsNothing);

    // Mở thẳng (như từ Tìm kiếm, không có tác giả): chỉ chip từ created_by
    r.go('/recipes/c1');
    await t.pumpAndSettle();
    expect(find.text('Cộng đồng'), findsOneWidget);
    expect(find.textContaining('Đóng góp bởi'), findsNothing);
    expect(find.byType(CommunityRecipeCard), findsNothing);
  });

  test('C7 created_by đọc từ chi tiết; thiếu thì null', () {
    Map<String, dynamic> base(Object? createdBy) => {
          'id': 'x',
          'title': 'Món',
          'created_by': createdBy,
          'recipe_ingredients': const [],
          'recipe_allergens': const [],
        };
    expect(RecipeDetail.fromRow(base('user-1')).recipe.createdBy, 'user-1');
    expect(RecipeDetail.fromRow(base(null)).recipe.createdBy, isNull);
    expect(Recipe.fromSearchRow(const {'id': 'x', 'title': 'Món'}).createdBy, isNull);
  });

  testWidgets('C8 reviewed_at null (món mẫu / dữ liệu cũ): có "Đóng góp bởi", ẩn dòng ngày',
      (t) async {
    community.communityRows = {1: rows(1, 1, total: 1)};
    recipes.details = {'c1': communityDetail('c1')};
    await pumpCommunity(t);
    await t.tap(find.text('Món cộng đồng 1'));
    await t.pumpAndSettle();
    expect(find.text('Đóng góp bởi Lan Anh'), findsOneWidget);
    expect(find.textContaining('Được duyệt ngày'), findsNothing);
  });

  testWidgets('C9 segment đang chọn không có icon (người / tim)', (t) async {
    await pumpCommunity(t);
    final segments = find.ancestor(of: find.text('Tất cả'), matching: find.byType(Row)).first;
    expect(find.descendant(of: segments, matching: find.byIcon(Icons.people)), findsNothing);
    await t.tap(find.textContaining('Yêu thích ('));
    await t.pumpAndSettle();
    expect(find.descendant(of: segments, matching: find.byIcon(Icons.favorite)), findsNothing);
    expect(find.descendant(of: segments, matching: find.byIcon(Icons.favorite_border)), findsNothing);
  });

  test('C10 reviewed_at đọc từ chi tiết (UTC); thiếu hoặc sai kiểu thì null', () {
    Map<String, dynamic> base(Object? v) => {
          'id': 'x',
          'title': 'Món',
          'reviewed_at': v,
          'recipe_ingredients': const [],
          'recipe_allergens': const [],
        };
    expect(
      RecipeDetail.fromRow(base('2026-11-28T17:30:00+00:00')).recipe.reviewedAt,
      DateTime.utc(2026, 11, 28, 17, 30),
    );
    expect(RecipeDetail.fromRow(base(null)).recipe.reviewedAt, isNull);
    expect(RecipeDetail.fromRow(base(42)).recipe.reviewedAt, isNull);
  });
}
