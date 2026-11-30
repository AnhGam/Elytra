import 'package:elytra/core/meal_time.dart';
import 'package:elytra/features/chat/chat_repository.dart';
import 'package:elytra/features/chat/chat_screen.dart';
import 'package:elytra/features/favorites/favorites_scope.dart';
import 'package:elytra/features/favorites/favorites_store.dart';
import 'package:elytra/features/meal_logs/diary_scope.dart';
import 'package:elytra/features/meal_logs/diary_store.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_chat_history.dart';
import '../helpers/fake_chat_repository.dart';
import '../helpers/fake_favorites_repository.dart';
import '../helpers/fake_meal_log_repository.dart';
import '../helpers/fake_recipe_repository.dart';

void main() {
  testWidgets('mở màn: tải yêu thích sau frame đầu, không gọi AI', (t) async {
    final chatRepo = FakeChatRepository()..budgetError = const ChatOffline();
    final favRepo = FakeFavoritesRepository();
    final favs = FavoritesStore(repo: favRepo);
    addTearDown(favs.dispose);
    final diary = DiaryStore(repo: FakeMealLogRepository(), scheduleMidnight: false);
    addTearDown(diary.dispose);
    await t.pumpWidget(MaterialApp(
      home: FavoritesScope(
        store: favs,
        child: DiaryScope(
          store: diary,
          child: RecipeScope(
            catalog: RecipeCatalog(repo: FakeRecipeRepository()),
            child: ChatScreen(
              meal: MealType.dinner,
              repo: chatRepo,
              history: FakeChatHistory(),
              onUnauthorized: () async {},
              animateTyping: false,
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    expect(favRepo.calls.where((c) => c.$1 == 'fetch'), hasLength(1));
    expect(favs.status, FavoritesStatus.ready);
    expect(chatRepo.sent, isEmpty);
    expect(chatRepo.budgetCalls, 1);
    expect(find.text('Trợ lý Elytra'), findsOneWidget);
  });
}
