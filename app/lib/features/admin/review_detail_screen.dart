import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:elytra/core/app_dialog.dart';
import 'package:elytra/core/meal_time.dart';
import 'package:elytra/core/theme.dart';
import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/admin/admin_repository.dart';
import 'package:elytra/features/admin/review_queue.dart';
import 'package:elytra/features/admin/widgets/ai_review_panel.dart';
import 'package:elytra/features/admin/widgets/reject_sheet.dart';
import 'package:elytra/features/admin/widgets/review_queue_card.dart';
import 'package:elytra/features/chat/widgets/suggestion_card.dart';
import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/my_recipes_store.dart';
import 'package:elytra/features/community/widgets/ingredient_draft_row.dart';
import 'package:elytra/features/community/widgets/my_recipe_tile.dart';
import 'package:elytra/features/community/widgets/status_chip.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:elytra/features/recipes/recipe_search_controller.dart';
import 'package:elytra/features/recipes/widgets/detail_sections.dart';
import 'package:elytra/features/recipes/widgets/recipe_card.dart';
import 'package:elytra/features/recipes/widgets/skeletons.dart';

final _kcalBig = NumberFormat('#,##0', 'vi');

/// Chi tiết món chờ duyệt (admin-03, admin-06…08): Từ chối / Duyệt ghim đáy.
/// Trả [ReviewOutcome] về hàng chờ khi đóng màn.
class ReviewDetailScreen extends StatefulWidget {
  const ReviewDetailScreen({
    super.key,
    required this.id,
    this.initial,
    this.repo,
    this.now,
  });

  final String id;

  /// Món lấy từ hàng chờ (có tác giả, `submitted_at`); deep link thì null.
  final PendingRecipe? initial;

  /// Mặc định [adminRepo].
  final AdminRepository? repo;

  /// Mặc định [vnNow].
  final DateTime Function()? now;

  @override
  State<ReviewDetailScreen> createState() => _ReviewDetailScreenState();
}

class _ReviewDetailScreenState extends State<ReviewDetailScreen> {
  AdminRepository get _repo => widget.repo ?? adminRepo;

  ReviewDetail? _detail;
  bool _loadFailed = false;
  bool _busy = false;

  /// RECIPE_CHANGED: hiện banner; [_reloading] khi đang đọc bản mới.
  bool _changed = false;
  bool _reloading = false;
  bool _reloadFailed = false;

  /// Đã đọc bản mới sau RECIPE_CHANGED: khi đóng màn trả [Updated] cho hàng chờ.
  bool _updated = false;

