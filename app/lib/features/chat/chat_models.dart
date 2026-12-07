// Model bất biến cho màn Chat AI: yêu cầu, phản hồi /recommend-ai và các lượt hội thoại.
// Mọi con số lấy từ JSON (DB/engine tính), app không tự tính.
import 'package:flutter/foundation.dart';

import '../../core/meal_time.dart';
import '../meal_logs/meal_log_models.dart';
import '../recipes/recipe.dart';

// Đọc số khoan dung: num/chuỗi số -> double; thiếu/hỏng/không hữu hạn -> null.
double? _numOrNull(Object? v) {
  final d = v is num
      ? v.toDouble()
      : v is String
          ? double.tryParse(v.trim())
          : null;
  return d != null && d.isFinite ? d : null;
}

double _num(Object? v) => _numOrNull(v) ?? 0;

int _int(Object? v) => _numOrNull(v)?.toInt() ?? 0;

String? _str(Object? v) => v is String ? v : null;

List<String> _strList(Object? v) =>
    v is List ? [for (final e in v) if (e is String) e] : const [];

enum ChatIntent {
  recommend('recommend'),
  howToCook('how_to_cook'),
  nutrition('nutrition');

  const ChatIntent(this.apiValue);

  final String apiValue;
}

enum BudgetStatus {
  ok,
  low,
  capped,
  goalReached;

  /// Giá trị lạ hoặc null -> ok.
  static BudgetStatus parse(Object? v) => switch (v) {
        'low' => BudgetStatus.low,
        'capped' => BudgetStatus.capped,
        'goal_reached' => BudgetStatus.goalReached,
        _ => BudgetStatus.ok,
      };
}

/// Yêu cầu gửi tới /recommend-ai; so sánh theo nội dung để `retry` nhận ra.
@immutable
class ChatRequest {
  const ChatRequest({
    this.sessionId,
    required this.meal,
    this.intent,
    this.recipeId,
    this.message,
    this.rejectedIds = const [],
    this.acceptedRecipeId,
    this.servings,
    this.clientRequestId,
  });

  final String? sessionId;
  final MealType meal;
  final ChatIntent? intent;
  final String? recipeId;
  final String? message;
  final List<String> rejectedIds;
  final String? acceptedRecipeId;
  final double? servings;
  final String? clientRequestId;

  Map<String, Object> toBody() => {
        'session_id': ?sessionId,
        'meal_type': meal.apiValue,
        'intent': ?intent?.apiValue,
        'recipe_id': ?recipeId,
        'message': ?message,
        if (rejectedIds.isNotEmpty) 'rejected_recipe_ids': rejectedIds,
        'accepted_recipe_id': ?acceptedRecipeId,
        'servings': ?servings,
        'client_request_id': ?clientRequestId,
      };

  @override
  bool operator ==(Object other) =>
      other is ChatRequest &&
      other.sessionId == sessionId &&
      other.meal == meal &&
      other.intent == intent &&
      other.recipeId == recipeId &&
      other.message == message &&
      listEquals(other.rejectedIds, rejectedIds) &&
      other.acceptedRecipeId == acceptedRecipeId &&
      other.servings == servings &&
      other.clientRequestId == clientRequestId;

  @override
  int get hashCode => Object.hash(sessionId, meal, intent, recipeId, message,
      Object.hashAll(rejectedIds), acceptedRecipeId, servings, clientRequestId);
}

/// Ngân sách của bữa đang chat (khối `budget` trong phản hồi gợi ý).
@immutable
class MealBudget {
  const MealBudget({
    required this.meal,
    required this.status,
    this.targetKcal,
    required this.baseKcal,
    required this.remainingKcal,
    required this.dailyKcal,
  });

  /// Không phải Map -> null. Thiếu `meal_type` thì dùng [fallbackMeal].
  static MealBudget? fromJson(Object? j, {required MealType fallbackMeal}) {
    if (j is! Map) return null;
    MealType meal = fallbackMeal;
    for (final m in MealType.values) {
      if (m.apiValue == j['meal_type']) meal = m;
    }
    return MealBudget(
      meal: meal,
      status: BudgetStatus.parse(j['status']),
      targetKcal: _numOrNull(j['target_kcal']),
      baseKcal: _num(j['base_kcal']),
      remainingKcal: _num(j['remaining_kcal']),
      dailyKcal: _num(j['daily_kcal']),
    );
  }

