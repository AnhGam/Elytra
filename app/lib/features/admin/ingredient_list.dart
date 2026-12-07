import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/admin/admin_repository.dart';
import 'package:elytra/features/admin/widgets/admin_ingredient_row.dart';
import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/recipes/recipe_text.dart';
import 'package:elytra/features/recipes/widgets/skeletons.dart';

/// Lọc theo trạng thái [active] và từ khoá [query] (không dấu, không phân biệt
/// hoa thường; khớp tên Việt, tên Anh hoặc mã). Giữ thứ tự của [all].
List<AdminIngredient> filterIngredients(
  List<AdminIngredient> all, {
  required String query,
  required bool active,
}) {
  final q = removeDiacritics(query.trim());
  return [
    for (final i in all)
      if (i.isActive == active &&
          (q.isEmpty ||
              removeDiacritics(i.nameVi).contains(q) ||
              removeDiacritics(i.nameEn ?? '').contains(q) ||
              i.code.toLowerCase().contains(q)))
        i,
  ];
}

/// Kết quả form nguyên liệu trả về danh sách.
sealed class IngredientFormResult {
  const IngredientFormResult(this.name);
  final String name;
}

class IngredientSaved extends IngredientFormResult {
  const IngredientSaved(super.name);
}

class IngredientDeleted extends IngredientFormResult {
  const IngredientDeleted(super.name);
}

/// Đang được công thức / nhật ký dùng nên chỉ bị tắt.
class IngredientDeactivated extends IngredientFormResult {
  const IngredientDeactivated(super.name, this.id);
  final String id;
}

enum _Status { loading, ready, error }

/// Segment Nguyên liệu (admin-09, admin-12): tải hết một lần, tìm ở app,
/// chip Đang dùng / Đã tắt, công tắc bật / tắt đổi ngay, nút "+ Thêm".
class IngredientList extends StatefulWidget {
  const IngredientList({super.key, this.repo});

  /// Mặc định [adminRepo].
  final AdminRepository? repo;

  @override
  State<IngredientList> createState() => _IngredientListState();
}

class _IngredientListState extends State<IngredientList> {
  AdminRepository get _repo => widget.repo ?? adminRepo;

  _Status _status = _Status.loading;
  List<AdminIngredient> _all = const [];
  Map<int, String> _categories = const {};
  final _search = TextEditingController();
  bool _showActive = true;

  /// Dòng vừa bật / tắt: vẫn hiện trong bộ lọc hiện tại tới khi đổi bộ lọc,
  /// để dòng không biến mất ngay dưới tay (admin-12).
  final Set<String> _sticky = {};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _markNotAdmin() =>
      context.getInheritedWidgetOfExactType<AdminScope>()?.notifier?.markNotAdmin();