  /// Khối AI chấm sẵn; [_aiFresh]: vừa chấm ở màn này (trả về hàng chờ khi đóng).
  AiPanelState _aiState = AiPanelState.idle;
  AiReview? _ai;
  bool _aiFresh = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _loadFailed = false);
    try {
      final d = await _repo.reviewDetail(widget.id);
      if (!mounted) return;
      setState(() {
        _detail = d;
        _ai = d.aiReview ?? widget.initial?.aiReview;
        _aiState = _ai != null ? AiPanelState.done : AiPanelState.idle;
      });
    } on Forbidden {
      _markNotAdmin();
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  void _markNotAdmin() {
    if (!mounted) return;
    context.getInheritedWidgetOfExactType<AdminScope>()?.notifier?.markNotAdmin();
  }

  /// Người gửi vừa gửi bản mới: đọc lại để lấy `submitted_at` mới.
  Future<void> _reloadChanged() async {
    setState(() {
      _changed = true;
      _reloading = true;
      _reloadFailed = false;
    });
    try {
      final d = await _repo.reviewDetail(widget.id);
      if (!mounted) return;
      setState(() {
        _detail = d;
        _reloading = false;
        _updated = true;
        // Bản mới: bỏ kết quả AI cũ
        _ai = null;
        _aiFresh = false;
        _aiState = AiPanelState.idle;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _reloading = false;
        _reloadFailed = true;
      });
    }
  }

  /// Admin bấm "Nhờ AI chấm" / "Chấm lại" / "Thử lại". Chỉ gọi khi admin bấm.
  Future<void> _requestAi() async {
    final d = _detail;
    if (d == null || _aiState == AiPanelState.loading) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _aiState = AiPanelState.loading);
    try {
      final r = await _repo.aiReview(d.id);
      if (!mounted || _detail?.submittedAtRaw != d.submittedAtRaw) return;
      setState(() {
        if (r == null) {
          // 200 với ai_review null: AI lỗi / hết hạn mức
          _aiState = AiPanelState.failed;
        } else {
          _ai = r;
          _aiFresh = true;
          _aiState = AiPanelState.done;
        }
      });
    } on RecipeNotPending {
      messenger.showSnackBar(const SnackBar(content: Text('Món đã được xử lý')));
      if (mounted) _leave(Gone(d.id));
    } on RecipeNotFound {
      messenger.showSnackBar(const SnackBar(content: Text('Món không còn tồn tại')));
      if (mounted) _leave(Gone(d.id));
    } on Forbidden {
      _markNotAdmin();
    } catch (_) {
      // Lỗi mạng, 5xx, lỗi lạ: admin duyệt tay
      if (mounted) setState(() => _aiState = AiPanelState.failed);
    }
  }

  /// Có thay đổi cần báo hàng chờ khi đóng màn (bản mới hoặc kết quả AI mới).
  bool get _hasUpdate => _updated || _aiFresh;

  void _leave([ReviewOutcome? out]) {
    final base = widget.initial;
    final d = _detail;
    if (out == null && _hasUpdate && base != null && d != null) {
      var p = pendingFromDetail(d, base);
      if (_aiFresh && _ai != null) p = p.copyWith(aiReview: _ai);
      out = Updated(p);
    }
    context.pop(out);
  }

  Future<void> _approve() async {
    final ok = await showAppDialog(
      context,
      title: 'Duyệt món này?',
      message:
          'Món sẽ hiện trong Cộng đồng, Tìm kiếm và gợi ý của Trợ lý AI, và không sửa được nữa.',
      cancelLabel: 'Huỷ',
      confirmLabel: 'Duyệt',
    );
    if (ok == true && mounted) await _submit(approve: true);
  }

  Future<void> _reject() async {
    final reason = await showRejectSheet(context);
    if (reason != null && mounted) await _submit(approve: false, reason: reason);
  }

  Future<void> _submit({required bool approve, String? reason}) async {
    final d = _detail;
    if (d == null || _busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final catalog = context.getInheritedWidgetOfExactType<RecipeScope>()?.notifier;
    final mine = context.getInheritedWidgetOfExactType<MyRecipesScope>()?.notifier;
    setState(() => _busy = true);
    try {
      await _repo.review(
        id: d.id,
        approve: approve,
        // Chuỗi gốc của bản đang xem, gửi nguyên văn
        submittedAtRaw: d.submittedAtRaw,
        // Duyệt không gửi lý do
        reason: approve ? null : reason,
      );
    } on RecipeChanged {
      if (!mounted) return;
      setState(() => _busy = false);
      await _reloadChanged();
      return;
    } on RecipeNotPending {
      messenger.showSnackBar(const SnackBar(content: Text('Món đã được xử lý')));
      if (mounted) _leave(Gone(d.id));
      return;
    } on RecipeNotFound {
      messenger.showSnackBar(const SnackBar(content: Text('Món không còn tồn tại')));
      if (mounted) _leave(Gone(d.id));
      return;
    } on Forbidden {
      if (mounted) setState(() => _busy = false);
      _markNotAdmin();
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(
        content: Text(e is CommunityFailure ? failureMessage(e) : 'Đã có lỗi xảy ra, thử lại sau'),
      ));
      return;
    }
    // Món mới vào Tìm kiếm / Yêu thích / Chat ngay
    if (approve) unawaited(catalog?.refresh());
    // Món của chính admin: Món của tôi đổi trạng thái
    if (mine != null && mine.items.any((r) => r.id == d.id)) unawaited(mine.refresh());
    if (mounted) _leave(Reviewed(d.id, approve, d.title));
  }

  @override
  Widget build(BuildContext context) {
    final d = _detail;
    final base = widget.initial;
    final now = (widget.now ?? vnNow)();
    final submittedAt = base?.submittedAt ?? parseUtc(d?.submittedAtRaw);
    final subtitle = [
      if (submittedAt != null) 'Gửi ${submittedAgo(submittedAt, now)}',
      if (base != null) 'bởi ${base.authorName}',
    ].join(' · ');
    final pending = d?.status == RecipeStatus.pending;
    final canAct = d != null && pending && !_busy && !_reloading;
    return PopScope(
      canPop: !_hasUpdate,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          surfaceTintColor: AppColors.surface,
          shape: const Border(bottom: BorderSide(color: AppColors.outline)),
          leading: IconButton(
            tooltip: 'Quay lại',
            onPressed: _leave,
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          ),
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Duyệt món',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                ),
            ],
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_changed)
              _ChangedBanner(
                reloading: _reloading,
                failed: _reloadFailed,
                onRetry: () => unawaited(_reloadChanged()),
              ),
            Expanded(
              child: d != null
                  ? _Body(
                      detail: d,
                      aiPanel: (names) => AiReviewPanel(
                        state: _aiState,
                        review: _ai,
                        submittedCategory: d.category,
                        onRequest: () => unawaited(_requestAi()),
                        taggedAllergenIds: d.allergenIds,
                        allergenNames: names,
                        now: now,
                      ),
                    )
                  : _loadFailed
                      ? _LoadFailed(onRetry: () => unawaited(_load()))
                      : const _BodySkeleton(),
            ),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.outline)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
              child: d != null && !pending
                  ? const Text(
                      'Món này không còn chờ duyệt.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, color: AppColors.textMuted),
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: canAct ? _reject : null,
                            icon: const Icon(Icons.close, size: 22),
                            label: const Text('Từ chối'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: BorderSide(
                                  color: canAct ? AppColors.error : AppColors.outline),
                              minimumSize: const Size.fromHeight(52),
                              shape: const StadiumBorder(),
                              textStyle: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: canAct ? _approve : null,
                            icon: const Icon(Icons.check, size: 22),
                            label: const Text('Duyệt'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryDark,
                              foregroundColor: AppColors.surface,
                              disabledBackgroundColor: AppColors.primaryDisabled,
                              disabledForegroundColor: AppColors.surface,
                              minimumSize: const Size.fromHeight(52),
                              shape: const StadiumBorder(),
                              textStyle: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Banner vàng khi người gửi vừa gửi bản mới (admin-08).
class _ChangedBanner extends StatelessWidget {
  const _ChangedBanner({
    required this.reloading,
    required this.failed,
    required this.onRetry,
  });

  final bool reloading;
  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final line = reloading
        ? 'Đang tải bản mới nhất để bạn xem lại trước khi duyệt…'
        : failed
            ? 'Không tải được bản mới nhất.'
            : 'Đã tải bản mới nhất. Xem lại trước khi duyệt.';
    return Container(
      key: const Key('changed-banner'),
      color: AppColors.carbsContainer,
      padding: const EdgeInsets.fromLTRB(16, 12, 24, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.refresh, size: 22, color: AppColors.onCarbsContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Người gửi vừa cập nhật món',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onCarbsContainer,
                  ),
                ),
                const SizedBox(height: 2),
                Text(line,
                    style: const TextStyle(fontSize: 14, color: AppColors.onCarbsContainer)),
                if (failed)
                  TextButton(
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.onCarbsContainer,
                      minimumSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                    ),
                    child: const Text('Thử lại'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.detail, required this.aiPanel});

  final ReviewDetail detail;

  /// Khối AI chấm sẵn, nhận tên chất dị ứng theo id.
  final Widget Function(Map<int, String> allergenNames) aiPanel;

  @override
  Widget build(BuildContext context) {
    final d = detail;
    final allergenNames = <int, String>{
      for (final a in RecipeScope.maybeOf(context)?.allergens ?? const <Allergen>[])
        a.id: a.nameVi,
    };
    final description = d.description?.trim() ?? '';
    final reason = d.rejectReason?.trim() ?? '';
    return ListView(
      key: const Key('review-detail'),
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if ((d.imageUrl ?? '').isEmpty)
          const _NoImage()
        else
          SizedBox(height: 200, child: RecipeImage(url: d.imageUrl, iconSize: 40)),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusChip(kind: statusKindOf(d.status)),
                  if (d.category.isNotEmpty) _GrayChip(categoryLabel(d.category)),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                d.title,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                [
                  '${d.servings} phần',
                  'Sơ chế ${d.prepMinutes} phút',
                  'Nấu ${d.cookMinutes} phút',
                  d.difficulty.labelVi,
                ].join(' · '),
                style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(description,
                    style: const TextStyle(
                        fontSize: 16, height: 1.4, color: AppColors.textSecondary)),
              ],
              if (reason.isNotEmpty) ...[
                const SizedBox(height: 16),
                _PreviousReason(reason),
              ],
              const SizedBox(height: 16),
              _NutritionCard(detail: d, allergenNames: allergenNames),
              const SizedBox(height: 16),
              aiPanel(allergenNames),
              const SizedBox(height: 24),
              DetailSectionHeader(
                title: 'Nguyên liệu',
                trailing: MutedText('${d.ingredients.length}', size: 15),
              ),
              const SizedBox(height: 12),
              _IngredientCard(items: d.ingredients),
              const SizedBox(height: 24),
              DetailSectionHeader(
                title: 'Cách làm',
                trailing: MutedText('${d.steps.length} bước', size: 15),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < d.steps.length; i++)
                _StepRow(index: i + 1, step: d.steps[i]),
            ],
          ),
        ),
      ],
    );
  }
}

