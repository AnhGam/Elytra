// Trạng thái form đóng góp / sửa công thức 3 bước (spec §6.2).
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'community_errors.dart';
import 'community_models.dart';
import 'community_repository.dart';
import 'draft_builder.dart';
import 'draft_rules.dart';
import 'image_rules.dart';
import 'my_recipes_store.dart';

/// Ảnh vừa chọn từ máy ảnh / thư viện.
class PickedImage {
  const PickedImage({required this.name, required this.bytes, this.mimeType});

  final String name;
  final Uint8List bytes;
  final String? mimeType;
}

enum SubmitPhase { editing, loading, loadFailed, uploading, submitting, checking, done }

/// Câu báo khi chưa chắc món đã gửi được.
/// Lỗi tải ảnh lên (khác lỗi định dạng / dung lượng).
const kImageUploadErrorText = 'Chưa tải được ảnh lên';

const kSubmitNetworkError = 'Chưa gửi được. Kiểm tra mạng rồi thử lại';

/// Lỗi dưới ô khi server trả VALIDATION_ERROR (theo `hint`).
const _serverFieldMessages = {
  'title': 'Tên món cần 3–120 ký tự',
  'category': 'Chọn danh mục',
  'description': 'Mô tả tối đa 2.000 ký tự',
  'servings': 'Khẩu phần từ 1 đến 20',
  'prep_time_minutes': 'Thời gian từ 0 đến 600 phút',
  'difficulty': 'Chọn độ khó',
  'image_url': 'Ảnh không hợp lệ, chọn ảnh khác',
  'ingredients': 'Danh sách nguyên liệu chưa hợp lệ, kiểm tra lại',
  'instructions': 'Các bước nấu chưa hợp lệ, kiểm tra lại',
};

class SubmitRecipeController extends ChangeNotifier {
  SubmitRecipeController({
    required this.repo,
    required this.store,
    this.editId,
    this.retryDelay = const Duration(seconds: 3),
  }) : _phase = editId == null ? SubmitPhase.editing : SubmitPhase.loading;

  final CommunityRepository repo;
  final MyRecipesStore store;

  /// Id món đang sửa; null là đăng món mới.
  final String? editId;

  /// Khoảng chờ giữa các lần kiểm "món đã gửi chưa" khi mất mạng.
  final Duration retryDelay;

  RecipeDraft _draft = const RecipeDraft(steps: [DraftStep(key: 0)]);
  int _nextStepKey = 1;
  int _step = 0;
  Map<String, String> _errors = const {};
  bool _dirty = false;
  SubmitPhase _phase;
  SubmitResult? _result;
  bool _recovered = false;
  String? _imageError;
  Uint8List? _uploadingBytes;
  String? _submitError;
  CommunityFailure? _lastFailure;
  bool _disposed = false;

  /// Ảnh gốc của món đang sửa: không bao giờ xoá.
  String? _originalImage;

  RecipeDraft get draft => _draft;
  int get step => _step;
  Map<String, String> get errors => _errors;
  bool get dirty => _dirty;
  SubmitPhase get phase => _phase;
  SubmitResult? get result => _result;

  /// true khi "Đã gửi!" dựng từ bảng sau lỗi mạng (chỉ biết kcal).
  bool get recovered => _recovered;
  String? get imageError => _imageError;

  /// Ảnh đang tải lên (để xem trước dưới thanh tiến độ).
  Uint8List? get uploadingBytes => _uploadingBytes;

  /// Lỗi chung khi gửi (mạng, lỗi lạ), hiện trên thanh nút.
  String? get submitError => _submitError;
  CommunityFailure? get lastFailure => _lastFailure;
  bool get isEdit => editId != null;

  /// Đang gửi hoặc đang kiểm: khoá nút, làm mờ nội dung.
  bool get busy =>
      _phase == SubmitPhase.submitting || _phase == SubmitPhase.checking;

  /// Banner "Một số thông tin chưa hợp lệ" (lỗi theo trường từ server).
  bool get showFieldBanner => _lastFailure is FieldFailure && _errors.isNotEmpty;

