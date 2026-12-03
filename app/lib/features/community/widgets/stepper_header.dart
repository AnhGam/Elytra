import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';

const kSubmitStepLabels = ['Thông tin', 'Nguyên liệu', 'Cách làm'];

/// Thanh 3 bước của form đóng góp; bấm một bước để nhảy tới bước đó.
class StepperHeader extends StatelessWidget {
  const StepperHeader({super.key, required this.current, required this.onTap});

  /// 0–2.
  final int current;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
        child: Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _StepItem(index: i, current: current, onTap: onTap)),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepItem extends StatelessWidget {
  const _StepItem({required this.index, required this.current, required this.onTap});

  final int index;
  final int current;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final done = index < current;
    final active = index == current;
    final label = kSubmitStepLabels[index];
    final Widget badge;
    if (done) {
      badge = Container(
        width: 20,
        height: 20,
        decoration: const BoxDecoration(
            color: AppColors.primaryContainer, shape: BoxShape.circle),
        child: const Icon(Icons.check, size: 13, color: AppColors.primaryDark),
      );
    } else {
      badge = Container(
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.primaryDark : AppColors.surface,
          shape: BoxShape.circle,
          border: active ? null : Border.all(color: AppColors.outlineStrong),
        ),
        child: Text(
          '${index + 1}',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? AppColors.surface : AppColors.textMuted,
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      selected: active,
      label: 'Bước ${index + 1}: $label',
      excludeSemantics: true,
      child: InkWell(
        key: Key('step-tab-$index'),
        onTap: onTap == null ? null : () => onTap!(index),
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 4,
                decoration: BoxDecoration(
                  color: index <= current ? AppColors.primary : AppColors.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  badge,
                  const SizedBox(width: 4),
                  // Màn hẹp (360) chữ "Nguyên liệu" thiếu vài px: thu nhỏ thay vì cắt
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                          color: active
                              ? AppColors.textPrimary
                              : done
                                  ? AppColors.primaryDark
                                  : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}
