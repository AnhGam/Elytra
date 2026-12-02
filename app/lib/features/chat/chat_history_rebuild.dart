// Dựng lại khung chat từ các dòng chat_messages (logic thuần, theo spec §5.4).
import '../../core/meal_time.dart';
import '../recipes/recipe.dart';
import '../recipes/recipe_lookup.dart';
import 'chat_models.dart';

/// Thẻ khôi phục chỉ dựng tối đa 4 món đầu của mỗi lượt gợi ý.
const kRestoredCards = 4;

const _vnOffset = Duration(hours: 7);

/// Một dòng đã kiểm tra hợp lệ.
class _Msg {
  _Msg({
    required this.isUser,
    required this.content,
    required this.meta,
    required this.row,
    required this.vnTime,
  });

  final bool isUser;
  final String content;
  final Map<String, dynamic> meta;
  final Map<String, dynamic> row;

  /// Giờ VN (created_at UTC + 7 h).
  final DateTime vnTime;

  String get date => isoDate(vnTime);
  String? get intent => meta['intent'] is String ? meta['intent'] as String : null;
  String? get recipeId => meta['recipe_id'] is String ? meta['recipe_id'] as String : null;
  bool get logged => meta['logged_item_id'] != null;

  List<String> get ids {
    final v = row['suggested_recipe_ids'];
    return v is List ? [for (final e in v) if (e is String) e] : const [];
  }
}

_Msg? _parse(Object? raw) {
  if (raw is! Map) return null;
  final role = raw['role'];
  if (role != 'user' && role != 'assistant') return null;
  final content = raw['content'];
  if (content is! String) return null;
  final at = raw['created_at'];
  final t = at is String ? DateTime.tryParse(at) : null;
  if (t == null) return null;
  final metaRaw = raw['metadata'];
  // metadata null hoặc không phải object: bỏ tin (spec §5.4), kể cả tin user
  if (metaRaw is! Map) return null;
  final meta = Map<String, dynamic>.from(metaRaw);
  return _Msg(
    isUser: role == 'user',
    content: content,
    meta: meta,
    row: Map<String, dynamic>.from(raw),
    vnTime: t.toUtc().add(_vnOffset),
  );
}

List<_Msg> _parseAll(List<Map<String, dynamic>> rows) =>
    [for (final r in rows) ?_parse(r)];

/// Id món cần tra: 4 id đầu của mỗi lượt gợi ý và `recipe_id` của nutrition/how_to_cook.
Set<String> recipeIdsIn(List<Map<String, dynamic>> rows) {
  final out = <String>{};
  for (final m in _parseAll(rows)) {
    if (m.isUser) continue;
    switch (m.intent) {
      case 'recommend':
        out.addAll(m.ids.take(kRestoredCards));
      case 'nutrition' || 'how_to_cook':
        final id = m.recipeId;
        if (id != null) out.add(id);
    }
  }
  return out;
}

String _userLabel(_Msg m) {
  if (m.content.isNotEmpty) return m.content;
  return switch (m.intent) {
    'recommend' => 'Gợi ý món',
    'how_to_cook' => 'Nấu thế nào?',
    'nutrition' => 'Dinh dưỡng',
    'accept' => 'Ăn món này',
    _ => '',
  };
}

AssistantKind? _kind(_Msg m) {
  if (m.logged) return AssistantKind.logged;
  if (m.meta['budget_status'] == 'goal_reached') return AssistantKind.goalReached;
  return switch (m.intent) {
    'recommend' => m.ids.isNotEmpty ? AssistantKind.recommend : AssistantKind.empty,
    'how_to_cook' => AssistantKind.howToCook,
    'nutrition' => AssistantKind.nutrition,
    'out_of_scope' => AssistantKind.outOfScope,
    _ => null,
  };
}

CardSlot _card(String id, Map<String, LookupResult> recipes) =>
    switch (recipes[id]) {
      LookupFound(:final recipe) => CardRecipe(SuggestedRecipe.fromRecipe(recipe)),
      LookupGone() => CardGone(id),
      _ => CardFailed(id),
    };