  Future<void> load() async {
    final id = editId;
    if (id == null) return;
    _phase = SubmitPhase.loading;
    _lastFailure = null;
    _notify();
    try {
      final d = await repo.loadDraft(id);
      if (_disposed) return;
      final steps = d.steps.isEmpty ? [const DraftStep(key: 0)] : d.steps;
      _draft = d.copyWith(steps: steps);
      _nextStepKey =
          steps.map((s) => s.key).fold(0, (a, b) => a > b ? a : b) + 1;
      _originalImage = d.imageUrl;
      _phase = SubmitPhase.editing;
      _dirty = false;
    } catch (e) {
      if (_disposed) return;
      _lastFailure = mapCommunityError(e);
      _phase = SubmitPhase.loadFailed;
    }
    _notify();
  }

  /// Sửa nháp; xoá lỗi của những trường vừa đổi.
  void update(RecipeDraft Function(RecipeDraft) f) {
    if (busy) return;
    final before = _draft;
    _draft = f(before);
    _dirty = true;
    _clearErrors(_staleErrors(before, _draft));
    _notify();
  }

  /// Nhảy tới bước [target]. Tạo mới mà đi tới thì các bước ở giữa phải hợp lệ;
  /// không hợp lệ thì dừng ở bước lỗi đầu tiên, hiện lỗi và trả false.
  bool goTo(int target) {
    if (target < 0 || target > 2 || busy) return false;
    if (target == _step) return true;
    if (!isEdit && target > _step) {
      for (var s = _step; s < target; s++) {
        final e = validateStep(s, _draft);
        if (e.isNotEmpty) {
          _step = s;
          _errors = e;
          _lastFailure = null;
          _notify();
          return false;
        }
      }
    }
    _step = target;
    _errors = const {};
    _notify();
    return true;
  }

  // ---- Ảnh ----

  /// Kiểm định dạng / dung lượng rồi tải lên ngay. Lỗi thì không có URL nào vào nháp.
  Future<void> setImage(PickedImage img) async {
    if (busy || _phase == SubmitPhase.uploading) return;
    final err = checkImage(
        name: img.name, bytes: img.bytes.length, mimeType: img.mimeType);
    if (err != null) {
      _imageError = err;
      _notify();
      return;
    }
    final ext = imageExt(img.name, mimeType: img.mimeType)!;
    _imageError = null;
    _uploadingBytes = img.bytes;
    _phase = SubmitPhase.uploading;
    _notify();
    try {
      final url = await repo.uploadImage(img.bytes, ext);
      if (_disposed) {
        unawaited(repo.deleteImage(url));
        return;
      }
      final old = _draft.imageUrl;
      _draft = _draft.copyWith(imageUrl: url);
      _dirty = true;
      _clearErrors((k) => k == 'image_url');
      _deleteIfOwn(old);
    } catch (_) {
      if (_disposed) return;
      _imageError = kImageUploadErrorText;
    }
    _uploadingBytes = null;
    _phase = SubmitPhase.editing;
    _notify();
  }

  void removeImage() {
    if (busy || _phase == SubmitPhase.uploading) return;
    final old = _draft.imageUrl;
    _draft = _draft.withoutImage();
    _imageError = null;
    _dirty = true;
    _clearErrors((k) => k == 'image_url');
    _deleteIfOwn(old);
    _notify();
  }

  /// Bỏ nháp: xoá ảnh vừa tải lên trong phiên này (không xoá ảnh gốc của món).
  void discard() => _deleteIfOwn(_draft.imageUrl);

  void _deleteIfOwn(String? url) {
    if (url != null && url != _originalImage) unawaited(repo.deleteImage(url));
  }

  // ---- Nguyên liệu ----

  /// [index] null: thêm mới, hoặc thay dòng cùng nguyên liệu nếu đã có.
  void addOrUpdateIngredient(DraftIngredient i, {int? index}) {
    if (busy) return;
    final list = [..._draft.ingredients];
    final at = index ??
        (i.ingredientId == null
            ? -1
            : list.indexWhere((x) => x.ingredientId == i.ingredientId));
    if (at >= 0 && at < list.length) {
      list[at] = i;
    } else {
      list.add(i);
    }
    update((d) => d.copyWith(ingredients: list));
  }

