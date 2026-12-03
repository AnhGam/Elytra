import 'dart:async';

import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/admin/admin_repository.dart';

/// Bản giả của [AdminRepository] dùng trong test.
class FakeAdminRepository implements AdminRepository {
  bool isAdminValue = true;
  List<Map<String, dynamic>> pendingRows = [];
  Map<String, ReviewDetail> details = {};
  AiReview? aiResult;
  List<AdminIngredient> ingredientRows = [];
  List<IngredientCategory> categoriesList = [];
  DeleteOutcome deleteOutcome = DeleteOutcome.deleted;

  /// Lỗi ném một lần theo tên hàm (`isAdmin`, `pending`, `review`, ...).
  final Map<String, Object> failOnce = {};

  final List<(String, bool, String, String?)> reviewCalls = [];

  /// Id món đã gọi `aiReview`, theo thứ tự.
  final List<String> aiCalls = [];

  /// Trang đã gọi `pending`, theo thứ tự.
  final List<int> pendingPages = [];

  /// Nếu đặt, `aiReview` chờ đến khi gate hoàn tất.
  Completer<void>? aiGate;

  void _fail(String op) {
    final err = failOnce.remove(op);
    if (err != null) throw err;
  }

  @override
  Future<bool> isAdmin() async {
    _fail('isAdmin');
    return isAdminValue;
  }

  @override
  Future<PendingPage> pending({required int page, int pageSize = 20}) async {
    pendingPages.add(page);
    _fail('pending');
    // Cắt theo trang như server; total_count lấy từ dòng (giữ nguyên nếu dòng có sẵn)
    final start = (page - 1) * pageSize;
    if (start >= pendingRows.length) return PendingPage(items: const [], totalCount: pendingRows.length);
    final end = (start + pageSize).clamp(0, pendingRows.length);
    return PendingPage.fromRows(pendingRows.sublist(start, end));
  }

  @override
  Future<ReviewDetail> reviewDetail(String id) async {
    _fail('reviewDetail');
    final d = details[id];
    if (d == null) throw StateError('no detail $id');
    return d;
  }

  @override
  Future<void> review({
    required String id,
    required bool approve,
    required String submittedAtRaw,
    String? reason,
  }) async {
    reviewCalls.add((id, approve, submittedAtRaw, reason));
    _fail('review');
  }

  @override
  Future<AiReview?> aiReview(String recipeId) async {
    aiCalls.add(recipeId);
    final g = aiGate;
    if (g != null) await g.future;
    _fail('aiReview');
    return aiResult;
  }

  @override
  Future<List<AdminIngredient>> ingredients() async {
    _fail('ingredients');
    return List.of(ingredientRows);
  }

  @override
  Future<List<IngredientCategory>> categories() async {
    _fail('categories');
    return List.of(categoriesList);
  }

  @override
  Future<({String id, String code})> saveIngredient(IngredientForm f) async {
    _fail('saveIngredient');
    return (id: f.id ?? 'new', code: 'A00001');
  }

  @override
  Future<void> setActive(String id, bool active) async {
    _fail('setActive');
  }

  @override
  Future<DeleteOutcome> deleteIngredient(String id) async {
    _fail('deleteIngredient');
    return deleteOutcome;
  }
}