RestoredChat rebuildChat(
  List<Map<String, dynamic>> rows,
  Map<String, LookupResult> recipes, {
  required String sessionId,
  required String today,
  required MealType meal,
  required List<Allergen> allergens,
}) {
  final msgs = _parseAll(rows);

  bool mealMatches(_Msg m) {
    final mt = m.meta['meal_type'];
    return mt is! String || mt == meal.apiValue;
  }

  // Lượt gợi ý mới nhất (mọi tin assistant recommend, kể cả đã đạt mục tiêu / rỗng).
  var latestRec = -1;
  for (var i = 0; i < msgs.length; i++) {
    if (!msgs[i].isUser && !msgs[i].logged && msgs[i].intent == 'recommend') latestRec = i;
  }
  // Sau lượt đó đã ghi món hoặc có lượt ngoài phạm vi thì thẻ mất hành động, như
  // lúc chat trực tiếp.
  var closedAfter = false;
  if (latestRec >= 0) {
    for (var i = latestRec + 1; i < msgs.length; i++) {
      final m = msgs[i];
      if (m.isUser) continue;
      if (m.logged || _kind(m) == AssistantKind.outOfScope) closedAfter = true;
    }
  }
  final actionableIndex = latestRec >= 0 &&
          msgs[latestRec].date == today &&
          mealMatches(msgs[latestRec]) &&
          !closedAfter
      ? latestRec
      : -1;

  final turns = <ChatTurn>[];
  SuggestedRecipe? current;
  var prevDate = today;
  for (var i = 0; i < msgs.length; i++) {
    final m = msgs[i];
    final AssistantKind? kind = m.isUser ? null : _kind(m);
    if (!m.isUser && kind == null) continue; // tin trợ lý không nhận ra: bỏ qua
    if (m.date != prevDate) {
      turns.add(DateDivider(m.date));
      prevDate = m.date;
    }
    if (m.isUser) {
      turns.add(UserTurn(_userLabel(m)));
      continue;
    }
    final isRec = kind == AssistantKind.recommend;
    final cards = isRec
        ? [for (final id in m.ids.take(kRestoredCards)) _card(id, recipes)]
        : const <CardSlot>[];
    // Chỉ hành động được khi món đầu còn tra được (không gỡ / lỗi).
    final actionable = i == actionableIndex && isRec && cards.isNotEmpty && cards.first is CardRecipe;
    if (actionable) {
      current = (cards.first as CardRecipe).r;
    }
    ChatRecipeInfo? info;
    if (kind == AssistantKind.nutrition && m.recipeId != null) {
      final r = recipes[m.recipeId];
      if (r is LookupFound) info = ChatRecipeInfo.fromRecipe(r.recipe, allergens);
    }
    turns.add(AssistantTurn(
      kind: kind!,
      message: m.content,
      fallback: m.meta['fallback'] == true,
      cards: cards,
      info: info,
      recipeId: isRec ? m.ids.first : m.recipeId,
      actionable: actionable,
      restored: true,
      at: m.vnTime,
    ));
  }

  // rejectedIds: tin user recommend gần nhất, chỉ khi hôm nay và lượt đi kèm cùng bữa.
  var rejected = const <String>[];
  var lastUserRec = -1;
  for (var i = 0; i < msgs.length; i++) {
    if (msgs[i].isUser && msgs[i].intent == 'recommend') lastUserRec = i;
  }
  if (lastUserRec >= 0 && msgs[lastUserRec].date == today) {
    var paired = true;
    for (var i = lastUserRec + 1; i < msgs.length; i++) {
      // Chỉ ghép với tin trợ lý được dựng thành lượt (bỏ dòng không nhận ra)
      if (!msgs[i].isUser && _kind(msgs[i]) != null) {
        paired = mealMatches(msgs[i]);
        break;
      }
    }
    final v = msgs[lastUserRec].row['rejected_recipe_ids'];
    if (paired && v is List) rejected = [for (final e in v) if (e is String) e];
  }

  return RestoredChat(
    turns: turns,
    sessionId: sessionId,
    rejectedIds: rejected,
    currentRecipe: current,
  );
}