  void removeIngredient(int i) {
    if (busy || i < 0 || i >= _draft.ingredients.length) return;
    update((d) => d.copyWith(ingredients: [...d.ingredients]..removeAt(i)));
  }

  // ---- Các bước nấu ----

  void addStep() {
    if (busy || _draft.steps.length >= DraftLimits.stepsMax) return;
    final s = DraftStep(key: _nextStepKey++);
    update((d) => d.copyWith(steps: [...d.steps, s]));
  }

  void removeStep(int i) {
    if (busy || i < 0 || i >= _draft.steps.length) return;
    update((d) => d.copyWith(steps: [...d.steps]..removeAt(i)));
  }

  /// Chuyển bước ở [from] tới vị trí [to] (đã tính sau khi bỏ dòng cũ, như
  /// `ReorderableListView.onReorderItem`).
  void reorderSteps(int from, int to) {
    if (busy) return;
    final list = [..._draft.steps];
    if (from < 0 || from >= list.length) return;
    final target = to.clamp(0, list.length - 1);
    if (target == from) return;
    list.insert(target, list.removeAt(from));
    update((d) => d.copyWith(steps: list));
  }

  // ---- Gửi ----

  Future<void> submit() async {
    if (busy || _phase != SubmitPhase.editing) return;
    for (var s = 0; s < 3; s++) {
      final e = validateStep(s, _draft);
      if (e.isNotEmpty) {
        _step = s;
        _errors = e;
        _lastFailure = null;
        _notify();
        return;
      }
    }
    if (hasUnavailable(_draft)) {
      _step = 1;
      _notify();
      return;
    }

    _phase = SubmitPhase.submitting;
    _submitError = null;
    _lastFailure = null;
    _notify();

    // Tạo mới: chụp tập id món đã có để sau lỗi mạng biết món mới có được ghi không
    Set<String>? before;
    if (!isEdit) {
      await store.ensureLoaded();
      if (_disposed) return;
      if (store.status != MyRecipesStatus.ready) {
        // Chưa đọc được Món của tôi thì chưa gửi: tránh tạo món trùng
        _fail(const NetworkFailure(), message: kSubmitNetworkError);
        return;
      }
      before = store.ids;
    }

    final sent = _draft;
    try {
      final r = await repo.submit(sent);
      if (_disposed) return;
      _finish(r, sent);
    } catch (e) {
      if (_disposed) return;
      await _handleFailure(mapCommunityError(e), sent, before);
    }
  }

  void _finish(SubmitResult r, RecipeDraft sent, {bool recovered = false}) {
    _result = r;
    _recovered = recovered;
    _phase = SubmitPhase.done;
    // Ảnh đã thuộc về món: từ giờ không còn là ảnh "vừa tải" để xoá khi thoát
    _originalImage = sent.imageUrl;
    if (!recovered) {
      store.upsert(MyRecipe(
        id: r.id,
        title: sent.title.trim(),
        imageUrl: sent.imageUrl,
        status: r.status,
        kcal: r.kcal,
      ));
    } else {
      // Món đã vào hàng chờ dù không upsert: vẫn báo để đếm lại hàng chờ duyệt
      store.onSubmissionsChanged?.call();
    }
    unawaited(store.refresh());
    _notify();
  }

  Future<void> _handleFailure(
      CommunityFailure f, RecipeDraft sent, Set<String>? before) async {
    switch (f) {
      case NetworkFailure() when before != null:
        await _checkSubmitted(sent, before);
      case FieldFailure(:final field, :final step):
        _lastFailure = f;
        if (step != null && field != null) {
          _step = step;
          _errors = {field: _serverFieldMessages[field] ?? failureMessage(f)};
          _submitError = null;
        } else {
          _errors = const {};
          _submitError = failureMessage(f);
        }
        _phase = SubmitPhase.editing;
        _notify();
      case IngredientUnavailable():
        await _recheckIngredients(f);
      case NetworkFailure():
        _fail(f, message: kSubmitNetworkError);
      default:
        _fail(f, message: f is RateLimited ? null : failureMessage(f));
    }
  }

  void _fail(CommunityFailure f, {String? message}) {
    _lastFailure = f;
    _submitError = message;
    _phase = SubmitPhase.editing;
    _notify();
  }

