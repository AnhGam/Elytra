import 'dart:async';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/chat/chat_repository.dart';

/// Bản giả của [ChatRepository] cho test: hàng đợi phản hồi, đếm lượt gọi.
class FakeChatRepository implements ChatRepository {
  final List<ChatRequest> sent = [];
  int budgetCalls = 0;

  /// Hàng đợi: [ChatReply] thì trả, [ChatException] thì ném.
  final List<Object> replies = [];
  MealBudget? budget;
  ChatException? budgetError;

  /// Nếu đặt, `send` chờ gate hoàn tất trước khi lấy phần tử hàng đợi.
  Completer<void>? gate;

  @override
  Future<ChatReply> send(ChatRequest r) async {
    sent.add(r);
    final g = gate;
    if (g != null) await g.future;
    if (replies.isEmpty) {
      throw StateError('FakeChatRepository: hàng đợi replies rỗng');
    }
    final next = replies.removeAt(0);
    if (next is ChatException) throw next;
    return next as ChatReply;
  }

  @override
  Future<MealBudget> mealBudget(MealType m) async {
    budgetCalls++;
    final e = budgetError;
    if (e != null) throw e;
    final b = budget;
    if (b == null) throw StateError('FakeChatRepository: chưa đặt budget');
    return b;
  }
}