  final MealType meal;
  final BudgetStatus status;
  final double? targetKcal;
  final double baseKcal;
  final double remainingKcal;
  final double dailyKcal;
}

/// Một món trong thẻ gợi ý.
@immutable
class SuggestedRecipe {
  const SuggestedRecipe({
    required this.id,
    required this.title,
    this.imageUrl,
    required this.servings,
    required this.prepMinutes,
    required this.cookMinutes,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.matchReason,
    this.isFavorite = false,
    this.decisionProbability,
    this.suggestedServings = 1,
  });

  /// Thẻ khôi phục từ catalog: không có lý do gợi ý, chưa biết yêu thích.
  factory SuggestedRecipe.fromRecipe(Recipe r) => SuggestedRecipe(
        id: r.id,
        title: r.title,
        imageUrl: r.imageUrl,
        servings: r.servings,
        prepMinutes: r.prepMinutes,
        cookMinutes: r.cookMinutes,
        kcal: r.kcal,
        proteinG: r.proteinG,
        carbsG: r.carbsG,
        fatG: r.fatG,
      );

  /// Không phải Map hoặc thiếu id/title -> null.
  static SuggestedRecipe? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = _str(j['id']);
    final title = _str(j['title']);
    if (id == null || title == null) return null;
    return SuggestedRecipe(
      id: id,
      title: title,
      imageUrl: _str(j['image_url']),
      servings: _int(j['servings']),
      prepMinutes: _int(j['prep_time_minutes']),
      cookMinutes: _int(j['cook_time_minutes']),
      kcal: _num(j['calories_per_serving']),
      proteinG: _num(j['protein_g_per_serving']),
      carbsG: _num(j['carbs_g_per_serving']),
      fatG: _num(j['fat_g_per_serving']),
      matchReason: _str(j['match_reason']),
      isFavorite: j['is_favorite'] == true,
      decisionProbability: _numOrNull(j['decision_probability']),
      // Server gợi ý ăn bớt phần khi món vượt calo bữa (0,5–1); thiếu hoặc lạ → 1 phần
      suggestedServings: switch (_numOrNull(j['suggested_servings'])) {
        final s? when s >= 0.25 && s <= 1 => s,
        _ => 1,
      },
    );
  }

  final String id;
  final String title;
  final String? imageUrl;
  final int servings;
  final int prepMinutes;
  final int cookMinutes;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final String? matchReason;
  final bool isFavorite;
  final double? decisionProbability;
  final double suggestedServings;

  int get totalMinutes => prepMinutes + cookMinutes;
}

/// Thông tin món trong câu trả lời "cách nấu" / "dinh dưỡng".
@immutable
class ChatRecipeInfo {
  const ChatRecipeInfo({
    required this.id,
    required this.title,
    required this.servings,
    required this.prepMinutes,
    required this.cookMinutes,
    required this.ingredients,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.fiberG,
    required this.sodiumMg,
    required this.allergens,
  });

  /// Thẻ khôi phục: tên dị ứng theo `allergenIds`, bỏ id không có trong [all].
  factory ChatRecipeInfo.fromRecipe(Recipe r, List<Allergen> all) {
    final names = {for (final a in all) a.id: a.nameVi};
    return ChatRecipeInfo(
      id: r.id,
      title: r.title,
      servings: r.servings,
      prepMinutes: r.prepMinutes,
      cookMinutes: r.cookMinutes,
      ingredients: const [],
      kcal: r.kcal,
      proteinG: r.proteinG,
      carbsG: r.carbsG,
      fatG: r.fatG,
      fiberG: r.fiberG,
      sodiumMg: r.sodiumMg,
      allergens: [
        for (final id in r.allergenIds)
          if (names[id] != null) names[id]!,
      ],
    );
  }

