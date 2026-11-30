import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/core/theme.dart';
import 'package:elytra/core/vn_date.dart';
import 'package:elytra/features/auth/auth_repository.dart';
import 'package:elytra/features/chat/chat_controller.dart';
import 'package:elytra/features/chat/chat_history_repository.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/chat/chat_repository.dart';
import 'package:elytra/features/chat/widgets/action_chips.dart';
import 'package:elytra/features/chat/widgets/budget_strip.dart';
import 'package:elytra/features/chat/widgets/chat_banners.dart';
import 'package:elytra/features/chat/widgets/chat_input.dart';
import 'package:elytra/features/chat/widgets/meal_sheet.dart';
import 'package:elytra/features/chat/widgets/message_bubble.dart';
import 'package:elytra/features/chat/widgets/nutrition_card.dart';
import 'package:elytra/features/chat/widgets/other_recipes.dart';
import 'package:elytra/features/chat/widgets/quick_chips.dart';
import 'package:elytra/features/chat/widgets/suggestion_card.dart';
import 'package:elytra/features/chat/widgets/typing_indicator.dart';
import 'package:elytra/features/favorites/favorites_scope.dart';
import 'package:elytra/features/favorites/favorites_store.dart';
import 'package:elytra/features/favorites/widgets/favorite_button.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/meal_logs/diary_scope.dart';
import 'package:elytra/features/meal_logs/diary_store.dart';
import 'package:elytra/features/meal_logs/meal_log_repository.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:elytra/features/recipes/recipe_lookup.dart';
import 'package:elytra/features/recipes/recipe_repository.dart';

/// Màn Chat AI (§7.1, khung `chat-00a` … `chat-15`).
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

enum _MenuAction { newChat, clearHistory }

/// Lấy store từ scope mà không đăng ký theo dõi: màn không dựng lại khi nhật ký,
/// tim hay catalog đổi (các widget con tự nghe nếu cần).
N? _peek<T extends InheritedNotifier<N>, N extends Listenable>(
  BuildContext c,
) => c.getInheritedWidgetOfExactType<T>()?.notifier;

class _ChatScreenState extends State<ChatScreen> {
  ChatController? _controller;
  late DiaryStore _diary;
  RecipeCatalog? _catalog;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  Timer? _lockTicker;
  int _seenTurns = 0;
  bool _seenBusy = false;

  ChatController get _c => _controller!;

