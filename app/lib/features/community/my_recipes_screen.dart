import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:elytra/core/app_dialog.dart';
import 'package:elytra/core/theme.dart';
import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/my_recipes_store.dart';
import 'package:elytra/features/community/widgets/my_recipe_tile.dart';
import 'package:elytra/features/recipes/widgets/skeletons.dart';

enum _Filter { all, pending, approved, rejected }

/// Món của tôi (mon-cua-toi-01…04): lọc theo trạng thái, sửa / gửi lại, xoá.
class MyRecipesScreen extends StatefulWidget {
  const MyRecipesScreen({super.key});

  @override
  State<MyRecipesScreen> createState() => _MyRecipesScreenState();
}

class _MyRecipesScreenState extends State<MyRecipesScreen> {
  MyRecipesStore? _store;
  _Filter _filter = _Filter.all;

  MyRecipesStore get store => _store!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = MyRecipesScope.of(context);
    if (identical(s, _store)) return;
    _store = s;
    // Mở màn: đã có danh sách thì tải lại nền để thấy trạng thái duyệt mới
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(s.status == MyRecipesStatus.ready ? _refresh() : s.ensureLoaded());
    });
  }

  Future<void> _refresh() async {
    await store.refresh();
    if (mounted && store.refreshFailed) _snack('Không tải lại được. Thử lại sau');
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _delete(MyRecipe r) async {
    final ok = await showAppDialog(
      context,
      title: 'Xoá “${r.title}”?',
      message: 'Món sẽ bị xoá hẳn và không khôi phục được. '
          'Xoá không trả lại lượt gửi trong ngày.',
      cancelLabel: 'Huỷ',
      confirmLabel: 'Xoá',
      destructive: true,
    );
    if (ok != true || !mounted) return;
    try {
      await store.delete(r.id);
    } on RecipeLocked {
      if (mounted) _snack('Món vừa được duyệt nên không xoá được');
    } catch (e) {
      if (mounted) _snack(failureMessage(mapCommunityError(e)));
    }
  }

  bool _match(MyRecipe r) => switch (_filter) {
        _Filter.all => true,
        _Filter.pending => r.status == RecipeStatus.pending,
        _Filter.approved => r.status == RecipeStatus.approved,
        _Filter.rejected => r.status == RecipeStatus.rejected,
      };

  @override
  Widget build(BuildContext context) {
    final s = MyRecipesScope.of(context);
    final status = s.status;
    final loaded = status == MyRecipesStatus.ready;
    final items = s.items;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        toolbarHeight: 64,
        titleSpacing: 4,
        shape: const Border(bottom: BorderSide(color: AppColors.outline)),
        title: const Text('Món của tôi',
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        actions: [
          IconButton(
            tooltip: 'Đóng góp công thức',
            onPressed: () => context.push('/community/new'),
            icon: const Icon(Icons.add, color: AppColors.textPrimary),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FilterChips(
            selected: _filter,
            counts: loaded
                ? {
                    _Filter.all: items.length,
                    _Filter.pending: s.pendingCount,
                    _Filter.approved:
                        items.where((r) => r.status == RecipeStatus.approved).length,
                    _Filter.rejected: s.rejectedCount,
                  }
                : null,
            onSelected: (f) => setState(() => _filter = f),
          ),
          Expanded(
            child: switch (status) {
              MyRecipesStatus.idle || MyRecipesStatus.loading => const _LoadingList(),
              MyRecipesStatus.error => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _Message(
                  icon: Icons.wifi_off,
                  iconColor: AppColors.textMuted,
                  iconBackground: AppColors.surfaceVariant,
                  title: 'Không tải được Món của tôi',
                  message: 'Kiểm tra kết nối rồi thử lại.',
                  action: 'Thử lại',
                  onAction: () => unawaited(s.ensureLoaded()),
                  ),
                ),
              MyRecipesStatus.ready => RefreshIndicator(
                  color: AppColors.primaryDark,
                  onRefresh: _refresh,
                  child: _list(items),
                ),
            },
          ),
        ],
      ),
    );
  }

  Widget _list(List<MyRecipe> items) {
    final shown = items.where(_match).toList();
    final children = <Widget>[
      if (items.isEmpty)
        _Message(
          icon: Icons.restaurant,
          iconColor: AppColors.primaryDark,
          iconBackground: AppColors.primaryContainer,
          title: 'Bạn chưa đóng góp món nào',
          message: 'Chia sẻ món bạn hay nấu. Hệ thống tự tính dinh dưỡng từ nguyên liệu.',
          action: 'Đóng góp món đầu tiên',
          onAction: () => context.push('/community/new'),
        )
      else if (shown.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 24),
          child: Text('Không có món nào ở mục này',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textMuted)),
        ),
      for (final r in shown)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: MyRecipeTile(
            key: ValueKey(r.id),
            recipe: r,
            onOpen: () => context.push('/recipes/${r.id}'),
            onEdit: () => context.push('/community/${r.id}/edit'),
            onDelete: () => unawaited(_delete(r)),
          ),
        ),
      if (shown.any((r) => r.status == RecipeStatus.approved)) const _ApprovedNote(),
    ];
    return ListView(
      key: const Key('my-recipes-list'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
      children: children,
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.counts, required this.onSelected});

  final _Filter selected;

  /// null khi chưa tải xong: chip không kèm số.
  final Map<_Filter, int>? counts;
  final ValueChanged<_Filter> onSelected;

  static const _labels = {
    _Filter.all: 'Tất cả',
    _Filter.pending: 'Chờ duyệt',
    _Filter.approved: 'Đã duyệt',
    _Filter.rejected: 'Bị từ chối',
  };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
      child: Row(
        children: [
          for (final f in _Filter.values) ...[
            if (f != _Filter.all) const SizedBox(width: 8),
            _chip(f),
          ],
        ],
      ),
    );
  }

  Widget _chip(_Filter f) {
    final on = f == selected;
    final n = counts?[f];
    final label = n == null ? _labels[f]! : '${_labels[f]} ($n)';
    return Semantics(
      button: true,
      selected: on,
      child: InkWell(
        key: Key('filter-${f.name}'),
        onTap: () => onSelected(f),
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? AppColors.primaryContainer : AppColors.surface,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: on ? AppColors.primaryOutline : AppColors.outlineStrong),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                  color: on ? AppColors.primaryDark : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ApprovedNote extends StatelessWidget {
  const _ApprovedNote();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, size: 20, color: AppColors.textMuted),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Món đã duyệt không sửa hay xoá được. Muốn đổi, hãy tạo món mới.',
                style: TextStyle(fontSize: 14, color: AppColors.textMuted),
              ),
            ),
          ],
        ),
      );
}

/// 3 thẻ xám tĩnh (mon-cua-toi-04).
class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) {
    Widget card() => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.outline),
          ),
          child: const Row(
            children: [
              SkeletonBox(width: 64, height: 64, radius: 12),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FractionallySizedBox(widthFactor: 0.85, child: SkeletonBox(height: 16, radius: 8)),
                    SizedBox(height: 8),
                    SkeletonBox(width: 80, height: 20, radius: 10),
                    SizedBox(height: 8),
                    FractionallySizedBox(widthFactor: 0.65, child: SkeletonBox(height: 12, radius: 6)),
                  ],
                ),
              ),
            ],
          ),
        );
    return ListView(
      key: const Key('my-recipes-loading'),
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
      children: [card(), card(), card()],
    );
  }
}

/// Khung trắng giữa màn: trống hoặc lỗi tải (giống segment Cộng đồng).
class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.message,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String message;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(0, 4, 0, 0),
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
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const SizedBox(height: 8),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: AppColors.textMuted)),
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
                  child: Text(action),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