  static ChatRecipeInfo? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = _str(j['id']);
    final title = _str(j['title']);
    if (id == null || title == null) return null;
    return ChatRecipeInfo(
      id: id,
      title: title,
      servings: _int(j['servings']),
      prepMinutes: _int(j['prep_time_minutes']),
      cookMinutes: _int(j['cook_time_minutes']),
      ingredients: _strList(j['ingredients']),
      kcal: _num(j['calories_per_serving']),
      proteinG: _num(j['protein_g_per_serving']),
      carbsG: _num(j['carbs_g_per_serving']),
      fatG: _num(j['fat_g_per_serving']),
      fiberG: _num(j['fiber_g_per_serving']),
      sodiumMg: _num(j['sodium_mg_per_serving']),
      allergens: _strList(j['allergens']),
    );
  }

  final String id;
  final String title;
  final int servings;
  final int prepMinutes;
  final int cookMinutes;
  final List<String> ingredients;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final double sodiumMg;
  final List<String> allergens;
}

/// Phản hồi của /recommend-ai, đã phân loại.
sealed class ChatReply {
  const ChatReply({this.sessionId, required this.message, this.fallback = false});

  /// Thân không phải object -> FormatException.
  /// Thứ tự chọn lớp: logged -> out_of_scope -> how_to_cook/nutrition -> recommend.
  static ChatReply fromJson(Object? j, {required MealType meal}) {
    if (j is! Map) {
      throw const FormatException('Phản hồi chat không phải object');
    }
    final sessionId = _str(j['session_id']);
    final message = _str(j['message']) ?? '';
    final fallback = j['fallback'] == true;
    final intent = j['intent'];

    if (j['status'] == 'logged' || j.containsKey('logged')) {
      final logged = j['logged'];
      if (logged is! Map) {
        throw const FormatException('Thiếu `logged` trong phản hồi ghi bữa');
      }
      return LoggedReply(
        sessionId: sessionId,
        message: message,
        fallback: fallback,
        item: MealLogItem.fromJson(Map<String, dynamic>.from(logged)),
        dayBudget: Budget.fromJson(j['budget']),
        replayed: j['replayed'] == true,
      );
    }
    if (intent == 'out_of_scope') {
      return OutOfScopeReply(
          sessionId: sessionId, message: message, fallback: fallback);
    }
    if (intent == 'how_to_cook' || intent == 'nutrition') {
      return AnsweredReply(
        sessionId: sessionId,
        message: message,
        fallback: fallback,
        intent: intent == 'nutrition' ? ChatIntent.nutrition : ChatIntent.howToCook,
        recipe: ChatRecipeInfo.fromJson(j['recipe']),
      );
    }
    final raw = j['suggested_recipes'];
    return RecommendReply(
      sessionId: sessionId,
      message: message,
      fallback: fallback,
      recipes: [
        if (raw is List)
          for (final e in raw) ?SuggestedRecipe.fromJson(e),
      ],
      budget: MealBudget.fromJson(j['budget'], fallbackMeal: meal),
      status: BudgetStatus.parse(j['status']),
      decisionMode: _str(j['decision_mode']),
    );
  }

  final String? sessionId;
  final String message;
  final bool fallback;
}

class RecommendReply extends ChatReply {
  const RecommendReply({
    super.sessionId,
    required super.message,
    super.fallback,
    required this.recipes,
    this.budget,
    required this.status,
    this.decisionMode,
  });

  final List<SuggestedRecipe> recipes;
  final MealBudget? budget;
  final BudgetStatus status;
  final String? decisionMode;

  bool get isGoalReached => status == BudgetStatus.goalReached;
}

class AnsweredReply extends ChatReply {
  const AnsweredReply({
    super.sessionId,
    required super.message,
    super.fallback,
    required this.intent,
    this.recipe,
  });

  final ChatIntent intent;
  final ChatRecipeInfo? recipe;
}

class OutOfScopeReply extends ChatReply {
  const OutOfScopeReply({super.sessionId, required super.message, super.fallback});
}

