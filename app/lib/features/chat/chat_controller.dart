// Controller của màn Chat AI: điều khiển lượt hội thoại, khoá 429, thử lại an toàn.
// Ghi nhật ký và seed tim được tiêm dưới dạng callback để test không cần store thật.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/meal_time.dart';
import '../meal_logs/meal_log_models.dart';
import '../meal_logs/meal_log_repository.dart';
import '../meal_logs/request_keys.dart';
import 'chat_models.dart';
import 'chat_repository.dart';
import 'swap_request.dart';

/// Nguồn khôi phục và xoá lịch sử chat (bản thật ở Task 4b).
abstract class ChatHistorySource {
  Future<RestoredChat> restore({required String today, required MealType meal});
  Future<void> deleteAll();
}

/// Ghi món vừa ăn vào nhật ký (thường là `DiaryStore.applyLogged`).
typedef LoggedSink = AddResult Function(
    MealLogItem item, Budget budget, MealType meal, bool replayed);

void _ignore(Map<String, bool> _) {}

enum QuickChip {
  suggest('Gợi ý món'),
  accept('Ăn món này'),
  soup('Món nước, ít dầu mỡ'),
  protein('Món nhiều đạm'),
  swap('Đổi món khác'),
  howToCook('Nấu thế nào?'),
  nutrition('Dinh dưỡng');

  const QuickChip(this.label);

  final String label;
}

enum LoadState { loading, ready, failed, profileMissing }

const _acceptLabel = 'Ăn món này';
const _notFoundMessage = 'Món này không còn trên Elytra. Bạn thử hỏi món khác nhé.';
const _maxRejected = 50;
const _maxTextLength = 500;

/// Request đã lỗi, giữ để gửi lại y nguyên.
class _Failed {
  _Failed(this.request, {this.rekey = false});

  final ChatRequest request;

  /// Server báo trùng khoá: lần gửi lại phải xin khoá mới.
  final bool rekey;
}

class ChatController extends ChangeNotifier {
  ChatController({
    required this.repo,
    required this.history,
    required MealType meal,
    required this.onLogged,
    this.onFavorites = _ignore,
    this.onUnauthorized,
    this._now = vnNow,
    RequestKeys? keys,
    this.slowAfter = const Duration(seconds: 8),
    this.historyGrace = const Duration(seconds: 3),
    this.historyTimeout = const Duration(seconds: 15),
  })  : _meal = meal,
        _keys = keys ?? RequestKeys() {
    _turns = [GreetingTurn(meal)];
  }

  final ChatRepository repo;
  final ChatHistorySource history;
  final LoggedSink onLogged;
  final void Function(Map<String, bool>) onFavorites;
  final Future<void> Function()? onUnauthorized;
  final Duration slowAfter;
  final Duration historyGrace;

  /// Quá thời gian này mà chưa tải xong lịch sử thì coi là lỗi (banner có Thử lại).
  final Duration historyTimeout;
  final DateTime Function() _now;
  final RequestKeys _keys;

  late List<ChatTurn> _turns;
  String? _sessionId;
  final List<String> _rejected = [];
  MealType _meal;
  MealBudget? _budget;
  double? _loggedKcal;
  double? _loggedRemaining;
  LoadState _budgetState = LoadState.loading;
  LoadState _historyState = LoadState.loading;
  bool _busy = false;
  bool _slow = false;
  bool _profileMissing = false;
  DateTime? _lockedUntil;
  SuggestedRecipe? _currentRecipe;
  bool _lastWasOutOfScope = false;

  /// Câu hỏi vừa được trả lời về món hiện tại (khung 06/07), để chip gợi câu còn lại.
  ChatIntent? _lastAnswered;
  _Failed? _lastFailed;
  bool _offline = false;

  DateTime? _historyStart;
  bool _userActed = false;
  int _epoch = 0;
  int _budgetGen = 0;
  bool _disposed = false;
  Timer? _slowTimer;
  Timer? _lockTimer;
  Timer? _graceTimer;

