import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/core/theme.dart';
import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/admin/admin_repository.dart';
import 'package:elytra/features/admin/ingredient_list.dart';
import 'package:elytra/features/admin/review_queue.dart';
import 'package:elytra/features/admin/widgets/review_queue_card.dart';
import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/recipes/widgets/skeletons.dart';

/// Quản trị (admin-01, admin-02): segment Duyệt món | Nguyên liệu.
/// Hàng chờ tạo ở state của màn này; chi tiết trả [ReviewOutcome] khi quay về.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, this.repo, this.now});

  /// Mặc định [adminRepo].
  final AdminRepository? repo;

  /// Mặc định [vnNow].
  final DateTime Function()? now;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late final ReviewQueue _queue;
  final _scroll = ScrollController();
  int _segment = 0;
  bool _ingredientsOpened = false;

  static const _loadMoreExtent = 300.0;

  @override
  void initState() {
    super.initState();
    _queue = ReviewQueue(repo: widget.repo ?? adminRepo)..addListener(_onQueue);
    unawaited(_queue.loadFirst());
  }

  @override
  void dispose() {
    _queue.removeListener(_onQueue);
    _queue.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onQueue() {
    if (!mounted) return;
    final gate = context.getInheritedWidgetOfExactType<AdminScope>()?.notifier;
    if (_queue.lastError is Forbidden) {
      gate?.markNotAdmin();
    } else if (_queue.status == QueueStatus.ready || _queue.status == QueueStatus.empty) {
      gate?.setPendingCount(_queue.totalCount);
    }
    setState(() {});
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < _loadMoreExtent) {
      unawaited(_queue.loadMore());
    }
    return false;
  }

  Future<void> _refresh() async {
    await _queue.refresh();
    if (mounted && _queue.refreshFailed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tải lại được. Thử lại sau')),
      );
    }
  }

  Future<void> _open(PendingRecipe p) async {
    final out = await context.push<ReviewOutcome>('/admin/review/${p.id}', extra: p);
    if (!mounted) return;
    switch (out) {
      case Reviewed(:final id, :final approved, :final title):
        _queue.remove(id);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(approved ? 'Đã duyệt “$title”' : 'Đã từ chối “$title”'),
        ));
      case Gone(:final id):
        _queue.remove(id);
      case Updated(:final recipe):
        _queue.replace(recipe);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final loaded =
        _queue.status == QueueStatus.ready || _queue.status == QueueStatus.empty;
    final count = loaded ? _queue.totalCount : AdminScope.maybeOf(context)?.pendingCount;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        titleSpacing: 0,
        title: const Text(
          'Quản trị nội dung',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.outline)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              child: _AdminSegments(
                selected: _segment,
                reviewLabel: count == null ? 'Duyệt món' : 'Duyệt món ($count)',
                onSelect: (i) => setState(() {
                  _segment = i;
                  if (i == 1) _ingredientsOpened = true;
                }),
              ),
            ),
          ),
          Expanded(
            // Giữ trạng thái cả hai segment khi chuyển qua lại
            child: IndexedStack(
              index: _segment,
              children: [
                _queueBody(),
                // Chỉ tải nguyên liệu khi mở segment lần đầu
                if (_ingredientsOpened)
                  IngredientList(repo: widget.repo)
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _queueBody() {
    final now = (widget.now ?? vnNow)();
    final children = <Widget>[
      ...switch (_queue.status) {
        QueueStatus.loading => [
            const _QueueCardSkeleton(key: Key('queue-loading')),
            const SizedBox(height: 12),
            const _QueueCardSkeleton(),
            const SizedBox(height: 12),
            const _QueueCardSkeleton(),
          ],
        QueueStatus.empty => const [
            _QueueMessage(
              icon: Icons.check_circle,
              iconColor: AppColors.primaryDark,
              iconBackground: AppColors.primaryContainer,
              title: 'Không còn món chờ duyệt',
              message: 'Món mới gửi sẽ hiện ở đây. Kéo xuống để tải lại.',
            ),
          ],
        QueueStatus.error => [
            _QueueMessage(
              icon: Icons.wifi_off,
              iconColor: AppColors.textMuted,
              iconBackground: AppColors.surfaceVariant,
              title: 'Không tải được hàng chờ',
              message: 'Kiểm tra kết nối rồi thử lại.',
              action: 'Thử lại',
              onAction: () => unawaited(_queue.loadFirst()),
            ),
          ],
        QueueStatus.ready => [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '${_queue.totalCount} món chờ duyệt · gửi trước hiện trước',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            for (final r in _queue.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ReviewQueueCard(
                  key: ValueKey(r.id),
                  recipe: r,
                  now: now,
                  onTap: () => _open(r),
                ),
              ),
            if (_queue.moreFailed)
              Center(
                child: TextButton(
                  onPressed: () => unawaited(_queue.loadMore()),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryDark,
                    minimumSize: const Size(0, 48),
                  ),
                  child: const Text('Không tải được. Thử lại'),
                ),
              )
            else if (_queue.hasMore)
              const _QueueCardSkeleton(),
          ],
      },
    ];
    // Danh sách ngắn hơn màn hình thì không có sự kiện cuộn: kiểm sau khung hình
    if (_queue.status == QueueStatus.ready &&
        _queue.hasMore &&
        !_queue.loadingMore &&
        !_queue.moreFailed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        if (_scroll.position.extentAfter < _loadMoreExtent) unawaited(_queue.loadMore());
      });
    }
    return RefreshIndicator(
      color: AppColors.primaryDark,
      onRefresh: _refresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ListView(
          key: const Key('queue-list'),
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          children: children,
        ),
      ),
    );
  }
}

/// Hai segment "Duyệt món (n)" | "Nguyên liệu".
class _AdminSegments extends StatelessWidget {
  const _AdminSegments({
    required this.selected,
    required this.reviewLabel,
    required this.onSelect,
  });

  final int selected;
  final String reviewLabel;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    Widget seg(int i, IconData? icon, String label) {
      final on = i == selected;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: Material(
            color: on ? AppColors.primaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('admin-segment-$i'),
              onTap: () => onSelect(i),
              child: SizedBox(
                height: 48,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null && on) ...[
                      Icon(icon, size: 18, color: AppColors.primaryDark),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                          color: on ? AppColors.textPrimary : AppColors.textMuted,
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

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          seg(0, Icons.hourglass_empty, reviewLabel),
          seg(1, Icons.water_drop_outlined, 'Nguyên liệu'),
        ],
      ),
    );
  }
}

class _QueueCardSkeleton extends StatelessWidget {
  const _QueueCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: const Row(
        children: [
          SkeletonBox(width: 72, height: 72, radius: 12),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 160, height: 14),
                SizedBox(height: 10),
                SkeletonBox(width: 120, height: 12),
                SizedBox(height: 10),
                SkeletonBox(width: 90, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Khung trắng giữa danh sách: trống (admin-02) hoặc lỗi tải.
class _QueueMessage extends StatelessWidget {
  const _QueueMessage({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: iconBackground, shape: BoxShape.circle),
            child: Icon(icon, size: 30, color: iconColor),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
          ),
          if (action != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryDark,
                  foregroundColor: AppColors.surface,
                  minimumSize: const Size(0, 52),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                child: Text(action!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