/// Món không có ảnh: ô placeholder bo góc trong lề trang (như ảnh ở thẻ hàng chờ),
/// thay cho dải 200 px tràn viền trông như chỗ trống.
class _NoImage extends StatelessWidget {
  const _NoImage();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('no-image'),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.outline),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.restaurant_menu, size: 32, color: AppColors.textSubtle),
            SizedBox(height: 8),
            Text(
              'Món chưa có ảnh',
              style: TextStyle(fontSize: 14, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _GrayChip extends StatelessWidget {
  const _GrayChip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label,
          style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
    );
  }
}

/// "Lý do lần trước" khi món từng bị từ chối rồi gửi lại.
class _PreviousReason extends StatelessWidget {
  const _PreviousReason(this.reason);
  final String reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('previous-reason'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Lý do lần trước',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onErrorContainer)),
          const SizedBox(height: 4),
          Text(reason,
              style: const TextStyle(
                  fontSize: 14, height: 1.35, color: AppColors.onErrorContainer)),
        ],
      ),
    );
  }
}

/// "188 kcal / phần", chip P / C / F và chip dị ứng.
class _NutritionCard extends StatelessWidget {
  const _NutritionCard({required this.detail, required this.allergenNames});

  final ReviewDetail detail;
  final Map<int, String> allergenNames;

