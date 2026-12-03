import 'package:elytra/core/router.dart';
import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/admin/admin_repository.dart';
import 'package:elytra/features/chat/chat_repository.dart';
import 'package:elytra/features/chat/chat_screen.dart';
import 'package:elytra/features/community/community_repository.dart';
import 'package:elytra/features/community/my_recipes_store.dart';
import 'package:elytra/features/favorites/favorites_scope.dart';
import 'package:elytra/features/favorites/favorites_store.dart';
import 'package:elytra/features/meal_logs/diary_scope.dart';
import 'package:elytra/features/meal_logs/diary_store.dart';
import 'package:elytra/features/profile/profile_repository.dart';
import 'package:elytra/features/profile/profile_screen.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'fake_admin_repository.dart';
import 'fake_chat_history.dart';
import 'fake_chat_repository.dart';
import 'fake_community_repository.dart';
import 'fake_favorites_repository.dart';
import 'fake_meal_log_repository.dart';
import 'fake_profile_repository.dart';

/// Trạng thái đăng nhập giả cho widget test.
class FakeAuth extends ChangeNotifier implements AuthGate {
  FakeAuth({required this.isLoggedIn});

  @override
  bool isLoggedIn;

  @override
  bool recovering = false;
}

/// Dựng app với router thật, catalog riêng và trang chủ giả (không gọi Supabase).
/// [store] null thì dùng store mới trên [FakeMealLogRepository], không hẹn giờ 0h.
/// [homeBuilder] null thì trang chủ là chữ 'HOME'. Tab Cá nhân là màn thật với
/// [profileRepo] (mặc định bản giả), email [email] và đăng xuất giả.
/// Màn `/chat` dùng repo và lịch sử giả (ngân sách bữa báo mất mạng);
/// [chatHistory] để dựng sẵn phiên cũ.
/// [community]: repo của segment Cộng đồng (mặc định bản giả, danh sách trống).
/// [admin] null thì router coi như không phải admin; [adminRepository]: repo màn Quản trị (mặc định bản giả, hàng chờ trống); [myRecipes] null thì dùng store trên repo giả.
Future<GoRouter> pumpTestApp(
  WidgetTester t, {
  required AuthGate auth,
  required RecipeCatalog catalog,
  DiaryStore? store,
  FavoritesStore? favorites,
  FakeChatHistory? chatHistory,
  AdminGate? admin,
  MyRecipesStore? myRecipes,
  ProfileRepository? profileRepo,
  CommunityRepository? community,
  AdminRepository? adminRepository,
  String? email = 'lananh@example.com',
  Future<void> Function()? signOut,
  String initialLocation = '/recipes',
  WidgetBuilder? homeBuilder,
}) async {
  final diary = store ??
      DiaryStore(repo: FakeMealLogRepository(), scheduleMidnight: false);
  if (store == null) addTearDown(diary.dispose);
  final favs = favorites ?? FavoritesStore(repo: FakeFavoritesRepository());
  if (favorites == null) addTearDown(favs.dispose);
  final mine = myRecipes ?? MyRecipesStore(repo: FakeCommunityRepository());
  if (myRecipes == null) addTearDown(mine.dispose);
  final router = buildRouter(
    auth: auth,
    admin: admin,
    initialLocation: initialLocation,
    homeBuilder: homeBuilder ?? (_) => const Text('HOME'),
    profileRepo: profileRepo ?? FakeProfileRepository(),
    communityRepo: community ?? FakeCommunityRepository(),
    adminRepository: adminRepository ?? FakeAdminRepository(),
    profileBuilder: (_) => ProfileScreen(
      repo: profileRepo ?? FakeProfileRepository(),
      email: () => email,
      signOut: signOut ?? () async {},
    ),
    chatBuilder: (_, meal) => ChatScreen(
      meal: meal,
      repo: FakeChatRepository()..budgetError = const ChatOffline(),
      history: chatHistory ?? FakeChatHistory(),
      onUnauthorized: () async {},
      animateTyping: false,
    ),
  );
  addTearDown(router.dispose);
  await t.pumpWidget(MaterialApp.router(
    routerConfig: router,
    builder: (context, child) {
      Widget tree = MyRecipesScope(
        store: mine,
        child: FavoritesScope(
          store: favs,
          child: DiaryScope(
            store: diary,
            child: RecipeScope(catalog: catalog, child: child!),
          ),
        ),
      );
      if (admin != null) tree = AdminScope(gate: admin, child: tree);
      return tree;
    },
  ));
  return router;
}
