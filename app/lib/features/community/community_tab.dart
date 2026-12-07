import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/core/theme.dart';
import 'package:elytra/features/community/community_feed.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/community_repository.dart';
import 'package:elytra/features/community/widgets/community_recipe_card.dart';
import 'package:elytra/features/community/widgets/contribute_banner.dart';
import 'package:elytra/features/profile/profile_labels.dart';
import 'package:elytra/features/recipes/widgets/skeletons.dart';

/// "hôm nay" / "hôm qua" / "n ngày trước", so theo ngày lịch giờ VN.
/// [utc]: mốc UTC từ DB; [nowVn]: giờ VN hiện tại (từ [vnNow]).
String relativeDays(DateTime utc, DateTime nowVn) {
  final at = utc.toUtc().add(const Duration(hours: 7));
  final day = DateTime.utc(at.year, at.month, at.day);
  final today = DateTime.utc(nowVn.year, nowVn.month, nowVn.day);
  final days = today.difference(day).inDays;
  if (days <= 0) return 'hôm nay';
  if (days == 1) return 'hôm qua';
  return '$days ngày trước';
}

/// Chữ trên avatar tác giả: "Lan Anh" → "LA"; tên mặc định "Người dùng Elytra" → "E".
String authorInitials(String name) =>
    name == 'Người dùng Elytra' ? 'E' : nameInitials(name);

/// Thân segment Cộng đồng (cong-dong-01…04): banner đóng góp, danh sách món mới
/// duyệt, phân trang khi cuộn gần cuối, kéo để làm mới.
class CommunityList extends StatefulWidget {
  const CommunityList({super.key, this.repo, this.now});

  /// Mặc định [communityRepo].
  final CommunityRepository? repo;

  /// Mặc định [vnNow].
  final DateTime Function()? now;

  @override
  State<CommunityList> createState() => _CommunityListState();
}

class _CommunityListState extends State<CommunityList> {
  late final CommunityFeed _feed;
  final _scroll = ScrollController();

  /// Còn cách cuối danh sách bao nhiêu px thì tải trang sau.
  static const _loadMoreExtent = 300.0;

  @override
  void initState() {
    super.initState();
    _feed = CommunityFeed(repo: widget.repo ?? communityRepo)..addListener(_onFeed);
    unawaited(_feed.loadFirst());
  }

  @override
  void dispose() {
    _feed.removeListener(_onFeed);
    _feed.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onFeed() {
    if (mounted) setState(() {});
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < _loadMoreExtent) {
      unawaited(_feed.loadMore());
    }
    return false;
  }

  void _open(CommunityRecipe r) => context.push('/recipes/${r.id}', extra: r);

  @override
  Widget build(BuildContext context) {
    final status = _feed.status;
    final banner = ContributeBanner(
      enabled: status != FeedStatus.loading,
      showActions: status != FeedStatus.error,
      onContribute: () => context.push('/community/new'),
      onMine: () => context.push('/my-recipes'),
    );
    final now = (widget.now ?? vnNow)();
    final children = <Widget>[
      banner,
      const SizedBox(height: 16),
      ...switch (status) {
        FeedStatus.loading => const [
            RecipeCardSkeleton(),
            SizedBox(height: 16),
            RecipeCardSkeleton(),
          ],
        FeedStatus.empty => const [
            _CommunityMessage(
              icon: Icons.people,
              iconColor: AppColors.primaryDark,
              iconBackground: AppColors.primaryContainer,
              title: 'Chưa có món nào được chia sẻ',
              message: 'Hãy là người đầu tiên chia sẻ công thức. Món được duyệt sẽ hiện ở đây.',
            ),
          ],
        FeedStatus.error => [
            _CommunityMessage(
              icon: Icons.wifi_off,
              iconColor: AppColors.textMuted,
              iconBackground: AppColors.surfaceVariant,
              title: 'Không có kết nối mạng',
              message: 'Kiểm tra kết nối rồi thử lại. Danh sách cộng đồng sẽ hiện khi có mạng.',
              action: 'Thử lại',
              onAction: () => unawaited(_feed.loadFirst()),
            ),
          ],
        FeedStatus.ready => [
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Mới duyệt gần đây',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            for (final r in _feed.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: CommunityRecipeCard(recipe: r, now: now, onTap: () => _open(r)),
              ),
            if (_feed.moreFailed)
              _LoadMoreFailed(onRetry: () => unawaited(_feed.loadMore()))
            else if (_feed.hasMore)
              const _LoadingMore(),
          ],
      },
    ];
    // Danh sách ngắn hơn màn hình thì không có sự kiện cuộn: kiểm sau khung hình
    if (status == FeedStatus.ready && _feed.hasMore && !_feed.loadingMore && !_feed.moreFailed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkShortList());
    }
    return RefreshIndicator(
      color: AppColors.primaryDark,
      onRefresh: _feed.refresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ListView(
          key: const Key('community-list'),
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
          children: children,
        ),
      ),
    );
  }

  void _checkShortList() {
    if (!mounted || !_scroll.hasClients) return;
    if (_scroll.position.extentAfter < _loadMoreExtent) unawaited(_feed.loadMore());
  }
}

/// "Đang tải thêm…" cuối danh sách (vòng quay theo thiết kế cong-dong-01).
class _LoadingMore extends StatelessWidget {
  const _LoadingMore();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textMuted),
          ),
          SizedBox(width: 10),
          Text('Đang tải thêm…', style: TextStyle(fontSize: 14, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _LoadMoreFailed extends StatelessWidget {
  const _LoadMoreFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: onRetry,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryDark,
          minimumSize: const Size(0, 48),
        ),
        child: const Text('Không tải được. Thử lại'),
      ),
    );
  }
}

/// Khung trắng giữa danh sách: trống (cong-dong-02) hoặc mất mạng (cong-dong-04).
class _CommunityMessage extends StatelessWidget {
  const _CommunityMessage({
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
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
          ),
          if (action != null) ...[
            const SizedBox(height: 10),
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
