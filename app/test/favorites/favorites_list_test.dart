import 'dart:async';

import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/chat/widgets/suggestion_card.dart';
import 'package:elytra/features/favorites/favorites_repository.dart';
import 'package:elytra/features/favorites/favorites_store.dart';
import 'package:elytra/features/favorites/widgets/favorite_button.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:elytra/features/recipes/recipe_detail_screen.dart';
import 'package:elytra/features/recipes/widgets/recipe_card.dart';
import 'package:elytra/features/recipes/widgets/skeletons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/chat_fixtures.dart';
import '../helpers/fake_chat_history.dart';
import '../helpers/fake_favorites_repository.dart';
import '../helpers/fake_recipe_repository.dart';
import '../helpers/recipe_fixtures.dart';
import '../helpers/test_app.dart';

void main() {
  late FakeRecipeRepository repo;
  late FakeFavoritesRepository favRepo;
  late FavoritesStore favs;

  setUp(() {
    repo = FakeRecipeRepository()
      ..recipes = [
        recipe(id: 'a', title: 'Cá basa kho tộ'),
        recipe(id: 'b', title: 'Phở bò tái', category: 'mon_an_sang'),
      ];
    favRepo = FakeFavoritesRepository();
  });

  Future<GoRouter> pumpSearch(WidgetTester t, {FakeChatHistory? chat}) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    favs = FavoritesStore(repo: favRepo);
    addTearDown(favs.dispose);
    final router = await pumpTestApp(t,
        auth: FakeAuth(isLoggedIn: true),
        catalog: RecipeCatalog(repo: repo),
        favorites: favs,
        chatHistory: chat);
    await t.pumpAndSettle();
    return router;
  }

  Future<void> openFavorites(WidgetTester t) async {
    await t.tap(find.textContaining('Yêu thích ('));
    await t.pumpAndSettle();
  }

  // Tim của thẻ món có tên [title]
  Finder heartOf(String title) => find.descendant(
        of: find.ancestor(of: find.text(title), matching: find.byType(RecipeCard)),
        matching: find.byType(FavoriteButton),
      );

  testWidgets('segmented Yêu thích (n): có món, thứ tự mới thích trước', (t) async {
    favRepo.rows = [
      FavoriteRow(recipeId: 'b', createdAt: DateTime.utc(2026, 12, 2)),
      FavoriteRow(recipeId: 'a', createdAt: DateTime.utc(2026, 12, 1)),
    ];
    await pumpSearch(t);
    expect(find.text('Tất cả'), findsWidgets);
    expect(find.text('Yêu thích (2)'), findsOneWidget);
    await openFavorites(t);
    expect(find.text('Yêu thích (2)'), findsOneWidget);
    expect(find.textContaining('2 món · mới thích gần đây ở trên'), findsOneWidget);
    // Ẩn bộ lọc và sắp xếp
    expect(find.text('Từ tủ lạnh'), findsNothing);
    expect(find.byTooltip('Bộ lọc'), findsNothing);
    expect(find.text('Tìm trong món yêu thích'), findsOneWidget);
    final pho = t.getTopLeft(find.text('Phở bò tái')).dy;
    final ca = t.getTopLeft(find.text('Cá basa kho tộ')).dy;
    expect(pho, lessThan(ca));
    expect(find.byIcon(Icons.favorite), findsNWidgets(2)); // 2 thẻ (segment không có icon)
  });

  testWidgets('Tất cả: thẻ món có tim, đã thích thì tim hồng', (t) async {
    favRepo.rows = [FavoriteRow(recipeId: 'a', createdAt: DateTime.utc(2026, 12, 1))];
    await pumpSearch(t);
    expect(find.text('2 món'), findsOneWidget);
    expect(
      find.descendant(of: heartOf('Cá basa kho tộ'), matching: find.byIcon(Icons.favorite)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: heartOf('Phở bò tái'), matching: find.byIcon(Icons.favorite_border)),
      findsOneWidget,
    );
  });

  testWidgets('Yêu thích trống → Khám phá món ăn về Tất cả', (t) async {
    await pumpSearch(t);
    await openFavorites(t);
    expect(find.text('Yêu thích (0)'), findsOneWidget);
    expect(find.text('Chưa có món yêu thích'), findsOneWidget);
    expect(find.textContaining('Chạm ♡ trên món'), findsOneWidget);
    await t.tap(find.text('Khám phá món ăn'));
    await t.pumpAndSettle();
    expect(find.text('2 món'), findsOneWidget);
    expect(find.text('Tìm tên món…'), findsOneWidget);
  });

  testWidgets('Yêu thích đang tải → skeleton', (t) async {
    favRepo.gates['fetch'] = Completer<void>();
    await pumpSearch(t);
    await openFavorites(t);
    expect(find.byType(RecipeCardSkeleton), findsWidgets);
    favRepo.rows = [FavoriteRow(recipeId: 'a', createdAt: DateTime.utc(2026, 12, 1))];
    favRepo.gates['fetch']!.complete();
    await t.pumpAndSettle();
    expect(find.byType(RecipeCardSkeleton), findsNothing);
    expect(find.text('Cá basa kho tộ'), findsOneWidget);
  });

  testWidgets('Yêu thích mất mạng có Thử lại', (t) async {
    favRepo.failOnce['fetch'] = const FavoriteOffline();
    favRepo.rows = [FavoriteRow(recipeId: 'a', createdAt: DateTime.utc(2026, 12, 1))];
    await pumpSearch(t);
    await openFavorites(t);
    expect(find.text('Không có kết nối mạng'), findsOneWidget);
    await t.tap(find.text('Thử lại'));
    await t.pumpAndSettle();
    expect(find.text('Cá basa kho tộ'), findsOneWidget);
    expect(find.text('Không có kết nối mạng'), findsNothing);
  });

  testWidgets('món không có trong catalog: fetchDetail; null thì bỏ', (t) async {
    repo.details = {'x': detail(id: 'x')};
    favRepo.rows = [
      FavoriteRow(recipeId: 'gone', createdAt: DateTime.utc(2026, 12, 3)),
      FavoriteRow(recipeId: 'x', createdAt: DateTime.utc(2026, 12, 2)),
      FavoriteRow(recipeId: 'a', createdAt: DateTime.utc(2026, 12, 1)),
    ];
    await pumpSearch(t);
    await openFavorites(t);
    expect(find.textContaining('2 món · mới thích'), findsOneWidget);
    expect(repo.detailCalls.toSet(), {'gone', 'x'});
    // Bật lại chế độ không tra lại id đã có kết quả
    await t.tap(find.text('Tất cả'));
    await t.pumpAndSettle();
    await openFavorites(t);
    expect(repo.detailCalls.length, 2);
  });

  testWidgets('tra món về sau khi đã về Tất cả: không hiện snackbar "Một số món chưa tải được"',
      (t) async {
    repo.failDetail = {'x'};
    repo.detailGate = Completer<void>();
    favRepo.rows = [
      FavoriteRow(recipeId: 'x', createdAt: DateTime.utc(2026, 12, 2)),
      FavoriteRow(recipeId: 'a', createdAt: DateTime.utc(2026, 12, 1)),
    ];
    await pumpSearch(t);
    await t.tap(find.textContaining('Yêu thích ('));
    await t.pump();
    await t.tap(find.text('Tất cả'));
    await t.pump();
    repo.detailGate!.complete();
    await t.pumpAndSettle();
    expect(find.text('Một số món chưa tải được'), findsNothing);
    // Vẫn ở Tất cả
    expect(find.text('Phở bò tái'), findsOneWidget);
  });

  testWidgets('mọi món tra lỗi → khung mất mạng; một vài lỗi → snackbar', (t) async {
    repo.failDetail = {'x', 'y'};
    favRepo.rows = [
      FavoriteRow(recipeId: 'x', createdAt: DateTime.utc(2026, 12, 2)),
      FavoriteRow(recipeId: 'y', createdAt: DateTime.utc(2026, 12, 1)),
    ];
    await pumpSearch(t);
    await openFavorites(t);
    expect(find.text('Không có kết nối mạng'), findsOneWidget);

    repo.failDetail = {'y'};
    repo.details = {'x': detail(id: 'x')};
    await t.tap(find.text('Thử lại'));
    await t.pumpAndSettle();
    expect(find.textContaining('1 món · mới thích'), findsOneWidget);
    expect(find.text('Một số món chưa tải được'), findsOneWidget);
  });

  testWidgets('tìm theo tên không dấu trong Yêu thích', (t) async {
    favRepo.rows = [
      FavoriteRow(recipeId: 'b', createdAt: DateTime.utc(2026, 12, 2)),
      FavoriteRow(recipeId: 'a', createdAt: DateTime.utc(2026, 12, 1)),
    ];
    await pumpSearch(t);
    await openFavorites(t);
    await t.enterText(find.byKey(const Key('recipeSearchField')), 'pho bo');
    await t.pump(const Duration(milliseconds: 350));
    expect(find.text('Phở bò tái'), findsOneWidget);
    expect(find.text('Cá basa kho tộ'), findsNothing);
    expect(find.textContaining('1 món · mới thích'), findsOneWidget);
  });

  testWidgets('bỏ tim trong Yêu thích thì thẻ biến mất; lỗi thì hiện lại', (t) async {
    favRepo.rows = [
      FavoriteRow(recipeId: 'b', createdAt: DateTime.utc(2026, 12, 2)),
      FavoriteRow(recipeId: 'a', createdAt: DateTime.utc(2026, 12, 1)),
    ];
    await pumpSearch(t);
    await openFavorites(t);

    final gate = favRepo.gates['remove'] = Completer<void>();
    favRepo.failOnce['remove'] = const FavoriteOffline();
    await t.tap(heartOf('Phở bò tái'));
    await t.pump();
    expect(find.text('Phở bò tái'), findsNothing);
    expect(find.text('Yêu thích (1)'), findsOneWidget);
    gate.complete();
    await t.pumpAndSettle();
    expect(find.text('Phở bò tái'), findsOneWidget);
    expect(find.text('Chưa lưu được, thử lại'), findsOneWidget);

    favRepo.gates.remove('remove');
    await t.tap(heartOf('Cá basa kho tộ'));
    await t.pumpAndSettle();
    expect(find.text('Cá basa kho tộ'), findsNothing);
    expect(find.textContaining('1 món · mới thích'), findsOneWidget);
  });

  testWidgets('thích ở chat → tim ở Tìm món và Chi tiết món đổi theo', (t) async {
    // Bật cây semantics để kiểm nhãn tim ở Chi tiết món
    final semantics = t.ensureSemantics();
    final chat = FakeChatHistory()
      ..result = restoredWith(
        sessionId: 's1',
        turns: [
          const UserTurn('Gợi ý bữa tối'),
          AssistantTurn(
            kind: AssistantKind.recommend,
            message: 'Món nhiều đạm.',
            cards: [CardRecipe((recommendWith('a') as RecommendReply).recipes.first)],
            recipeId: 'a',
            restored: true,
          ),
        ],
      );
    repo.details = {'a': detail(id: 'a')};
    final router = await pumpSearch(t, chat: chat);
    router.push('/chat');
    await t.pumpAndSettle();
    final chatHeart = find.descendant(
      of: find.byType(SuggestionCard),
      matching: find.byType(FavoriteButton),
    );
    expect(chatHeart, findsOneWidget);
    await t.tap(chatHeart);
    await t.pumpAndSettle();
    expect(favRepo.calls.where((c) => c.$1 == 'add'), [('add', 'a')]);

    router.pop();
    await t.pumpAndSettle();
    expect(
      find.descendant(of: heartOf('Cá basa kho tộ'), matching: find.byIcon(Icons.favorite)),
      findsOneWidget,
    );
    expect(find.text('Yêu thích (1)'), findsOneWidget);

    await t.tap(find.text('Cá basa kho tộ'));
    await t.pumpAndSettle();
    expect(find.byType(RecipeDetailScreen), findsOneWidget);
    expect(find.bySemanticsLabel('Bỏ yêu thích'), findsOneWidget);
    // Bỏ tim ở Chi tiết món → về Tìm món thấy tim rỗng
    await t.tap(find.bySemanticsLabel('Bỏ yêu thích'));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Thêm vào yêu thích'), findsOneWidget);
    router.pop();
    await t.pumpAndSettle();
    expect(
      find.descendant(of: heartOf('Cá basa kho tộ'), matching: find.byIcon(Icons.favorite_border)),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
