import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/draft_nutrition.dart';
import 'package:elytra/features/community/draft_rules.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/recipes/widgets/sheet_frame.dart';

final _inputFmt = NumberFormat('0.##', 'vi');

/// Chip lượng nhanh.
const kQuickAmounts = [50, 100, 200, 500];

/// Đọc số người dùng gõ: chấp nhận cả "1,5" và "1.5".
double? parseAmount(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

/// Sheet nhập lượng (form-06). Trả nguyên liệu đã có lượng / đơn vị, huỷ thì null.
Future<DraftIngredient?> showAmountSheet(
  BuildContext context, {
  required DraftIngredient initial,
  required bool editing,
}) {
  return showAppSheet<DraftIngredient>(
    context,
    (_) => AmountSheet(initial: initial, editing: editing),
  );
}

class AmountSheet extends StatefulWidget {
  const AmountSheet({super.key, required this.initial, required this.editing});

  final DraftIngredient initial;

  /// true: sửa dòng đã có (nút "Lưu thay đổi").
  final bool editing;

  @override
  State<AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<AmountSheet> {
  late final TextEditingController _amount;
  late IngredientUnit _unit;

  @override
  void initState() {
    super.initState();
    final a = widget.initial.amount;
    _amount = TextEditingController(text: a > 0 ? _inputFmt.format(a) : '');
    _unit = widget.initial.unit;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _setAmount(num v) {
    final t = _inputFmt.format(v);
    _amount.value = TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.initial;
    final value = parseAmount(_amount.text);
    final error = _amount.text.trim().isEmpty ? null : validateAmount(value);
    final valid = validateAmount(value) == null;
    final preview = i.copyWith(amount: valid ? value : 0, unit: _unit);
    final g = gramsOf(preview) / 100;
    final p = i.per100;
    String macros(double k, double pr, double c, double f) =>
        '${formatKcal(k)} kcal · P ${formatGram(pr)} · C ${formatGram(c)} · F ${formatGram(f)} g';

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 16),
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.water_drop_outlined,
                      size: 20, color: AppColors.textMuted),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(i.name,
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary)),
                      Text('${macros(p.kcal, p.proteinG, p.carbsG, p.fatG)} / 100 g',
                          style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Label('Khối lượng'),
                      TextField(
                        key: const Key('amount-field'),
                        controller: _amount,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                          LengthLimitingTextInputFormatter(7),
                        ],
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
                        decoration: amountDecoration(error: error),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 126,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Label('Đơn vị'),
                      _UnitToggle(value: _unit, onChanged: (u) => setState(() => _unit = u)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                for (final q in kQuickAmounts)
                  ActionChip(
                    key: Key('quick-$q'),
                    label: Text('$q ${_unit.name}'),
                    onPressed: () => _setAmount(q),
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.outlineStrong),
                    shape: const StadiumBorder(),
                    labelStyle: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              key: const Key('amount-preview'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryOutline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '≈ ${macros(g * p.kcal, g * p.proteinG, g * p.carbsG, g * p.fatG)}',
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Khối lượng phần ăn được, đã sơ chế. ml được đổi ra gam theo tỷ trọng.',
                    style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: valid
                    ? () => Navigator.of(context)
                        .pop(i.copyWith(amount: value, unit: _unit))
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryDark,
                  disabledBackgroundColor: AppColors.primaryDisabled,
                  foregroundColor: AppColors.surface,
                  disabledForegroundColor: AppColors.surface,
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                child: Text(widget.editing ? 'Lưu thay đổi' : 'Thêm vào công thức'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

InputDecoration amountDecoration({String? error}) => InputDecoration(
      filled: true,
      fillColor: AppColors.surface,
      errorText: error,
      errorMaxLines: 2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.outlineStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
    );

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
      );
}

/// Nút chọn g / ml (nền nhạt, đoạn đang chọn nền xanh nhạt).
class _UnitToggle extends StatelessWidget {
  const _UnitToggle({required this.value, required this.onChanged});

  final IngredientUnit value;
  final ValueChanged<IngredientUnit> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          for (final u in IngredientUnit.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: u == value,
                // Vùng chạm cao 48, nền đoạn đang chọn thụt vào 3 px
                child: InkWell(
                  key: Key('unit-${u.name}'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onChanged(u),
                  child: Container(
                    margin: const EdgeInsets.all(3),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: u == value ? AppColors.primaryContainer : null,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      u.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: u == value ? FontWeight.w700 : FontWeight.w500,
                        color: u == value ? AppColors.textPrimary : AppColors.textMuted,
                      ),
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