  @override
  void initState() {
    super.initState();
    // Không tải trong build: store báo đổi ngay khi chuyển sang loading
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_peek<FavoritesScope, FavoritesStore>(context)?.ensureLoaded());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final diary = _peek<DiaryScope, DiaryStore>(context);
    if (diary == null) {
      throw FlutterError('ChatScreen cần DiaryScope phía trên.');
    }
    _diary = diary;
    final diaryGen = diary.generation;
    _catalog = _peek<RecipeScope, RecipeCatalog>(context);
    final favorites = _peek<FavoritesScope, FavoritesStore>(context);
    _controller = ChatController(
      repo: widget.repo ?? chatRepo,
      history: widget.history ?? _defaultHistory(),
      meal: widget.meal,
      // Phản hồi có thể về sau khi màn đóng: user đã đổi thì không ghi vào nhật ký mới
      onLogged: (item, budget, meal, replayed) => diary.generation == diaryGen
          ? diary.applyLogged(item, budget, meal: meal, replayed: replayed)
          : AddResult(item: item, budget: budget, replayed: replayed),
      onFavorites: favorites?.seed ?? (_) {},
      onUnauthorized: widget.onUnauthorized ?? authRepo.signOut,
    )..addListener(_onChanged);
    // Mở màn chỉ tải lịch sử và ngân sách bữa, không gọi AI
    unawaited(_c.init());
  }

  ChatHistorySource _defaultHistory() {
    final catalog = _catalog;
    if (catalog == null) {
      throw FlutterError('ChatScreen cần RecipeScope phía trên.');
    }
    final lookup = RecipeLookup(catalog: catalog, repo: recipeRepo);
    return ChatHistoryLoader(
      repo: SupabaseChatHistoryRepository(),
      resolve: lookup.resolve,
      allergens: () => lookup.allergens,
    );
  }

  @override
  void dispose() {
    _lockTicker?.cancel();
    _controller?.removeListener(_onChanged);
    _controller?.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onChanged() {
    // Đếm ngược 429 theo giây; tự tắt khi hết khoá
    if (_c.lockRemaining != null) {
      _lockTicker ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (_c.lockRemaining == null) {
          _lockTicker?.cancel();
          _lockTicker = null;
        }
        setState(() {});
      });
    } else {
      _lockTicker?.cancel();
      _lockTicker = null;
    }
    // Có lượt mới hoặc bắt đầu chờ: cuộn xuống đáy
    final count = _c.turns.length;
    if (count != _seenTurns || _c.busy != _seenBusy) {
      _seenTurns = count;
      _seenBusy = _c.busy;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        unawaited(
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          ),
        );
      });
    }
  }

  // ---- Thao tác ----

  void _onChip(QuickChip chip) {
    switch (chip) {
      case QuickChip.suggest:
        unawaited(_c.suggest());
      case QuickChip.accept:
        unawaited(_accept());
      case QuickChip.soup || QuickChip.protein:
        unawaited(_c.sendText(chip.label));
      case QuickChip.swap:
        unawaited(_c.swap());
      case QuickChip.howToCook:
        unawaited(_c.howToCook());
      case QuickChip.nutrition:
        unawaited(_c.nutrition());
    }
  }

  void _sendText(String text) {
    final t = text.trim();
    if (!_c.canSend || t.isEmpty || t.length > chatMaxLength) return;
    _input.clear();
    unawaited(_c.sendText(t));
  }

  Future<void> _accept() => _afterLog(_c.accept());

  Future<void> _retry() => _afterLog(_c.retry());

  /// "Ăn món này" (hoặc gửi lại nó) thành công: snackbar "Đã thêm vào bữa … · Hoàn tác".
  Future<void> _afterLog(Future<AddResult?> pending) async {
    final messenger = ScaffoldMessenger.of(context);
    final meal = _c.meal;
    final r = await pending;
    if (r == null || !mounted) return;
    final shown = r.item.mealType ?? meal;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          // Có action thì Flutter mặc định giữ snackbar tới khi bấm; spec cần tự đóng sau 4 giây
          persist: false,
          content: Text('Đã thêm vào bữa ${shown.labelVi}'),
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () => unawaited(_undo(r, messenger)),
          ),
        ),
      );
  }

  Future<void> _undo(AddResult r, ScaffoldMessengerState messenger) async {
    try {
      await _diary.undoAdd(r);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Không hoàn tác được. Thử lại sau.')),
      );
      return;
    }
    if (mounted) unawaited(_c.refreshBudget());
  }

  void _openRecipe(String id) {
    Recipe? initial;
    for (final r in _catalog?.recipes ?? const <Recipe>[]) {
      if (r.id == id) initial = r;
    }
    context.push('/recipes/$id', extra: initial);
  }

  void _openDiaryToday() {
    _diary.requestDiaryView(
      DiaryViewRequest(segment: DiarySegment.byDay, date: _diary.today),
    );
    context.go('/diary');
  }

  Future<void> _pickMeal() async {
    final log = _diary.day(_diary.today).log;
    double logged(MealType m) => log?.meals[m]?.kcal ?? 0;
    final subtitles = <MealType, String>{
      for (final m in MealType.values)
        if (logged(m) > 0) m: 'Đã ghi ${formatKcal(logged(m))} kcal',
    };
    // Bữa chưa ghi: hỏi ngân sách song song (RPC, không tốn lượt AI); bữa đang chọn
    // đã có số thì dùng lại. Lỗi của bữa nào chỉ làm mất dòng phụ của bữa đó.
    final current = _c.budget;
    final estimates = <MealType, Future<MealBudget?>>{
      for (final m in MealType.values)
        if (logged(m) <= 0)
          m: (m == _c.meal && current != null && current.meal == m)
              ? Future.value(current)
              : _c.repo
                  .mealBudget(m)
                  .then<MealBudget?>((b) => b)
                  .catchError((Object _) => null),
    };
    final picked = await showMealSheet(
      context,
      current: _c.meal,
      subtitles: subtitles,
      estimates: estimates,
    );
    if (picked == null || picked == _c.meal || !mounted) return;
    unawaited(_c.changeMeal(picked));
  }

  Future<void> _onMenu(_MenuAction a) async {
    switch (a) {
      case _MenuAction.newChat:
        _c.newConversation();
      case _MenuAction.clearHistory:
        final ok = await showDialog<bool>(
          context: context,
          builder: (_) => const _ClearHistoryDialog(),
        );
        if (ok != true || !mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        try {
          await _c.clearHistory();
        } catch (_) {
          messenger.showSnackBar(
            const SnackBar(content: Text('Chưa xoá được, thử lại')),
          );
        }
    }
  }

  // ---- Giao diện ----

  String _dateLabel(String iso) {
    final today = DateTime.tryParse(_diary.today);
    final d = DateTime.tryParse(iso);
    if (today == null || d == null) return iso;
    if (iso == _diary.today) return 'Hôm nay';
    if (iso == isoDate(DateTime.utc(today.year, today.month, today.day - 1))) {
      return 'Hôm qua';
    }
    return '${weekdayLong(d)}, ${d.day}/${d.month}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final c = _c;
        final until = c.lockedUntil;
        final remaining = c.lockRemaining;
        final String? lockedText = c.profileMissing
            ? 'Khai báo thể trạng để bắt đầu'
            : (remaining != null && until != null)
            ? 'Thử lại sau ${unlockClockLabel(until)}'
            : null;
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: _ChatAppBar(
            meal: c.meal,
            onPickMeal: _pickMeal,
            onMenu: _onMenu,
          ),
          body: Column(
            children: [
              if (!c.profileMissing)
                BudgetStrip(
                  meal: c.meal,
                  budget: c.budget,
                  loading: c.budgetState == LoadState.loading,
                  loggedKcal: c.loggedKcal,
                  loggedRemaining: c.loggedRemaining,
                ),
              Expanded(
                child: c.profileMissing
                    ? _ProfileMissingView(
                        onDeclare: () => context.go('/onboarding'),
                      )
                    : _conversation(c),
              ),
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.outline)),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (remaining != null && until != null)
                        RateLimitBanner(until: until, remaining: remaining)
                      else if (c.offline)
                        const OfflineBanner(),
                      if (!c.profileMissing)
                        QuickChipRow(
                          chips: c.quickChips,
                          enabled: c.canSend,
                          onTap: _onChip,
                        ),
                      ChatInput(
                        controller: _input,
                        canSend: c.canSend,
                        lockedText: lockedText,
                        onSend: _sendText,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _conversation(ChatController c) {
    final turns = c.turns;
    final skeleton =
        c.historyState == LoadState.loading &&
        !c.busy &&
        turns.length == 1 &&
        turns.first is GreetingTurn;
    // Chỉ lượt gợi ý có món mới nhất mới có lưới hành động
    final latestRec = turns.lastIndexWhere(
      (t) =>
          t is AssistantTurn &&
          t.kind == AssistantKind.recommend &&
          t.cards.isNotEmpty,
    );
    final children = <Widget>[
      if (c.historyState == LoadState.failed)
        HistoryErrorBanner(onRetry: () => unawaited(c.retryHistory())),
      if (skeleton)
        const HistorySkeleton()
      else ...[
        for (var i = 0; i < turns.length; i++)
          _turn(
            c,
            turns[i],
            index: i,
            isLast: i == turns.length - 1,
            latestRec: latestRec,
          ),
      ],
      if (c.busy) TypingIndicator(animate: widget.animateTyping, slow: c.slow),
    ];
    return ListView.separated(
      controller: _scroll,
      padding: const EdgeInsets.all(16),
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) => children[i],
    );
  }

  Widget _turn(
    ChatController c,
    ChatTurn t, {
    required int index,
    required bool isLast,
    required int latestRec,
  }) {
    switch (t) {
      case GreetingTurn():
        return AssistantRow(
          children: [
            AssistantBubble.text(
              'Chào bạn! Mình gợi ý món theo lượng calo còn lại của bữa ${c.meal.labelVi}. '
              'Bấm **Gợi ý món** hoặc nhập điều bạn muốn ăn.',
            ),
          ],
        );
      case UserTurn():
        return Align(
          alignment: Alignment.centerRight,
          child: UserBubble(
            text: t.text,
            failed: t.failed,
            // Bubble lỗi cũ không còn gửi lại được thì ẩn nút
            onRetry: c.canRetry(t) ? () => unawaited(_retry()) : null,
          ),
        );
      case DateDivider():
        return DateChip(_dateLabel(t.date));
      case AssistantTurn():
        return AssistantRow(
          children: _assistant(
            c,
            t,
            isLast: isLast,
            isLatestRec: index == latestRec,
          ),
        );
    }
  }

  List<Widget> _assistant(
    ChatController c,
    AssistantTurn t, {
    required bool isLast,
    required bool isLatestRec,
  }) {
    final locked = c.lockRemaining != null;
    final out = <Widget>[
      if (t.message.trim().isNotEmpty) AssistantBubble.text(t.message),
      if (t.fallback) const FallbackNote(),
    ];
    switch (t.kind) {
      case AssistantKind.recommend:
        if (t.cards.isNotEmpty) out.add(_mainCard(t));
        if (isLatestRec && !locked && (t.actionable || !t.restored)) {
          out.add(
            ActionGrid(
              enabled:
                  t.actionable &&
                  c.canSend &&
                  c.currentRecipe?.id == t.recipeId,
              onAccept: () => unawaited(_accept()),
              onSwap: () => unawaited(c.swap()),
              onHowToCook: () => unawaited(c.howToCook()),
              onNutrition: () => unawaited(c.nutrition()),
            ),
          );
        }
        final others = [
          for (final s in t.cards.skip(1).take(3))
            if (s is CardRecipe) s.r,
        ];
        if (others.isNotEmpty) {
          out.add(
            OtherRecipes(
              recipes: others,
              rowBuilder: (r) => OtherRecipeRow(
                r: r,
                favorite: FavoriteButton(recipeId: r.id),
                onTap: () => _openRecipe(r.id),
              ),
            ),
          );
        }
      case AssistantKind.goalReached:
        if (isLast) {
          out.add(
            ChatActionButton(
              icon: Icons.calendar_today_outlined,
              label: 'Xem nhật ký hôm nay',
              onPressed: _openDiaryToday,
            ),
          );
        }
      case AssistantKind.empty:
        if (isLast) {
          out.add(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (c.meal != MealType.snack)
                  ChatActionButton(
                    icon: Icons.cookie_outlined,
                    label: 'Đổi sang bữa phụ',
                    onPressed: () => unawaited(c.changeMeal(MealType.snack)),
                  ),
                ChatActionButton(
                  icon: Icons.add,
                  label: 'Trò chuyện mới',
                  onPressed: c.newConversation,
                ),
              ],
            ),
          );
        }
      case AssistantKind.howToCook:
        final id = t.info?.id ?? t.recipeId;
        if (id != null) {
          out.add(
            ChatActionButton(
              icon: Icons.menu_book_outlined,
              label: 'Xem công thức đầy đủ',
              onPressed: () => _openRecipe(id),
            ),
          );
        }
      case AssistantKind.nutrition:
        final info = t.info;
        if (info != null) out.add(NutritionCard(info: info));
      case AssistantKind.outOfScope:
        if (isLast) {
          out.add(
            QuickChipColumn(
              chips: const [
                QuickChip.suggest,
                QuickChip.soup,
                QuickChip.protein,
              ],
              enabled: c.canSend,
              onTap: _onChip,
            ),
          );
        }
      case AssistantKind.logged || AssistantKind.notice:
        break;
    }
    return out;
  }

  Widget _mainCard(AssistantTurn t) {
    return switch (t.cards.first) {
      CardRecipe(:final r) => SuggestionCard(
        r: r,
        showPick: !t.restored,
        favorite: FavoriteButton(
          recipeId: r.id,
          style: FavoriteStyle.onImage,
        ),
        onTap: () => _openRecipe(r.id),
      ),
      CardGone() => const UnavailableRecipeCard(
        text: 'Món này không còn trên Elytra',
      ),
      CardFailed() => const UnavailableRecipeCard(
        text: 'Không tải được món này',
      ),
    };
  }
}