  Future<void> _load({bool keep = false}) async {
    if (!keep) setState(() => _status = _Status.loading);
    try {
      final results = await Future.wait([_repo.ingredients(), _repo.categories()]);
      if (!mounted) return;
      setState(() {
        _all = results[0] as List<AdminIngredient>;
        _categories = {for (final c in results[1] as List<IngredientCategory>) c.id: c.name};
        _status = _Status.ready;
      });
    } on Forbidden {
      if (mounted) _markNotAdmin();
    } catch (_) {
      if (!mounted) return;
      if (keep && _status == _Status.ready) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Không tải lại được. Thử lại sau')));
      } else {
        setState(() => _status = _Status.error);
      }
    }
  }

  void _replace(AdminIngredient i) => _all = [for (final x in _all) x.id == i.id ? i : x];

  Future<void> _toggle(AdminIngredient i, bool active) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _sticky.add(i.id);
      _replace(i.copyWith(isActive: active));
    });
    try {
      await _repo.setActive(i.id, active);
    } catch (e) {
      if (!mounted) return;
      // Trả lại như cũ
      setState(() => _replace(i));
      if (e is Forbidden) {
        _markNotAdmin();
        return;
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            active
                ? 'Không bật được “${i.nameVi}”. Thử lại sau'
                : 'Không tắt được “${i.nameVi}”. Thử lại sau',
          ),
        ),
      );
    }
  }

  void _setFilter({bool? active}) {
    setState(() {
      if (active != null) _showActive = active;
      _sticky.clear();
    });
  }

  Future<void> _openForm(AdminIngredient? i) async {
    final res = await context.push<IngredientFormResult>(
      i == null ? '/admin/ingredients/new' : '/admin/ingredients/${i.id}',
      extra: i,
    );
    if (!mounted || res == null) return;
    final messenger = ScaffoldMessenger.of(context);
    switch (res) {
      case IngredientSaved(:final name):
        messenger.showSnackBar(SnackBar(content: Text('Đã lưu “$name”')));
      case IngredientDeleted(:final name):
        messenger.showSnackBar(SnackBar(content: Text('Đã xoá “$name”')));
      case IngredientDeactivated(:final name, :final id):
        // Cập nhật ngay dòng thành Đã tắt, vẫn hiện trong bộ lọc hiện tại
        final old = _all.where((x) => x.id == id).firstOrNull;
        if (old != null) {
          setState(() {
            _sticky.add(id);
            _replace(old.copyWith(isActive: false));
          });
        }
        messenger.showSnackBar(
          SnackBar(
            content: Text('$name đang được dùng nên đã chuyển sang tắt'),
            action: SnackBarAction(
              label: 'Đóng',
              textColor: AppColors.primaryContainer,
              onPressed: messenger.hideCurrentSnackBar,
            ),
          ),
        );
    }
    await _load(keep: true);
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _all.where((i) => i.isActive).length;
    final shown = [
      for (final i in _all)
        if (_sticky.contains(i.id) ||
            filterIngredients([i], query: _search.text, active: _showActive).isNotEmpty)
          i,
    ];
    return Stack(
      children: [
        RefreshIndicator(
          color: AppColors.primaryDark,
          onRefresh: () => _load(keep: true),
          child: ListView(
            key: const Key('ingredient-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
            children: [
              TextField(
                key: const Key('ingredient-search'),
                controller: _search,
                onChanged: (_) => _setFilter(),
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Tìm nguyên liệu',
                  hintStyle: const TextStyle(color: AppColors.placeholder),
                  prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.outlineStrong),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.primaryDark, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  _FilterChip(
                    key: const Key('filter-active'),
                    label: _status == _Status.ready ? 'Đang dùng ($activeCount)' : 'Đang dùng',
                    selected: _showActive,
                    onTap: () => _setFilter(active: true),
                  ),
                  _FilterChip(
                    key: const Key('filter-inactive'),
                    label: _status == _Status.ready
                        ? 'Đã tắt (${_all.length - activeCount})'
                        : 'Đã tắt',
                    selected: !_showActive,
                    onTap: () => _setFilter(active: false),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...switch (_status) {
                _Status.loading => [
                  for (var k = 0; k < 4; k++)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: SkeletonBox(height: 76, radius: 16),
                    ),
                ],
                _Status.error => [
                  _Message(
                    title: 'Không tải được nguyên liệu',
                    message: 'Kiểm tra kết nối rồi thử lại.',
                    action: 'Thử lại',
                    onAction: () => unawaited(_load()),
                  ),
                ],
                _Status.ready when shown.isEmpty => [
                  _Message(
                    title: _search.text.trim().isEmpty
                        ? (_showActive
                              ? 'Chưa có nguyên liệu đang dùng'
                              : 'Không có nguyên liệu đã tắt')
                        : 'Không tìm thấy nguyên liệu',
                    message: _search.text.trim().isEmpty
                        ? 'Bấm "Thêm" để tạo nguyên liệu mới.'
                        : 'Thử từ khoá khác, tên tiếng Anh hoặc mã (vd. A00012).',
                  ),
                ],
                _Status.ready => [
                  for (final i in shown)
                    Padding(
                      key: ValueKey(i.id),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AdminIngredientRow(
                        ingredient: i,
                        categoryName: _categories[i.categoryId],
                        onToggle: (v) => unawaited(_toggle(i, v)),
                        onTap: () => unawaited(_openForm(i)),
                      ),
                    ),
                ],
              },
            ],
          ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: SafeArea(
            child: FloatingActionButton.extended(
              heroTag: 'add-ingredient',
              onPressed: () => unawaited(_openForm(null)),
              backgroundColor: AppColors.primaryDark,
              foregroundColor: AppColors.surface,
              icon: const Icon(Icons.add),
              label: const Text(
                'Thêm',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: ShapeDecoration(
                color: selected ? AppColors.primaryContainer : AppColors.surface,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: selected ? AppColors.primaryOutline : AppColors.outlineStrong,
                  ),
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.primaryDark : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.message, this.action, this.onAction});

  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        children: [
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
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                foregroundColor: AppColors.surface,
                minimumSize: const Size(160, 48),
                shape: const StadiumBorder(),
              ),
              child: Text(action!),
            ),
          ],
        ],
      ),
    );
  }
}