  List<ChatTurn> get turns => List.unmodifiable(_turns);
  String? get sessionId => _sessionId;
  List<String> get rejectedIds => List.unmodifiable(_rejected);
  MealType get meal => _meal;
  MealBudget? get budget => _budget;
  double? get loggedKcal => _loggedKcal;
  double? get loggedRemaining => _loggedRemaining;
  LoadState get budgetState => _budgetState;
  LoadState get historyState => _historyState;
  bool get busy => _busy;
  bool get slow => _slow;
  bool get profileMissing => _profileMissing;
  DateTime? get lockedUntil => _lockedUntil;
  SuggestedRecipe? get currentRecipe => _currentRecipe;

  /// Lượt lỗi đang chờ gửi lại là do mất mạng (khung 12: banner "Không có kết nối mạng").
  bool get offline => _offline && _lastFailed != null;

  bool get _locked {
    final until = _lockedUntil;
    return until != null && _now().isBefore(until);
  }

  /// Thời gian khoá còn lại; null khi không khoá.
  Duration? get lockRemaining =>
      _locked ? _lockedUntil!.difference(_now()) : null;

  bool get _inHistoryGrace {
    final start = _historyStart;
    return _historyState == LoadState.loading &&
        start != null &&
        _now().difference(start) < historyGrace;
  }

  bool get canSend => !_busy && !_profileMissing && !_locked && !_inHistoryGrace;

