import 'dart:async';

import 'package:flutter/material.dart';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/core/theme.dart';
import 'package:elytra/features/auth/auth_repository.dart';
import 'package:elytra/features/chat/chat_controller.dart';
import 'package:elytra/features/chat/chat_history_repository.dart';
import 'package:elytra/features/chat/chat_repository.dart';
import 'package:elytra/features/favorites/favorites_scope.dart';
import 'package:elytra/features/meal_logs/diary_scope.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:elytra/features/recipes/recipe_lookup.dart';
import 'package:elytra/features/recipes/recipe_repository.dart';

/// Màn Chat AI (khung; bố cục và widget hoàn thiện ở Task 7).
/// Tham số tuỳ chọn để test tiêm bản giả; để trống thì dùng bản Supabase.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.meal,
    this.repo,
    this.history,
    this.onUnauthorized,
    this.animateTyping = true,
  });

  final MealType meal;
  final ChatRepository? repo;
  final ChatHistorySource? history;
  final Future<void> Function()? onUnauthorized;

  /// Test truyền false để `pumpAndSettle` không treo vì chấm "đang gõ".
  final bool animateTyping;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  ChatController? _controller;

  ChatController get _c => _controller!;

  @override
  void initState() {
    super.initState();
    // Không tải trong build: store báo đổi ngay khi chuyển sang loading
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(FavoritesScope.maybeOf(context)?.ensureLoaded());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final diary = DiaryScope.of(context);
    final favorites = FavoritesScope.maybeOf(context);
    _controller = ChatController(
      repo: widget.repo ?? chatRepo,
      history: widget.history ?? _defaultHistory(),
      meal: widget.meal,
      onLogged: (item, budget, meal, replayed) =>
          diary.applyLogged(item, budget, meal: meal, replayed: replayed),
      onFavorites: favorites?.seed ?? (_) {},
      onUnauthorized: widget.onUnauthorized ?? authRepo.signOut,
    );
    // Mở màn chỉ tải lịch sử và ngân sách bữa, không gọi AI
    unawaited(_c.init());
  }

  ChatHistorySource _defaultHistory() {
    final lookup = RecipeLookup(catalog: RecipeScope.of(context), repo: recipeRepo);
    return ChatHistoryLoader(
      repo: SupabaseChatHistoryRepository(),
      resolve: lookup.resolve,
      allergens: () => lookup.allergens,
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        title: const Text('Trợ lý Elytra'),
      ),
      // Nội dung hội thoại: Task 7
      body: ListenableBuilder(
        listenable: _c,
        builder: (context, _) => const SizedBox.shrink(),
      ),
    );
  }
}
