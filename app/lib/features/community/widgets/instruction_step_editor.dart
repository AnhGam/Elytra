import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/draft_rules.dart';

/// Danh sách bước nấu kéo-thả (form-07): số thứ tự, tiêu đề tuỳ chọn, mô tả, xoá.
/// [errors] dùng khoá `instructions.<i>.title` / `instructions.<i>.description`.
class InstructionStepEditor extends StatefulWidget {
  const InstructionStepEditor({
    super.key,
    required this.steps,
    required this.errors,
    required this.onChanged,
    required this.onRemove,
    required this.onReorder,
    this.enabled = true,
  });

  final List<DraftStep> steps;
  final Map<String, String> errors;
  final void Function(int index, DraftStep step) onChanged;
  final ValueChanged<int> onRemove;

  /// Theo quy ước `ReorderableListView.onReorderItem` ([to] là vị trí cuối cùng).
  final void Function(int from, int to) onReorder;
  final bool enabled;

  @override
  State<InstructionStepEditor> createState() => _InstructionStepEditorState();
}

class _InstructionStepEditorState extends State<InstructionStepEditor> {
  /// Ô nhập theo `DraftStep.key` (giữ con trỏ khi kéo đổi chỗ).
  final _titles = <int, TextEditingController>{};
  final _descs = <int, TextEditingController>{};

  TextEditingController _ctl(Map<int, TextEditingController> m, int key, String text) {
    final c = m.putIfAbsent(key, () => TextEditingController(text: text));
    if (c.text != text) c.text = text;
    return c;
  }

  @override
  void didUpdateWidget(InstructionStepEditor old) {
    super.didUpdateWidget(old);
    final keys = {for (final s in widget.steps) s.key};
    for (final m in [_titles, _descs]) {
      m.removeWhere((k, c) {
        if (keys.contains(k)) return false;
        c.dispose();
        return true;
      });
    }
  }

  @override
  void dispose() {
    for (final c in [..._titles.values, ..._descs.values]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.steps;
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      itemCount: steps.length,
      onReorderItem: widget.onReorder,
      proxyDecorator: (child, _, _) => Material(
        color: Colors.transparent,
        elevation: 4,
        borderRadius: BorderRadius.circular(16),
        child: child,
      ),
      itemBuilder: (context, i) {
        final s = steps[i];
        return Padding(
          key: ValueKey(s.key),
          padding: const EdgeInsets.only(bottom: 12),
          child: _StepCard(
            index: i,
            title: _ctl(_titles, s.key, s.title),
            description: _ctl(_descs, s.key, s.description),
            titleError: widget.errors['instructions.$i.title'],
            descError: widget.errors['instructions.$i.description'],
            enabled: widget.enabled,
            canRemove: steps.length > 1,
            onTitle: (v) => widget.onChanged(i, s.copyWith(title: v)),
            onDescription: (v) => widget.onChanged(i, s.copyWith(description: v)),
            onRemove: () => widget.onRemove(i),
          ),
        );
      },
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.index,
    required this.title,
    required this.description,
    required this.titleError,
    required this.descError,
    required this.enabled,
    required this.canRemove,
    required this.onTitle,
    required this.onDescription,
    required this.onRemove,
  });

  final int index;
  final TextEditingController title;
  final TextEditingController description;
  final String? titleError;
  final String? descError;
  final bool enabled;
  final bool canRemove;
  final ValueChanged<String> onTitle;
  final ValueChanged<String> onDescription;
  final VoidCallback onRemove;

  static InputDecoration _bare(String hint) => InputDecoration(
        isDense: true,
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: 4),
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textMuted),
      );

  @override
  Widget build(BuildContext context) {
    final n = index + 1;
    final bad = titleError != null || descError != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(0, 8, 4, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bad ? AppColors.error : AppColors.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ReorderableDragStartListener(
            index: index,
            enabled: enabled,
            child: Semantics(
              container: true,
              label: 'Kéo để đổi thứ tự bước $n',
              child: const SizedBox(
                width: 40,
                height: 48,
                child: Icon(Icons.drag_indicator, size: 20, color: AppColors.textSubtle),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                  color: AppColors.primaryContainer, shape: BoxShape.circle),
              child: Text('$n',
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: Key('step-title-$index'),
                    controller: title,
                    enabled: enabled,
                    maxLength: DraftLimits.stepTitleMax,
                    onChanged: onTitle,
                    textInputAction: TextInputAction.next,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary),
                    decoration: _bare('Tiêu đề (tuỳ chọn)').copyWith(counterText: ''),
                  ),
                  if (titleError != null) _Error(titleError!),
                  TextField(
                    key: Key('step-desc-$index'),
                    controller: description,
                    enabled: enabled,
                    maxLines: null,
                    minLines: 1,
                    maxLength: DraftLimits.stepDescMax,
                    onChanged: onDescription,
                    style: const TextStyle(
                        fontSize: 15, height: 20 / 15, color: AppColors.textSecondary),
                    decoration: _bare('Mô tả bước nấu').copyWith(counterText: ''),
                  ),
                  if (descError != null) _Error(descError!),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Xoá bước $n',
            onPressed: enabled && canRemove ? onRemove : null,
            icon: const Icon(Icons.delete_outline, size: 22),
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _Error extends StatelessWidget {
  const _Error(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 4),
        child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.error)),
      );
}
