import 'package:flutter/material.dart';

import 'package:elytra/core/meal_time.dart';
import 'package:elytra/core/theme.dart';
import 'package:elytra/features/meal_logs/diary_scope.dart';
import 'package:elytra/features/nutrition/nutrition_calculator.dart';
import 'package:elytra/features/nutrition/nutrition_repository.dart';
import 'package:elytra/features/onboarding/body_info.dart';
import 'package:elytra/features/onboarding/body_info_rules.dart';
import 'package:elytra/features/onboarding/steps/step5_target_weight.dart';
import 'package:elytra/features/profile/profile_labels.dart';
import 'package:elytra/features/profile/widgets/body_stats_card.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';

/// Sửa thể trạng (ca-nhan-03): 6 trường điền sẵn từ hồ sơ, thẻ so sánh calo
/// cũ → mới tính ngay bằng [NutritionCalculator]. Giới tính chỉ Nam / Nữ.
class EditBodyScreen extends StatefulWidget {
  const EditBodyScreen({super.key, this.save, this.now});

  /// Mặc định `nutritionRepo.save` (tiêm vào để test).
  final Future<void> Function(BodyInfo info)? save;

  /// Mặc định [vnNow]; dùng để biết "hôm nay" khi làm mới nhật ký.
  final DateTime Function()? now;

  @override
  State<EditBodyScreen> createState() => _EditBodyScreenState();
}

class _EditBodyScreenState extends State<EditBodyScreen> {
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();