/// App bar: ←, "Trợ lý Elytra", dòng phụ "Gợi ý cho bữa … ▾" mở sheet bữa, menu ⋮.
class _ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ChatAppBar({
    required this.meal,
    required this.onPickMeal,
    required this.onMenu,
  });

  final MealType meal;
  final VoidCallback onPickMeal;
  final void Function(_MenuAction) onMenu;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 64,
      backgroundColor: AppColors.surface,
      surfaceTintColor: AppColors.surface,
      titleSpacing: 0,
      leading: IconButton(
        tooltip: 'Quay lại',
        icon: const Icon(
          Icons.chevron_left,
          size: 28,
          color: AppColors.textPrimary,
        ),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Trợ lý Elytra',
            style: TextStyle(
              fontSize: 18,
              height: 24 / 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          Semantics(
            button: true,
            label: 'Đổi bữa',
            child: InkWell(
              onTap: onPickMeal,
              borderRadius: BorderRadius.circular(8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Gợi ý cho bữa ${meal.labelVi}',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const Icon(
                    Icons.arrow_drop_down,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      actions: [
        PopupMenuButton<_MenuAction>(
          tooltip: 'Tuỳ chọn',
          icon: const Icon(Icons.more_vert, color: AppColors.textPrimary),
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          onSelected: onMenu,
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: _MenuAction.newChat,
              child: _MenuRow(
                icon: Icons.add,
                label: 'Cuộc trò chuyện mới',
                color: AppColors.textPrimary,
              ),
            ),
            PopupMenuItem(
              value: _MenuAction.clearHistory,
              child: _MenuRow(
                icon: Icons.delete_outline,
                label: 'Xoá lịch sử chat',
                color: AppColors.onErrorContainer,
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 22, color: color),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              height: 22 / 15,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// Hộp xác nhận xoá lịch sử (khung 00f); trả true khi bấm "Xoá".
class _ClearHistoryDialog extends StatelessWidget {
  const _ClearHistoryDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Xoá lịch sử chat?',
        style: TextStyle(
          fontSize: 20,
          height: 28 / 20,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      content: const Text(
        'Mọi cuộc trò chuyện với Trợ lý Elytra sẽ bị xoá và không khôi phục được. '
        'Món đã ghi vào nhật ký vẫn giữ nguyên.',
        style: TextStyle(
          fontSize: 14,
          height: 20 / 14,
          color: AppColors.textSecondary,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            minimumSize: const Size(72, 48),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: const Text('Huỷ'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.onErrorContainer,
            foregroundColor: AppColors.surface,
            minimumSize: const Size(72, 48),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: const Text('Xoá'),
        ),
      ],
    );
  }
}

/// Khung 13: khối khai báo thể trạng giữa vùng hội thoại.
class _ProfileMissingView extends StatelessWidget {
  const _ProfileMissingView({required this.onDeclare});

  final VoidCallback onDeclare;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight - 32),
          child: Center(child: ProfileMissingBlock(onDeclare: onDeclare)),
        ),
      ),
    );
  }
}
