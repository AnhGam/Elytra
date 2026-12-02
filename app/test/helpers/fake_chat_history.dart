import 'dart:async';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/features/chat/chat_controller.dart';
import 'package:elytra/features/chat/chat_models.dart';

/// Bản giả của [ChatHistorySource] cho test.
class FakeChatHistory implements ChatHistorySource {
  RestoredChat result = RestoredChat.empty;

  /// Nếu đặt, `restore` ném lỗi này.
  Object? error;

  /// Nếu đặt, `restore` chờ gate hoàn tất.
  Completer<void>? gate;

  int deleteCalls = 0;
  Object? deleteError;

  @override
  Future<RestoredChat> restore({required String today, required MealType meal}) async {
    final g = gate;
    if (g != null) await g.future;
    final e = error;
    if (e != null) throw e;
    return result;
  }

  @override
  Future<void> deleteAll() async {
    deleteCalls++;
    final e = deleteError;
    if (e != null) throw e;
  }
}
