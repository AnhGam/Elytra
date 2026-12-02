// Đọc / xoá lịch sử chat từ chat_sessions, chat_messages và khôi phục khung chat.
import '../../core/meal_time.dart';
import '../../main.dart';
import '../recipes/recipe.dart';
import '../recipes/recipe_lookup.dart';
import 'chat_controller.dart';
import 'chat_history_rebuild.dart';
import 'chat_models.dart';

class ChatSessionRow {
  const ChatSessionRow({required this.id, this.updatedAt});

  final String id;
  final DateTime? updatedAt;
}

abstract class ChatHistoryRepository {
  Future<ChatSessionRow?> latestSession();

  /// Tối đa [limit] tin mới nhất, xếp theo thời gian tăng dần.
  Future<List<Map<String, dynamic>>> recentMessages(String sessionId, {int limit = 60});

  Future<void> deleteAll();
}

class SupabaseChatHistoryRepository implements ChatHistoryRepository {
  @override
  Future<ChatSessionRow?> latestSession() async {
    final row = await supabase
        .from('chat_sessions')
        .select('id, updated_at')
        .order('updated_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (row == null) return null;
    final id = row['id'];
    if (id is! String) return null;
    final u = row['updated_at'];
    return ChatSessionRow(id: id, updatedAt: u is String ? DateTime.tryParse(u) : null);
  }

  @override
  Future<List<Map<String, dynamic>>> recentMessages(String sessionId, {int limit = 60}) async {
    final rows = await supabase
        .from('chat_messages')
        .select()
        .eq('session_id', sessionId)
        .order('created_at', ascending: false)
        .limit(limit);
    return [for (final r in rows) Map<String, dynamic>.from(r)].reversed.toList();
  }

  @override
  Future<void> deleteAll() async {
    // Tin nhắn tự xoá theo phiên.
    await supabase
        .from('chat_sessions')
        .delete()
        .eq('user_id', supabase.auth.currentUser!.id);
  }
}

/// Khôi phục phiên mới nhất: một lần tra món rồi dựng lại các lượt.
class ChatHistoryLoader implements ChatHistorySource {
  /// Truyền `resolve: lookup.resolve` (hàm thay vì lớp để test không cần dựng RecipeLookup).
  ChatHistoryLoader({required this.repo, required this.resolve, required this.allergens});

  final ChatHistoryRepository repo;
  final Future<Map<String, LookupResult>> Function(Iterable<String> ids) resolve;

  /// Danh sách dị ứng của catalog (đọc sau `resolve`, lúc catalog đã tải). Bắt buộc: thiếu thì thẻ dinh dưỡng mất tên dị ứng.
  final List<Allergen> Function() allergens;

  @override
  Future<RestoredChat> restore({required String today, required MealType meal}) async {
    final session = await repo.latestSession();
    if (session == null) return RestoredChat.empty;
    final rows = await repo.recentMessages(session.id);
    final recipes = await resolve(recipeIdsIn(rows));
    return rebuildChat(
      rows,
      recipes,
      sessionId: session.id,
      today: today,
      meal: meal,
      allergens: allergens(),
    );
  }

  @override
  Future<void> deleteAll() => repo.deleteAll();
}