  UserNutritionProfile? _initial;
  Gender? _gender;
  ActivityLevel? _activity;
  Goal? _goal;
  bool _inited = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    _inited = true;
    final p = RecipeScope.maybeOf(context)?.profile;
    _initial = p;
    // Hồ sơ 'other' (gender null) thì không chọn sẵn, bắt chọn lại trước khi lưu
    _gender = p?.gender;
    _activity = p?.activity;
    _goal = p?.goal;
    if (p?.age != null) _age.text = '${p!.age}';
    if (p?.heightCm != null) _height.text = profileDecimal.format(p!.heightCm);
    if (p?.weightKg != null) _weight.text = profileDecimal.format(p!.weightKg);
  }

  @override
  void dispose() {
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  static double? _parse(String s) =>
      double.tryParse(s.trim().replaceAll(',', '.'));

  int? get _ageValue {
    final v = int.tryParse(_age.text.trim());
    if (v == null || v < BodyInfoLimits.minAge || v > BodyInfoLimits.maxAge) return null;
    return v;
  }

  double? get _heightValue {
    final v = _parse(_height.text);
    if (v == null || v < BodyInfoLimits.minHeightCm || v > BodyInfoLimits.maxHeightCm) {
      return null;
    }
    return v;
  }

  double? get _weightValue {
    final v = _parse(_weight.text);
    if (v == null || v < BodyInfoLimits.minWeightKg || v > BodyInfoLimits.maxWeightKg) {
      return null;
    }
    return v;
  }

  /// Bản thể trạng mới; null khi còn trường lỗi hoặc chưa chọn.
  BodyInfo? get _draft {
    final g = _gender, a = _ageValue, h = _heightValue, w = _weightValue;
    final act = _activity, goal = _goal;
    if (g == null || a == null || h == null || w == null || act == null || goal == null) {
      return null;
    }
    return BodyInfo(gender: g, age: a, heightCm: h, weightKg: w, activity: act, goal: goal);
  }

  bool _changed(BodyInfo d) {
    final p = _initial;
    if (p == null) return true;
    return d.gender != p.gender ||
        d.age != p.age ||
        d.heightCm != p.heightCm ||
        d.weightKg != p.weightKg ||
        d.activity != p.activity ||
        d.goal != p.goal;
  }

  Future<void> _save(BodyInfo info) async {
    final catalog = RecipeScope.maybeOf(context);
    final diary = DiaryScope.maybeOf(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await (widget.save ?? (i) => nutritionRepo.save(i))(info);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Chưa lưu được, thử lại')),
      );
      return;
    }
    // Mục tiêu mới: làm mới hồ sơ, ngày hôm nay và các khoảng lịch sử đang cache.
    // Chạy nền; lỗi thì lần tải sau sẽ lấy lại.
    catalog?.refreshProfile().catchError((Object _) {});
    if (diary != null) {
      diary.refreshDay(isoDate((widget.now ?? vnNow)())).catchError((Object _) {});
      diary.refreshCachedHistory().catchError((Object _) {});
    }
    if (!mounted) return;
    nav.pop();
    messenger.showSnackBar(const SnackBar(content: Text('Đã cập nhật mục tiêu')));
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final canSave = draft != null && _changed(draft) && !_saving;
    final h = _heightValue, w = _weightValue;
    final lowBmi = h != null && w != null && bmi(h, w) < healthyBmiMin;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        shape: const Border(bottom: BorderSide(color: AppColors.outline)),
        title: const Text(
          'Sửa thể trạng',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        children: [
          const _Label('Giới tính'),
          _GenderPicker(
            value: _gender,
            onChanged: (g) => setState(() => _gender = g),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _NumberField(
                  fieldKey: const Key('age'),
                  label: 'Tuổi',
                  controller: _age,
                  unit: 'tuổi',
                  helper: '${BodyInfoLimits.minAge}–${BodyInfoLimits.maxAge}',
                  error: _ageValue == null
                      ? 'Tuổi từ ${BodyInfoLimits.minAge} đến ${BodyInfoLimits.maxAge}'
                      : null,
                  decimal: false,
                  onChanged: () => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _NumberField(
                  fieldKey: const Key('height'),
                  label: 'Chiều cao',
                  controller: _height,
                  unit: 'cm',
                  helper: '${_fmt(BodyInfoLimits.minHeightCm)}–'
                      '${_fmt(BodyInfoLimits.maxHeightCm)}',
                  error: _heightValue == null
                      ? 'Từ ${_fmt(BodyInfoLimits.minHeightCm)} đến '
                          '${_fmt(BodyInfoLimits.maxHeightCm)} cm'
                      : null,
                  onChanged: () => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _NumberField(
            fieldKey: const Key('weight'),
            label: 'Cân nặng',
            controller: _weight,
            unit: 'kg',
            helper: '${_fmt(BodyInfoLimits.minWeightKg)}–'
                '${_fmt(BodyInfoLimits.maxWeightKg)} kg',
            error: _weightValue == null
                ? 'Cân nặng từ ${_fmt(BodyInfoLimits.minWeightKg)} đến '
                    '${_fmt(BodyInfoLimits.maxWeightKg)} kg'
                : null,
            onChanged: () => setState(() {}),
          ),
          if (lowBmi) ...[
            const SizedBox(height: 12),
            LowBmiWarning(
              targetKg: w,
              targetBmi: bmi(h, w),
              suggestedKg: minHealthyWeightKg(h),
            ),
          ],
          const SizedBox(height: 20),
          const _Label('Mức độ vận động'),
          DropdownButtonFormField<ActivityLevel>(
            key: const Key('activity'),
            initialValue: _activity,
            isExpanded: true,
            hint: const Text('Chọn mức vận động'),
            items: [
              for (final a in ActivityLevel.values)
                DropdownMenuItem(value: a, child: Text(activityOption(a).$1)),
            ],
            onChanged: (a) => setState(() => _activity = a),
            decoration: _inputDecoration(
              helper: _activity == null ? null : activityOption(_activity!).$2,
            ),
            style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 20),
          const _Label('Mục tiêu'),
          // 1 hàng, canh trái, cách 8 (ca-nhan-03). Không vừa (chữ hệ thống to)
          // thì xuống dòng, không thu nhỏ chữ.
          Wrap(
            key: const Key('goal-pills'),
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final g in Goal.values)
                _GoalPill(
                  label: goalLabel(g),
                  selected: _goal == g,
                  onTap: () => setState(() => _goal = g),
                ),
            ],
          ),
          if (draft != null) ...[
            const SizedBox(height: 20),
            _CompareCard(
              oldKcal: _initial?.targetKcal,
              result: NutritionCalculator.compute(draft),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 18, color: AppColors.textMuted),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Mục tiêu mới áp dụng từ hôm nay. Biểu đồ các ngày trước giữ '
                    'mục tiêu lúc đó.',
                    style: TextStyle(fontSize: 13, height: 18 / 13, color: AppColors.textMuted),
                  ),
                ),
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
            child: SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: canSave ? () => _save(draft) : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryDark,
                  disabledBackgroundColor: AppColors.primaryDisabled,
                  foregroundColor: AppColors.surface,
                  disabledForegroundColor: AppColors.surface,
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Lưu thay đổi',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _fmt(double v) => profileDecimal.format(v);
}

InputDecoration _inputDecoration({String? suffix, String? helper, String? error}) =>
    InputDecoration(
      filled: true,
      fillColor: AppColors.surface,
      suffixText: suffix,
      suffixStyle: const TextStyle(fontSize: 15, color: AppColors.textMuted),
      helperText: helper,
      helperMaxLines: 2,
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
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.fieldKey,
    required this.label,
    required this.controller,
    required this.unit,
    required this.helper,
    required this.error,
    required this.onChanged,
    this.decimal = true,
  });

  final Key fieldKey;
  final String label;
  final TextEditingController controller;
  final String unit;
  final String helper;
  final String? error;
  final VoidCallback onChanged;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Label(label),
        TextField(
          key: fieldKey,
          controller: controller,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          onChanged: (_) => onChanged(),
          style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
          decoration: _inputDecoration(suffix: unit, helper: helper, error: error),
        ),
      ],
    );
  }
}

