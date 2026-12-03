import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  State<InstructionStepEditor> createState() => InstructionStepEditorState();
}

class InstructionStepEditorState extends State<InstructionStepEditor> {
  // Ô nhập và khung của mỗi bước sống theo `DraftStep.key` (không theo vị trí),
  // tạo ngoài build nên kéo đổi chỗ không tạo lại ô nhập.
  final _titles = <int, TextEditingController>{};
  final _descs = <int, TextEditingController>{};
  final _cards = <int, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    _syncControllers();
  }

  @override
  void didUpdateWidget(InstructionStepEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncControllers();
  }

  /// Tạo ô nhập cho bước mới, bỏ ô của bước đã xoá. Chỉ ghi chữ khi nháp khác ô
  /// (vd. vừa tải nháp); ô người dùng đang gõ thì nháp luôn trùng nên không đụng.
  void _syncControllers() {
    final keys = <int>{};
    for (final s in widget.steps) {
      keys.add(s.key);
      _put(_titles, s.key, s.title);
      _put(_descs, s.key, s.description);
      _cards.putIfAbsent(s.key, GlobalKey.new);
    }
    for (final m in [_titles, _descs]) {
      m.removeWhere((k, c) {
        if (keys.contains(k)) return false;
        c.dispose();
        return true;
      });
    }
    _cards.removeWhere((k, _) => !keys.contains(k));
  }

  static void _put(Map<int, TextEditingController> m, int key, String text) {
    final c = m[key];
    if (c == null) {
      m[key] = TextEditingController(text: text);
    } else if (c.text != text) {
      c.text = text;
    }
  }

  /// Cuộn tới thẻ của bước thứ [index] (vd. bước đang có lỗi).
  void reveal(int index) {
    if (index < 0 || index >= widget.steps.length) return;
    final ctx = _cards[widget.steps[index].key]?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(ctx,
        alignment: 0.1, duration: const Duration(milliseconds: 250));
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
      // Ô đang focus bị kéo đi thì lớp con trỏ / tay cầm chọn chữ (FollowerLayer)
      // vẽ trước ô (LeaderLayer) đã nằm trong lớp kéo → lỗi mỗi khung hình.
      onReorderStart: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      onReorderItem: widget.onReorder,
      // Bản đang kéo là ảnh tĩnh: không có ô nhập, không dùng chung controller
      proxyDecorator: (_, index, _) => Material(
        color: Colors.transparent,
        elevation: 4,
        borderRadius: BorderRadius.circular(16),
        child: _StepPreview(index: index, step: steps[index]),
      ),
      itemBuilder: (context, i) {
        final s = steps[i];
        return Padding(
          key: ValueKey(s.key),
          padding: const EdgeInsets.only(bottom: 12),
          child: _StepCard(
            key: _cards[s.key],
            index: i,
            stepKey: s.key,
            title: _titles[s.key]!,
            description: _descs[s.key]!,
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

const _titleStyle =
    TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
const _descStyle = TextStyle(fontSize: 15, height: 20 / 15, color: AppColors.textSecondary);
const _hintColor = TextStyle(color: AppColors.textMuted);
const _titleHint = 'Tên bước (tuỳ chọn), vd. Sơ chế';
const _descHint = 'Mô tả cách làm (bắt buộc)';

BoxDecoration _cardDecoration(bool bad) => BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: bad ? AppColors.error : AppColors.outline),
    );

const _handle = SizedBox(
  width: 40,
  height: 48,
  child: Icon(Icons.drag_indicator, size: 20, color: AppColors.textSubtle),
);

Widget _number(int n) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration:
            const BoxDecoration(color: AppColors.primaryContainer, shape: BoxShape.circle),
        child: Text('$n',
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
      ),
    );

/// Ảnh tĩnh của bước đang kéo.
class _StepPreview extends StatelessWidget {
  const _StepPreview({required this.index, required this.step});

  final int index;
  final DraftStep step;

  @override
  Widget build(BuildContext context) {
    final title = step.title.trim();
    final desc = step.description.trim();
    return Container(
      padding: const EdgeInsets.fromLTRB(0, 8, 52, 12),
      decoration: _cardDecoration(false),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _handle,
          _number(index + 1),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title.isEmpty ? _titleHint : title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: title.isEmpty ? _titleStyle.merge(_hintColor) : _titleStyle),
                  const SizedBox(height: 8),
                  Text(desc.isEmpty ? _descHint : desc,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: desc.isEmpty ? _descStyle.merge(_hintColor) : _descStyle),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    super.key,
    required this.index,
    required this.stepKey,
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

  /// `DraftStep.key`: khoá ổn định của ô nhập khi đổi chỗ.
  final int stepKey;
  final TextEditingController title;
  final TextEditingController description;
  final String? titleError;
  final String? descError;
  final bool enabled;
  final bool canRemove;
  final ValueChanged<String> onTitle;
  final ValueChanged<String> onDescription;
  final VoidCallback onRemove;

  // Không dùng maxLength: dù counterText rỗng, InputDecorator vẫn chừa một dòng
  // bộ đếm (~20 px) dưới ô, đẩy ô mô tả xa ô tên bước.
  // Gợi ý chỉ đặt khi ô trống: gợi ý dài xuống 2 dòng, InputDecorator luôn chừa
  // đủ chiều cao cho gợi ý kể cả khi đã có chữ.
  static InputDecoration _bare(String hint, EdgeInsets padding, String text) => InputDecoration(
        isDense: true,
        border: InputBorder.none,
        contentPadding: padding,
        hintText: text.isEmpty ? hint : null,
        hintMaxLines: 2,
        hintStyle: const TextStyle(color: AppColors.textMuted),
      );

  @override
  Widget build(BuildContext context) {
    final n = index + 1;
    return Container(
      padding: const EdgeInsets.fromLTRB(0, 8, 4, 12),
      decoration: _cardDecoration(titleError != null || descError != null),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ReorderableDragStartListener(
            index: index,
            enabled: enabled,
            child: Semantics(
              container: true,
              label: 'Kéo để đổi thứ tự bước $n',
              child: _handle,
            ),
          ),
          _number(n),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Tiêu đề ngắn: tối đa 2 dòng, chữ dài xuống dòng thay vì cuộn ngang
                  TextField(
                    key: ValueKey('step-title-$stepKey'),
                    controller: title,
                    enabled: enabled,
                    minLines: 1,
                    maxLines: 2,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(DraftLimits.stepTitleMax),
                    ],
                    onChanged: onTitle,
                    textInputAction: TextInputAction.next,
                    style: _titleStyle,
                    decoration: _bare(_titleHint, const EdgeInsets.only(top: 4), title.text),
                  ),
                  if (titleError != null) _Error(titleError!),
                  const SizedBox(height: 4),
                  // Mô tả: nhiều dòng, tự giãn theo nội dung
                  TextField(
                    key: ValueKey('step-desc-$stepKey'),
                    controller: description,
                    enabled: enabled,
                    minLines: 2,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(DraftLimits.stepDescMax),
                    ],
                    onChanged: onDescription,
                    style: _descStyle,
                    decoration: _bare(_descHint, const EdgeInsets.only(bottom: 4), description.text),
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
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.error),
            const SizedBox(width: 6),
            Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.error)),
            ),
          ],
        ),
      );
}
