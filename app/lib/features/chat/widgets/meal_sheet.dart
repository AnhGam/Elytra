import 'package:flutter/material.dart';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/core/theme.dart';
import 'package:elytra/features/chat/chat_models.dart';
import 'package:elytra/features/home/widgets/meal_card.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/recipes/widgets/skeletons.dart';

/// Sheet "Gợi ý cho bữa nào?" (khung 15); trả bữa đã chọn hoặc null.
/// [subtitles]: dòng phụ cố định ("Đã ghi 410 kcal" cho bữa đã ghi).
/// [estimates]: ngân sách bữa chưa ghi đang tải; xong thì "Khoảng 612 kcal",
/// đang tải thì khối tĩnh, lỗi (null) thì bỏ dòng phụ.
Future<MealType?> showMealSheet(
  BuildContext context, {
  required MealType current,
  required Map<MealType, String> subtitles,
  Map<MealType, Future<MealBudget?>> estimates = const {},
}) {
  return showModalBottomSheet<MealType>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => MealSheet(
      current: current,
      subtitles: subtitles,
      estimates: estimates,
    ),
  );
}

class MealSheet extends StatelessWidget {
  const MealSheet({
    super.key,
    required this.current,
    required this.subtitles,
    this.estimates = const {},
  });

  final MealType current;
  final Map<MealType, String> subtitles;
  final Map<MealType, Future<MealBudget?>> estimates;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outlineStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              'Gợi ý cho bữa nào?',
              style: TextStyle(
                fontSize: 19,
                height: 26 / 19,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          for (final m in MealType.values) ...[
            const SizedBox(height: 8),
            _MealRow(
              meal: m,
              selected: m == current,
              subtitle: subtitles[m],
              estimate: estimates[m],
              onTap: () => Navigator.of(context).pop(m),
            ),
          ],
        ],
      ),
    );
  }
}

class _MealRow extends StatelessWidget {
  const _MealRow({
    required this.meal,
    required this.selected,
    required this.subtitle,
    required this.estimate,
    required this.onTap,
  });

  final MealType meal;
  final bool selected;
  final String? subtitle;
  final Future<MealBudget?>? estimate;
  final VoidCallback onTap;

  static const _subStyle = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  Widget? _sub() {
    final s = subtitle;
    if (s != null) return Text(s, style: _subStyle);
    final f = estimate;
    if (f == null) return null;
    return FutureBuilder<MealBudget?>(
      future: f,
      builder: (_, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 2),
            child: SkeletonBox(width: 96, height: 12),
          );
        }
        final target = snap.data?.targetKcal;
        if (target == null) return const SizedBox.shrink();
        return Text('Khoảng ${formatKcal(target)} kcal', style: _subStyle);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primarySurface : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
          child: Row(
            children: [
              MealIcon(type: meal),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bữa ${meal.labelVi}',
                      style: TextStyle(
                        fontSize: 15,
                        height: 22 / 15,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    ?_sub(),
                  ],
                ),
              ),
              if (selected)
                const Icon(Icons.check, size: 22, color: AppColors.primaryDark),
            ],
          ),
        ),
      ),
    );
  }
}