  /// Lỗi mạng khi tạo mới: tải lại Món của tôi (thử tới khi có mạng). Có món id
  /// mới cùng tên thì coi như đã gửi.
  Future<void> _checkSubmitted(RecipeDraft sent, Set<String> before) async {
    _phase = SubmitPhase.checking;
    _notify();
    while (true) {
      // Không dùng lại lần tải đang chạy: nó có thể đã đọc trước khi món được tạo
      await store.refresh(force: true);
      if (_disposed) return;
      // Đọc được danh sách mới (không phải bản cũ giữ lại sau lỗi)
      if (store.status == MyRecipesStatus.ready && !store.refreshFailed) break;
      await Future<void>.delayed(retryDelay);
      if (_disposed) return;
    }
    final title = sent.title.trim();
    final found = store.items
        .where((r) => !before.contains(r.id) && r.title.trim() == title)
        .firstOrNull;
    if (found == null) {
      _fail(const NetworkFailure(), message: kSubmitNetworkError);
      return;
    }
    _finish(
      SubmitResult(
        id: found.id,
        status: found.status,
        servings: sent.servings,
        kcal: found.kcal ?? 0,
        proteinG: 0,
        fatG: 0,
        carbsG: 0,
        allergenIds: const [],
      ),
      sent,
      recovered: true,
    );
  }

  /// INGREDIENT_NOT_FOUND: đọc lại nguyên liệu, đánh dấu dòng đã ngừng dùng, về bước 2.
  Future<void> _recheckIngredients(CommunityFailure f) async {
    _lastFailure = f;
    _step = 1;
    final ids = [
      for (final i in _draft.ingredients)
        if (i.ingredientId != null) i.ingredientId!,
    ];
    try {
      final active = await repo.activeIngredients(ids);
      if (_disposed) return;
      final marked = markUnavailable(_draft.ingredients, active.keys.toSet());
      _draft = _draft.copyWith(ingredients: marked);
      _errors = marked.any((i) => i.unavailable)
          ? const {}
          : const {'ingredients': 'Có nguyên liệu không còn dùng, kiểm tra lại danh sách'};
    } catch (e) {
      if (_disposed) return;
      _errors = {'ingredients': failureMessage(mapCommunityError(e))};
    }
    _phase = SubmitPhase.editing;
    _notify();
  }

  // ---- Tiện ích ----

  /// Lỗi nào đã lỗi thời sau khi nháp đổi từ [a] sang [b]. Danh sách chỉ xoá lỗi
  /// của dòng vừa đổi (`ingredients.2`, `instructions.0.title`) và lỗi chung của
  /// danh sách; thêm / bớt dòng thì xoá hết lỗi của danh sách đó.
  static bool Function(String key) _staleErrors(RecipeDraft a, RecipeDraft b) {
    final exact = <String>{
      if (a.title != b.title) 'title',
      if (a.category != b.category) 'category',
      if (a.description != b.description) 'description',
      if (a.servings != b.servings) 'servings',
      if (a.prepMinutes != b.prepMinutes || a.cookMinutes != b.cookMinutes)
        'prep_time_minutes',
      if (a.difficulty != b.difficulty) 'difficulty',
      if (a.imageUrl != b.imageUrl) 'image_url',
    };
    final prefixes = <String>{};
    void list(String name, List<Object> x, List<Object> y) {
      if (identical(x, y)) return;
      exact.add(name);
      if (x.length != y.length) {
        prefixes.add(name);
        return;
      }
      for (var i = 0; i < x.length; i++) {
        if (!identical(x[i], y[i])) prefixes.add('$name.$i');
      }
    }

    list('ingredients', a.ingredients, b.ingredients);
    list('instructions', a.steps, b.steps);
    return (k) =>
        exact.contains(k) || prefixes.any((p) => k == p || k.startsWith('$p.'));
  }

  void _clearErrors(bool Function(String key) stale) {
    if (_errors.isEmpty) return;
    _errors = {
      for (final e in _errors.entries)
        if (!stale(e.key)) e.key: e.value,
    };
    if (_errors.isEmpty && _lastFailure is FieldFailure) _lastFailure = null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