  List<QuickChip> get quickChips {
    if (_lastWasOutOfScope) {
      return const [QuickChip.suggest, QuickChip.soup, QuickChip.protein];
    }
    if (_currentRecipe != null) {
      return switch (_lastAnswered) {
        ChatIntent.howToCook => const [QuickChip.accept, QuickChip.nutrition, QuickChip.swap],
        ChatIntent.nutrition => const [QuickChip.accept, QuickChip.howToCook, QuickChip.swap],
        _ => const [QuickChip.swap, QuickChip.howToCook, QuickChip.nutrition],
      };
    }
    return const [QuickChip.suggest, QuickChip.soup, QuickChip.protein];
  }

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _slowTimer?.cancel();
    _lockTimer?.cancel();
    _graceTimer?.cancel();
    super.dispose();
  }

  // ---- Mở màn ----

  /// Tải lịch sử và ngân sách song song; không gọi `send`.
  Future<void> init() async {
    _historyStart = _now();
    _graceTimer?.cancel();
    _graceTimer = Timer(historyGrace, notifyListeners);
    notifyListeners();
    await Future.wait([_loadHistory(), _loadBudget()]);
  }

  Future<void> retryHistory() async {
    _historyState = LoadState.loading;
    _historyStart = null; // gửi lại không bị khoá ân hạn lần nữa
    notifyListeners();
    await _loadHistory(retrying: true);
  }

  Future<void> _loadHistory({bool retrying = false}) async {
    final requestedMeal = _meal;
    try {
      final r = await history
          .restore(today: isoDate(_now()), meal: requestedMeal)
          .timeout(historyTimeout);
      if (_disposed) return;
      if (_userActed && retrying) {
        // Người dùng tự bấm "Thử lại" sau khi đã chat: hiện phiên cũ phía trên, chỉ để xem
        _prependRestored(r.turns);
      }
      // Lần tải đầu về muộn sau khi người dùng đã gửi tin (hoặc mở trò chuyện mới) thì bỏ.
      if (!_userActed) {
        _turns = r.turns.isEmpty ? [GreetingTurn(_meal)] : List.of(r.turns);
        _sessionId = r.sessionId;
        if (_meal == requestedMeal) {
          _rejected
            ..clear()
            ..addAll(r.rejectedIds);
          _currentRecipe = r.currentRecipe;
        } else {
          // Đã đổi bữa trong lúc tải: giữ lịch sử nhưng thẻ cũ không còn hành động.
          _rejected.clear();
          _currentRecipe = null;
          _deactivateAll();
        }
      }
      _historyState = LoadState.ready;
    } catch (_) {
      if (_disposed) return;
      _historyState = LoadState.failed;
    }
    notifyListeners();
  }

  /// Ghép phiên đã khôi phục lên trên phiên đang chat; giữ phiên, thẻ và rejected hiện tại.
  void _prependRestored(List<ChatTurn> restored) {
    if (restored.isEmpty) return;
    final old = [
      for (final t in restored)
        if (t is AssistantTurn && t.actionable) t.copyWith(actionable: false) else t,
    ];
    final today = isoDate(_now());
    final lastDivider = old.whereType<DateDivider>().lastOrNull;
    _turns = [
      ...old,
      // Phiên cũ có mốc ngày khác thì đánh dấu lại "hôm nay" cho phần đang chat
      if (lastDivider != null && lastDivider.date != today) DateDivider(today),
      for (final t in _turns)
        if (t is! GreetingTurn) t,
    ];
  }

  Future<void> _loadBudget() async {
    final gen = ++_budgetGen;
    final meal = _meal;
    try {
      final b = await repo.mealBudget(meal);
      if (_disposed || gen != _budgetGen) return;
      _budget = b;
      _budgetState = LoadState.ready;
      _profileMissing = false;
    } on ChatProfileMissing {
      if (_disposed || gen != _budgetGen) return;
      _profileMissing = true;
      _budgetState = LoadState.profileMissing;
    } on ChatUnauthorized {
      if (_disposed || gen != _budgetGen) return;
      _budgetState = LoadState.failed;
      await onUnauthorized?.call();
    } catch (_) {
      if (_disposed || gen != _budgetGen) return;
      _budgetState = LoadState.failed;
    }
    notifyListeners();
  }

  /// Sau Hoàn tác: bỏ dải "đã ghi" và tải lại ngân sách bữa.
  Future<void> refreshBudget() {
    _loggedKcal = null;
    _loggedRemaining = null;
    _budgetState = LoadState.loading;
    notifyListeners();
    return _loadBudget();
  }

  // ---- Hành động ----

  Future<void> suggest() async {
    if (!canSend) return;
    await _exec(_baseRequest(), label: QuickChip.suggest.label);
  }

  Future<void> sendText(String text) async {
    final t = text.trim();
    if (!canSend || t.isEmpty || t.length > _maxTextLength) return;
    // Câu đổi món ("doi mon khac di") khi đang có thẻ: xử lý như Đổi món để server
    // không trả lại món đang hiện, vẫn gửi kèm câu đã gõ.
    final cur = _currentRecipe;
    if (cur != null && isSwapRequest(t)) _reject(cur.id);
    await _exec(_baseRequest(message: t), label: t);
  }

  Future<void> swap() async {
    final cur = _currentRecipe;
    if (!canSend || cur == null) return;
    _reject(cur.id);
    await _exec(_baseRequest(), label: QuickChip.swap.label);
  }

  /// Đưa [id] vào cuối rejected (không trùng); quá giới hạn thì bỏ id cũ nhất.
  void _reject(String id) {
    _rejected
      ..remove(id)
      ..add(id);
    while (_rejected.length > _maxRejected) {
      _rejected.removeAt(0);
    }
  }

  Future<void> howToCook() => _answer(ChatIntent.howToCook, QuickChip.howToCook);

  Future<void> nutrition() => _answer(ChatIntent.nutrition, QuickChip.nutrition);

  Future<void> _answer(ChatIntent intent, QuickChip chip) async {
    final cur = _currentRecipe;
    if (!canSend || cur == null) return;
    await _exec(
      ChatRequest(
          sessionId: _sessionId, meal: _meal, intent: intent, recipeId: cur.id),
      label: chip.label,
    );
  }

  Future<AddResult?> accept() async {
    final cur = _currentRecipe;
    if (!canSend || cur == null) return null;
    return _exec(_acceptRequest(cur), label: _acceptLabel);
  }

  ChatRequest _baseRequest({String? message}) => ChatRequest(
        sessionId: _sessionId,
        meal: _meal,
        message: message,
        rejectedIds: List.of(_rejected),
      );

  // Ghi đúng số phần server gợi ý (món vượt calo bữa → 0,5–0,75 phần)
  ChatRequest _acceptRequest(SuggestedRecipe r) => ChatRequest(
        sessionId: _sessionId,
        meal: _meal,
        acceptedRecipeId: r.id,
        servings: r.suggestedServings,
        clientRequestId: _keys.keyFor(LogRequest.recipe(
            refId: r.id,
            servings: r.suggestedServings,
            meal: _meal,
            date: isoDate(_now()))),
      );

  /// Bong bóng user lỗi có được bấm "Gửi lại" không: chỉ bong bóng lỗi mới nhất
  /// (so theo định danh), khi còn request lỗi chờ gửi lại và đang gửi được.
  bool canRetry(UserTurn t) {
    if (_lastFailed == null || !canSend || !t.failed) return false;
    final i = _turns.lastIndexWhere((x) => x is UserTurn && x.failed);
    return i >= 0 && identical(_turns[i], t);
  }

  /// Gửi lại đúng request đã lỗi, không thêm tin user mới.
  Future<AddResult?> retry() async {
    final f = _lastFailed;
    if (f == null || !canSend) return null;
    var req = f.request;
    if (f.rekey && req.acceptedRecipeId != null) {
      req = ChatRequest(
        sessionId: req.sessionId,
        meal: req.meal,
        acceptedRecipeId: req.acceptedRecipeId,
        servings: req.servings,
        clientRequestId: _keys.keyFor(LogRequest.recipe(
            refId: req.acceptedRecipeId!,
            servings: req.servings ?? 1,
            meal: req.meal,
            date: isoDate(_now()))),
      );
    }
    return _exec(req, retrying: true);
  }

  // ---- Bữa / phiên ----

  Future<void> changeMeal(MealType m) async {
    _epoch++;
    _meal = m;
    _rejected.clear();
    _deactivateAll();
    _currentRecipe = null;
    _lastWasOutOfScope = false;
    _lastAnswered = null;
    _loggedKcal = null;
    _loggedRemaining = null;
    _budgetState = LoadState.loading;
    notifyListeners();
    await _loadBudget();
  }

  void newConversation() {
    _resetConversation();
    notifyListeners();
  }

  void _resetConversation() {
    _userActed = true;
    _epoch++;
    _turns = [GreetingTurn(_meal)];
    _sessionId = null;
    _rejected.clear();
    _currentRecipe = null;
    _lastWasOutOfScope = false;
    _lastAnswered = null;
    _lastFailed = null;
    _offline = false;
    _loggedKcal = null;
    _loggedRemaining = null;
  }

  /// Xoá lịch sử trên server; lỗi thì giữ nguyên màn và ném lại.
  Future<void> clearHistory() async {
    await history.deleteAll();
    if (_disposed) return;
    _resetConversation();
    notifyListeners();
  }

  // ---- Lõi gửi ----

  Future<AddResult?> _exec(ChatRequest req, {String? label, bool retrying = false}) async {
    _userActed = true;
    _busy = true;
    _lastFailed = null;
    _offline = false;
    if (retrying) {
      _unmarkFailed();
    } else {
      _turns = [..._turns, UserTurn(label!)];
    }
    _slow = false;
    _slowTimer?.cancel();
    _slowTimer = Timer(slowAfter, () {
      _slow = true;
      notifyListeners();
    });
    notifyListeners();

    final epoch = _epoch;
    final isAccept = req.acceptedRecipeId != null;
    try {
      final reply = await repo.send(req);
      if (_disposed) {
        // Màn đã đóng nhưng server đã ghi món: nhật ký (sống ở gốc app) vẫn phải đổi số,
        // không thì người dùng tưởng chưa ghi và ghi tay thêm lần nữa
        if (reply is LoggedReply) {
          _keys.succeeded();
          try {
            onLogged(reply.item, reply.dayBudget, req.meal, reply.replayed);
          } catch (_) {}
        }
        return null;
      }
      return _onReply(reply, req, stale: epoch != _epoch);
    } on ChatException catch (e) {
      if (_disposed) return null;
      await _onError(e, req, isAccept: isAccept, stale: epoch != _epoch);
      return null;
    } catch (_) {
      // Lỗi lạ của request cũ cũng bỏ qua như lỗi mạng của request cũ
      if (_disposed || epoch != _epoch) return null;
      _markFailed(req);
      return null;
    } finally {
      _slowTimer?.cancel();
      _slow = false;
      _busy = false;
      notifyListeners();
    }
  }

  AddResult? _onReply(ChatReply reply, ChatRequest req, {required bool stale}) {
    // Phiên/bữa đã đổi trong lúc chờ: chỉ giữ lại kết quả ghi nhật ký (server đã ghi).
    if (stale && reply is! LoggedReply) return null;
    if (!stale) {
      _sessionId = reply.sessionId ?? _sessionId;
      _lastWasOutOfScope = reply is OutOfScopeReply;
      _lastAnswered = reply is AnsweredReply ? reply.intent : null;
    }
    switch (reply) {
      case RecommendReply():
        _deactivateAll();
        if (reply.budget != null) {
          _budget = reply.budget;
          _budgetState = LoadState.ready;
        }
        if (reply.recipes.isNotEmpty) {
          _currentRecipe = reply.recipes.first;
          onFavorites({for (final r in reply.recipes) r.id: r.isFavorite});
        } else {
          _currentRecipe = null;
        }
        _turns = [
          ..._turns,
          AssistantTurn.fromReply(reply, actionable: reply.recipes.isNotEmpty)
        ];
        return null;
      case AnsweredReply():
        _turns = [..._turns, AssistantTurn.fromReply(reply, actionable: false)];
        return null;
      case OutOfScopeReply():
        _deactivateAll();
        _currentRecipe = null;
        _turns = [..._turns, AssistantTurn.fromReply(reply, actionable: false)];
        return null;
      case LoggedReply():
        // Request cũ (đã đổi bữa / phiên): dải "đã ghi" thuộc bữa đang chọn nên không
        // đổi, thẻ hiện tại (nếu có) cũng giữ nguyên; nhật ký vẫn được cập nhật.
        if (!stale) {
          _deactivateAll();
          _currentRecipe = null;
          _loggedKcal = reply.item.macros.kcal;
          _loggedRemaining = reply.dayBudget.remaining.kcal;
        }
        _turns = [..._turns, AssistantTurn.fromReply(reply, actionable: false)];
        _keys.succeeded();
        // Server đã ghi: lỗi cập nhật nhật ký trên máy không được biến thành
        // "Gửi lại" (khoá đã đổi, gửi lại sẽ ghi thêm một món)
        try {
          return onLogged(reply.item, reply.dayBudget, req.meal, reply.replayed);
        } catch (_) {
          return null;
        }
    }
  }

  Future<void> _onError(ChatException e, ChatRequest req,
      {required bool isAccept, required bool stale}) async {
    // Lỗi của request cũ (đã đổi bữa / phiên): chỉ xử lý khoá, thiếu hồ sơ, đăng nhập.
    if (stale &&
        e is! ChatRateLimited &&
        e is! ChatProfileMissing &&
        e is! ChatUnauthorized) {
      return;
    }
    switch (e) {
      case ChatOffline():
        if (isAccept) _keys.markNetworkError();
        _markFailed(req);
        _offline = true;
      case ChatFailed():
        final conflict = e.code == 'IDEMPOTENCY_CONFLICT';
        if (conflict && isAccept) _keys.reset();
        _markFailed(req, rekey: conflict && isAccept);
      case ChatInvalid():
        // Request sai thì gửi lại y nguyên vẫn sai: đánh dấu lỗi, không cho Gửi lại
        _markFailed(req);
        _lastFailed = null;
      case ChatRateLimited(:final retryAfter):
        _lockedUntil = _now().add(retryAfter);
        _lockTimer?.cancel();
        _lockTimer = Timer(retryAfter, notifyListeners);
      case ChatProfileMissing():
        _profileMissing = true;
        _budgetState = LoadState.profileMissing;
      case ChatRecipeNotFound():
        _currentRecipe = null;
        _deactivateAll();
        _turns = [
          ..._turns,
          const AssistantTurn(
              kind: AssistantKind.notice, message: _notFoundMessage),
        ];
      case ChatUnauthorized():
        await onUnauthorized?.call();
    }
  }

  void _markFailed(ChatRequest req, {bool rekey = false}) {
    _lastFailed = _Failed(req, rekey: rekey);
    final i = _turns.lastIndexWhere((t) => t is UserTurn);
    if (i >= 0) {
      final u = _turns[i] as UserTurn;
      _turns = List.of(_turns)..[i] = UserTurn(u.text, failed: true);
    }
  }

  void _unmarkFailed() {
    final i = _turns.lastIndexWhere((t) => t is UserTurn && t.failed);
    if (i >= 0) {
      final u = _turns[i] as UserTurn;
      _turns = List.of(_turns)..[i] = UserTurn(u.text);
    }
  }

  void _deactivateAll() {
    _turns = [
      for (final t in _turns)
        if (t is AssistantTurn && t.actionable) t.copyWith(actionable: false) else t,
    ];
  }
}