/// Chọn Nam / Nữ dạng segmented.
class _GenderPicker extends StatelessWidget {
  const _GenderPicker({required this.value, required this.onChanged});

  final Gender? value;
  final ValueChanged<Gender> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          for (final g in Gender.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == g,
                child: Material(
                  color: value == g ? AppColors.primaryContainer : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onChanged(g),
                    child: SizedBox(
                      height: 48,
                      child: Center(
                        child: Text(
                          genderLabel(g),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: value == g ? FontWeight.w700 : FontWeight.w500,
                            color: value == g ? AppColors.textPrimary : AppColors.textMuted,
                          ),
                        ),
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

class _GoalPill extends StatelessWidget {
  const _GoalPill({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        // Vùng chạm tối thiểu 48; chip cao 32, chữ to thì cao theo nội dung
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(minHeight: 32),
              // Ngang 10 để 3 chip (kể cả chip có ✓) vừa 1 hàng ở màn 390
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: ShapeDecoration(
                color: selected ? AppColors.primaryContainer : AppColors.surface,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: selected ? AppColors.primaryOutline : AppColors.outlineStrong,
                  ),
                ),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (selected) ...[
                      const Icon(Icons.check, size: 14, color: AppColors.primaryDark),
                      const SizedBox(width: 4),
                    ],
                    // Chữ quá to so với cả dòng thì xuống dòng trong chip
                    Flexible(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                          color: selected ? AppColors.primaryDark : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Thẻ "Calo mục tiêu mỗi ngày: cũ → mới" kèm BMI, TDEE, mức chênh, P/C/F mới.
class _CompareCard extends StatelessWidget {
  const _CompareCard({required this.oldKcal, required this.result});

  final double? oldKcal;
  final NutritionResult result;

  @override
  Widget build(BuildContext context) {
    final r = result;
    final diff = r.calorieDifference.round();
    final diffText = diff < 0
        ? 'giảm ${profileInt.format(-diff)} kcal/ngày'
        : diff > 0
            ? 'tăng ${profileInt.format(diff)} kcal/ngày'
            : 'giữ cân';
    // Calo mới bằng hiện tại thì chỉ hiện 1 số, ẩn số cũ và dấu ›
    final old = oldKcal != null && oldKcal!.round() != r.targetKcal.round() ? oldKcal : null;
    return Container(
      key: const Key('compare-card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryOutline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Calo mục tiêu mỗi ngày',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (old != null) ...[
                Text(
                  profileInt.format(old.round()),
                  style: const TextStyle(fontSize: 18, color: AppColors.textMuted),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.chevron_right, size: 20, color: AppColors.textMuted),
                ),
              ],
              Flexible(
                child: Text(
                  '${profileInt.format(r.targetKcal.round())} kcal',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'BMI ${profileBmi.format(r.bmi)} · TDEE ${profileInt.format(r.tdee.round())} kcal'
            ' · $diffText',
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          MacroChips(proteinG: r.proteinG, carbsG: r.carbsG, fatG: r.fatG),
        ],
      ),
    );
  }
}
