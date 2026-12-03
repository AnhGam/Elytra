import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';

final _gram1 = NumberFormat('#,##0.0', 'vi');

/// Màn "Đã gửi!" (form-09): số server tính mỗi phần và dị ứng tự gắn.
/// [partial]: dựng lại sau lỗi mạng, chỉ biết kcal nên ẩn P/C/F và dị ứng.
class SubmittedScreen extends StatelessWidget {
  const SubmittedScreen({
    super.key,
    required this.result,
    required this.title,
    this.partial = false,
  });

  final SubmitResult result;

  /// Tiêu đề thanh trên ("Đóng góp công thức" / "Sửa công thức").
  final String title;
  final bool partial;

  @override
  Widget build(BuildContext context) {
    final r = result;
    final allergens = RecipeScope.maybeOf(context)?.allergens ?? const [];
    final names = [
      for (final id in r.allergenIds)
        for (final a in allergens)
          if (a.id == id) a.nameVi,
    ];
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        automaticallyImplyLeading: false,
        titleSpacing: 4,
        leading: IconButton(
          tooltip: 'Đóng',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.close, color: AppColors.textPrimary),
        ),
        title: Text(title,
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        children: [
          Center(
            child: Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                  color: AppColors.primaryContainer, shape: BoxShape.circle),
              child: const Icon(Icons.check_circle, size: 48, color: AppColors.primaryDark),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Đã gửi!',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          const Text(
            'Công thức đang chờ quản trị viên duyệt. Kết quả sẽ hiện trong Món của tôi.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, height: 20 / 15, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Hệ thống đã tính · 1 phần',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted)),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(formatKcal(r.kcal),
                        style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                    const SizedBox(width: 6),
                    const Text('kcal',
                        style: TextStyle(fontSize: 15, color: AppColors.textMuted)),
                  ],
                ),
                if (!partial) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _chip('P', r.proteinG, AppColors.proteinContainer,
                          AppColors.onProteinContainer, AppColors.proteinOutline),
                      _chip('C', r.carbsG, AppColors.carbsContainer,
                          AppColors.onCarbsContainer, AppColors.carbsOutline),
                      _chip('F', r.fatG, AppColors.fatContainer, AppColors.onFatContainer,
                          AppColors.fatOutline),
                    ],
                  ),
                  if (names.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final n in names) _allergen(n),
                        const Text('tự gắn từ nguyên liệu',
                            style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                      ],
                    ),
                  ],
                ],
              ],
            ),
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: () => context.pushReplacement('/my-recipes'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryDark,
                      foregroundColor: AppColors.surface,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    child: const Text('Xem Món của tôi'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => context.go('/recipes?view=community'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                      side: const BorderSide(color: AppColors.outlineStrong),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    child: const Text('Về Cộng đồng'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _chip(String l, double v, Color bg, Color fg, Color border) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: border),
        ),
        child: Text('$l ${_gram1.format(v)} g',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg)),
      );

  static Widget _allergen(String name) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.errorContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber_rounded, size: 14, color: AppColors.onErrorContainer),
            const SizedBox(width: 4),
            Text('Có ${name.toLowerCase()}',
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onErrorContainer)),
          ],
        ),
      );
}
