import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';

const chatMaxLength = 500;
const _counterFrom = 450;

/// Ô nhập dính đáy: Thường, Có chữ (viền `primary`, nút gửi bật), Khoá (429 / chưa có hồ sơ).
/// Tối đa 500 ký tự; từ 450 hiện bộ đếm "480/500".
class ChatInput extends StatefulWidget {
  const ChatInput({
    super.key,
    required this.controller,
    required this.canSend,
    required this.onSend,
    this.lockedText,
  });

  final TextEditingController controller;

  /// false khi đang chờ trả lời: vẫn gõ được nhưng nút gửi tắt.
  final bool canSend;
  final void Function(String text) onSend;

  /// Khác null thì ô nhập ở biến thể Khoá với chữ này ("Thử lại sau 11:48").
  final String? lockedText;

  @override
  State<ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends State<ChatInput> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(ChatInput old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _focus.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  bool get _hasText => widget.controller.text.trim().isNotEmpty;

  void _submit() {
    if (!widget.canSend || !_hasText) return;
    widget.onSend(widget.controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final locked = widget.lockedText;
    final enabled = locked == null && widget.canSend && _hasText;
    final Widget field;
    if (locked != null) {
      field = Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock, size: 18, color: AppColors.textMuted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                locked,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  height: 22 / 15,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      final focused = _focus.hasFocus || _hasText;
      field = TextField(
        controller: widget.controller,
        focusNode: _focus,
        maxLength: chatMaxLength,
        minLines: 1,
        maxLines: 4,
        textInputAction: TextInputAction.send,
        onSubmitted: (_) => _submit(),
        style: const TextStyle(
          fontSize: 15,
          height: 22 / 15,
          color: AppColors.textPrimary,
        ),
        buildCounter:
            (_, {required currentLength, required isFocused, maxLength}) =>
                currentLength < _counterFrom
                ? null
                : Text(
                    '$currentLength/$chatMaxLength',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
        decoration: InputDecoration(
          hintText: 'Nhập điều bạn muốn ăn…',
          hintStyle: const TextStyle(color: AppColors.textMuted),
          filled: true,
          fillColor: AppColors.background,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 13,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: focused
                ? const BorderSide(color: AppColors.primary, width: 1.5)
                : BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: field),
          const SizedBox(width: 8),
          Padding(
            // Canh nút với ô nhập khi bộ đếm hiện bên dưới
            padding: EdgeInsets.only(
              bottom:
                  locked == null &&
                      widget.controller.text.length >= _counterFrom
                  ? 22
                  : 0,
            ),
            child: Semantics(
              button: true,
              label: 'Gửi',
              child: Material(
                color: enabled
                    ? AppColors.primaryDark
                    : AppColors.primaryDisabled,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: enabled ? _submit : null,
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(Icons.send, size: 20, color: AppColors.surface),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