  @override
  Widget build(BuildContext context) {
    final d = detail;
    final allergens = d.allergenIds.toList()..sort();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                _kcalBig.format(d.kcal.round()),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 6),
              const Text('kcal / phần',
                  style: TextStyle(fontSize: 15, color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              MacroPill(
                label: 'P ${formatGram(d.proteinG)} g',
                bg: AppColors.proteinContainer,
                border: AppColors.proteinOutline,
                fg: AppColors.onProteinContainer,
              ),
              MacroPill(
                label: 'C ${formatGram(d.carbsG)} g',
                bg: AppColors.carbsContainer,
                border: AppColors.carbsOutline,
                fg: AppColors.onCarbsContainer,
              ),
              MacroPill(
                label: 'F ${formatGram(d.fatG)} g',
                bg: AppColors.fatContainer,
                border: AppColors.fatOutline,
                fg: AppColors.onFatContainer,
              ),
            ],
          ),
          if (allergens.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final id in allergens)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            size: 14, color: AppColors.onErrorContainer),
                        const SizedBox(width: 4),
                        Text(
                          allergenNames[id] ?? 'Dị ứng #$id',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onErrorContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _IngredientCard extends StatelessWidget {
  const _IngredientCard({required this.items});
  final List<ReviewIngredient> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        children: [
          for (final i in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(i.name,
                        style: const TextStyle(fontSize: 16, color: AppColors.textPrimary)),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    formatAmount(i.amount, i.unit),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.index, required this.step});
  final int index;
  final ReviewStep step;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Text('$index',
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (step.title != null)
                  Text(step.title!,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary)),
                Text(step.description,
                    style: const TextStyle(
                        fontSize: 16, height: 1.4, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BodySkeleton extends StatelessWidget {
  const _BodySkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('review-loading'),
      children: const [
        SkeletonBox(height: 200, radius: 0),
        Padding(
          padding: EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 120, height: 20),
              SizedBox(height: 16),
              SkeletonBox(width: 240, height: 24),
              SizedBox(height: 12),
              SkeletonBox(width: 200, height: 14),
              SizedBox(height: 24),
              SkeletonBox(height: 120, radius: 16),
            ],
          ),
        ),
      ],
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 12),
            const Text('Không tải được món',
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            const Text('Kiểm tra kết nối rồi thử lại.',
                style: TextStyle(fontSize: 15, color: AppColors.textMuted)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                foregroundColor: AppColors.surface,
                minimumSize: const Size(160, 48),
                shape: const StadiumBorder(),
              ),
              child: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