class LoggedReply extends ChatReply {
  const LoggedReply({
    super.sessionId,
    required super.message,
    super.fallback,
    required this.item,
    required this.dayBudget,
    this.replayed = false,
  });

  final MealLogItem item;
  final Budget dayBudget;
  final bool replayed;
}

/// Một ô trong dãy thẻ món của lượt trợ lý.
sealed class CardSlot {
  const CardSlot();
}

class CardRecipe extends CardSlot {
  const CardRecipe(this.r);

  final SuggestedRecipe r;
}

/// Món không còn trên Elytra.
class CardGone extends CardSlot {
  const CardGone(this.id);

  final String id;
}

/// Tải món thất bại (có thể thử lại).
class CardFailed extends CardSlot {
  const CardFailed(this.id);

  final String id;
}

enum AssistantKind {
  recommend,
  goalReached,
  empty,
  howToCook,
  nutrition,
  outOfScope,
  logged,

  /// Bubble tĩnh do app tạo ("Món này không còn trên Elytra...").
  notice,
}

/// Một lượt trong khung chat.
sealed class ChatTurn {
  const ChatTurn();
}

class GreetingTurn extends ChatTurn {
  const GreetingTurn(this.meal);

  final MealType meal;
}

class UserTurn extends ChatTurn {
  const UserTurn(this.text, {this.failed = false});

  final String text;
  final bool failed;
}

class DateDivider extends ChatTurn {
  const DateDivider(this.date);

  final String date;
}

class AssistantTurn extends ChatTurn {
  const AssistantTurn({
    required this.kind,
    required this.message,
    this.fallback = false,
    this.cards = const [],
    this.info,
    this.recipeId,
    this.actionable = false,
    this.restored = false,
    this.at,
  });

  factory AssistantTurn.fromReply(ChatReply r, {required bool actionable}) =>
      switch (r) {
        RecommendReply() => AssistantTurn(
            kind: r.recipes.isNotEmpty
                ? AssistantKind.recommend
                : r.isGoalReached
                    ? AssistantKind.goalReached
                    : AssistantKind.empty,
            message: r.message,
            fallback: r.fallback,
            cards: [for (final s in r.recipes) CardRecipe(s)],
            recipeId: r.recipes.isNotEmpty ? r.recipes.first.id : null,
            actionable: actionable,
          ),
        AnsweredReply() => AssistantTurn(
            kind: r.intent == ChatIntent.nutrition
                ? AssistantKind.nutrition
                : AssistantKind.howToCook,
            message: r.message,
            fallback: r.fallback,
            info: r.recipe,
            recipeId: r.recipe?.id,
            actionable: actionable,
          ),
        OutOfScopeReply() => AssistantTurn(
            kind: AssistantKind.outOfScope,
            message: r.message,
            fallback: r.fallback,
            actionable: actionable,
          ),
        LoggedReply() => AssistantTurn(
            kind: AssistantKind.logged,
            message: r.message,
            fallback: r.fallback,
            recipeId: r.item.recipeId,
            actionable: actionable,
          ),
      };

  final AssistantKind kind;
  final String message;
  final bool fallback;

  /// Thẻ đầu là món chính.
  final List<CardSlot> cards;
  final ChatRecipeInfo? info;
  final String? recipeId;
  final bool actionable;
  final bool restored;
  final DateTime? at;

  AssistantTurn copyWith({bool? actionable}) => AssistantTurn(
        kind: kind,
        message: message,
        fallback: fallback,
        cards: cards,
        info: info,
        recipeId: recipeId,
        actionable: actionable ?? this.actionable,
        restored: restored,
        at: at,
      );
}

/// Trạng thái khôi phục từ lịch sử; `turns` rỗng thì controller tự thêm GreetingTurn.
class RestoredChat {
  const RestoredChat({
    required this.turns,
    this.sessionId,
    this.rejectedIds = const [],
    this.currentRecipe,
  });

  static const empty = RestoredChat(turns: []);

  final List<ChatTurn> turns;
  final String? sessionId;
  final List<String> rejectedIds;
  final SuggestedRecipe? currentRecipe;
}
