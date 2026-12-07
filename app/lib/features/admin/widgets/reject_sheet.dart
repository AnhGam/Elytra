import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/recipes/widgets/sheet_frame.dart';

/// Lý do nhanh khi từ chối món (admin-06).
const kRejectReasons = [
  'Không phải món ăn',
  'Khối lượng nguyên liệu chưa hợp lý',
  'Thiếu hoặc sai bước nấu',
  'Ảnh không phù hợp',
  'Trùng món đã có',
];

/// Độ dài lý do (sau khi trim) DB chấp nhận.
const kRejectReasonMin = 5;
const kRejectReasonMax = 500;

/// Ghép lý do nhanh vào ô: ô trống thì điền [chip], có chữ thì thêm "; " rồi [chip].
String appendReason(String current, String chip) =>
    current.trim().isEmpty ? chip : '${current.trimRight()}; $chip';

/// Sheet "Từ chối món"; trả lý do đã trim, hoặc null nếu huỷ.
Future<String?> showRejectSheet(BuildContext context) =>
    showAppSheet<String>(context, (_) => const RejectSheet());

class RejectSheet extends StatefulWidget {
  const RejectSheet({super.key});

  @override
  State<RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<RejectSheet> {
  final _reason = TextEditingController();

  @override
  void initState() {
    super.initState();
    _reason.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _pick(String chip) {
    if (_reason.text.contains(chip)) return;
    var next = appendReason(_reason.text, chip);
    if (next.length > kRejectReasonMax) next = next.substring(0, kRejectReasonMax);
    _reason.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = _reason.text.trim();
    final valid = trimmed.length >= kRejectReasonMin && trimmed.length <= kRejectReasonMax;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 8),
                  width: 32,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outlineStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Từ chối món',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Chọn lý do nhanh hoặc tự viết. Người gửi sửa xong có thể gửi lại.',
                style: TextStyle(fontSize: 15, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  for (final c in kRejectReasons)
                    _ReasonChip(
                      label: c,
                      selected: _reason.text.contains(c),
                      onTap: () => _pick(c),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Lý do',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('reject-reason'),
                controller: _reason,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [LengthLimitingTextInputFormatter(kRejectReasonMax)],
                style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Viết lý do để người gửi biết cần sửa gì',
                  hintStyle: const TextStyle(color: AppColors.placeholder),
                  contentPadding: const EdgeInsets.all(14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.outlineStrong),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primaryDark, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Tối thiểu 5 ký tự. Người gửi sẽ thấy lý do này.',
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                  ),
                  Text(
                    '${_reason.text.length} / $kRejectReasonMax',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryDark,
                        side: const BorderSide(color: AppColors.outlineStrong),
                        minimumSize: const Size.fromHeight(52),
                        shape: const StadiumBorder(),
                        textStyle:
                            const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      child: const Text('Huỷ'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: valid ? () => Navigator.of(context).pop(trimmed) : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: AppColors.surface,
                        disabledBackgroundColor: AppColors.errorContainer,
                        disabledForegroundColor: AppColors.surface,
                        minimumSize: const Size.fromHeight(52),
                        shape: const StadiumBorder(),
                        textStyle:
                            const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      child: const Text('Từ chối món'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReasonChip extends StatelessWidget {
  const _ReasonChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.primaryDark : AppColors.textSecondary;
    // Chip cao 40, vùng chạm cao 48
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
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: ShapeDecoration(
                color: selected ? AppColors.primaryContainer : AppColors.surface,
                shape: StadiumBorder(
                  side: BorderSide(
                      color: selected ? AppColors.primaryOutline : AppColors.outlineStrong),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    Icon(Icons.check, size: 16, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        color: fg,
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
}
