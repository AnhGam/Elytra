import 'dart:async';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/favorites/favorites_repository.dart';
import 'package:elytra/features/favorites/favorites_scope.dart';
import 'package:elytra/features/favorites/favorites_store.dart';
import 'package:elytra/features/favorites/widgets/favorite_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_favorites_repository.dart';

void main() {
  late FakeFavoritesRepository favRepo;
  late FavoritesStore store;

  setUp(() {
    favRepo = FakeFavoritesRepository();
    store = FavoritesStore(repo: favRepo);
  });

  tearDown(() => store.dispose());

  Widget wrapFav(Widget child) => MaterialApp(
        home: Scaffold(
          body: FavoritesScope(store: store, child: Center(child: child)),
        ),
      );

  testWidgets('tim: Semantics và đổi trạng thái', (t) async {
    await t.pumpWidget(wrapFav(const FavoriteButton(recipeId: 'a')));
    expect(find.bySemanticsLabel('Thêm vào yêu thích'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(t.widget<Icon>(find.byIcon(Icons.favorite_border)).color, AppColors.textMuted);
    await t.tap(find.byType(FavoriteButton));
    await t.pump();
    expect(find.bySemanticsLabel('Bỏ yêu thích'), findsOneWidget);
    expect(t.widget<Icon>(find.byIcon(Icons.favorite)).color, AppColors.favorite);
    expect(favRepo.calls, [('add', 'a')]);
  });

  testWidgets('semantics: nút riêng có hành động tap, không gộp vào cha', (t) async {
    final semantics = t.ensureSemantics();
    // Cha là một node header (như phần ảnh của app bar Chi tiết món)
    await t.pumpWidget(wrapFav(
      Semantics(
        container: true,
        header: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Cá basa kho tộ'),
            const FavoriteButton(recipeId: 'a'),
          ],
        ),
      ),
    ));
    expect(
      t.getSemantics(find.byType(FavoriteButton)),
      matchesSemantics(
        label: 'Thêm vào yêu thích',
        isButton: true,
        hasTapAction: true,
      ),
    );
    t.semantics.tap(find.semantics.byLabel('Thêm vào yêu thích'));
    await t.pump();
    expect(store.isFavorite('a'), isTrue);
    semantics.dispose();
  });

  testWidgets('vùng chạm 48 × 48', (t) async {
    await t.pumpWidget(wrapFav(const FavoriteButton(recipeId: 'a')));
    expect(t.getSize(find.byType(FavoriteButton)), const Size(48, 48));
  });

  testWidgets('onImage: chưa thích icon trắng, đã thích nền trắng tim hồng', (t) async {
    await t.pumpWidget(wrapFav(
      const FavoriteButton(recipeId: 'a', style: FavoriteStyle.onImage),
    ));
    expect(t.widget<Icon>(find.byIcon(Icons.favorite_border)).color, AppColors.surface);
    await t.tap(find.byType(FavoriteButton));
    await t.pump();
    expect(t.widget<Icon>(find.byIcon(Icons.favorite)).color, AppColors.favorite);
  });

  testWidgets('lỗi thì rollback và snackbar', (t) async {
    favRepo.failOnce['add'] = const FavoriteOffline();
    await t.pumpWidget(wrapFav(const FavoriteButton(recipeId: 'a')));
    await t.tap(find.byType(FavoriteButton));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.text('Chưa lưu được, thử lại'), findsOneWidget);
  });

  testWidgets('bấm hai lần khi request đầu chưa xong chỉ gửi một request', (t) async {
    favRepo.gate = Completer<void>();
    await t.pumpWidget(wrapFav(const FavoriteButton(recipeId: 'a')));
    await t.tap(find.byType(FavoriteButton));
    await t.pump();
    await t.tap(find.byType(FavoriteButton));
    await t.pump();
    favRepo.gate!.complete();
    await t.pumpAndSettle();
    expect(favRepo.calls, [('add', 'a')]);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets('không có FavoritesScope thì không hiện gì', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: Scaffold(body: FavoriteButton(recipeId: 'a')),
    ));
    expect(find.byType(Icon), findsNothing);
  });
}
