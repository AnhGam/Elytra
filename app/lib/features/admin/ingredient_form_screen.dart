import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:elytra/core/app_dialog.dart';
import 'package:elytra/core/theme.dart';
import 'package:elytra/features/admin/admin_gate.dart';
import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/admin/admin_repository.dart';
import 'package:elytra/features/admin/ingredient_list.dart';
import 'package:elytra/features/admin/ingredient_rules.dart';
import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';

final _num = NumberFormat('0.##', 'vi');
final _sum = NumberFormat('0.#', 'vi');

/// "14,8" / "14.8" → 14.8; ô trống → null.
double? parseFormNumber(String s) {
  final t = s.trim();
  return t.isEmpty ? null : double.tryParse(t.replaceAll(',', '.'));
}

/// Câu dưới ô khi server trả VALIDATION_ERROR theo `hint` (api-contract 7.3).
const _serverFieldMessages = {
  'name_vi': 'Tên tiếng Việt 2–150 ký tự, tên tiếng Anh tối đa 150 ký tự',
  'category_id': 'Chọn nhóm nguyên liệu',
  'macros': 'Đạm, béo, bột, xơ mỗi chất 0–100 g và tổng không quá 100 g',
  'sodium_mg': 'Từ 0 đến 40.000 mg',
  'edible_portion_pct': 'Phần ăn được 1–100 %, tỷ trọng 0,1–3 g/ml',
  'allergen_ids': 'Có chất dị ứng không hợp lệ, chọn lại',
};

/// Thêm / sửa nguyên liệu (admin-10, admin-11). Đóng màn trả
/// [IngredientFormResult] cho danh sách (null khi đóng không lưu).
class IngredientFormScreen extends StatefulWidget {
  const IngredientFormScreen({super.key, this.id, this.initial, this.repo});

  /// Id nguyên liệu đang sửa; null là thêm mới.
  final String? id;

  /// Dòng lấy từ danh sách; deep link thì null (tự tải).
  final AdminIngredient? initial;

  /// Mặc định [adminRepo].
  final AdminRepository? repo;

  @override
  State<IngredientFormScreen> createState() => _IngredientFormScreenState();
}

class _IngredientFormScreenState extends State<IngredientFormScreen> {
  AdminRepository get _repo => widget.repo ?? adminRepo;
  bool get _editing => widget.id != null;

  final _scroll = ScrollController();
  final _nameVi = TextEditingController();
  final _nameEn = TextEditingController();
  final _kcal = TextEditingController();
  final _sodium = TextEditingController();
  final _protein = TextEditingController();
  final _fat = TextEditingController();
  final _carbs = TextEditingController();
  final _fiber = TextEditingController();
  final _edible = TextEditingController(text: '100');
  final _density = TextEditingController(text: '1');
  int? _categoryId;
  bool _featured = false;
  Set<int> _allergens = {};

  AdminIngredient? _source;
  List<IngredientCategory>? _categories;
  bool _loadFailed = false;
  bool _saving = false;

  /// Đã bấm Lưu một lần: từ đó kiểm lỗi theo từng lần sửa.
  bool _submitted = false;
  Map<String, String> _errors = {};

  /// Lỗi từ server theo `hint` (mất khi sửa lại ô).
  Map<String, String> _serverErrors = {};
  String? _banner;

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) _fill(widget.initial!);
    for (final c in [
      _nameVi, _nameEn, _kcal, _sodium, _protein, _fat, _carbs, _fiber, _edible, _density,
    ]) {
      c.addListener(_onEdit);
    }
    unawaited(_load());
  }

  @override
  void dispose() {
    for (final c in [
      _nameVi, _nameEn, _kcal, _sodium, _protein, _fat, _carbs, _fiber, _edible, _density,
    ]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _fill(AdminIngredient a) {
    _source = a;
    _nameVi.text = a.nameVi;
    _nameEn.text = a.nameEn ?? '';
    _kcal.text = _num.format(a.kcal);
    _sodium.text = _num.format(a.sodiumMg);
    _protein.text = _num.format(a.proteinG);
    _fat.text = _num.format(a.fatG);
    _carbs.text = _num.format(a.carbsG);
    _fiber.text = _num.format(a.fiberG);
    _edible.text = _num.format(a.ediblePct);
    _density.text = _num.format(a.densityGPerMl);
    _categoryId = a.categoryId;
    _featured = a.isFeatured;
    _allergens = {...a.allergenIds};
  }

  Future<void> _load() async {
    setState(() => _loadFailed = false);
    try {
      final cats = await _repo.categories();
      AdminIngredient? found = _source;
      if (_editing && found == null) {
        found = (await _repo.ingredients()).where((i) => i.id == widget.id).firstOrNull;
        if (found == null) throw const RecipeNotFound();
      }
      if (!mounted) return;
      setState(() {
        _categories = cats;
        if (found != null && _source == null) _fill(found);
      });
    } on Forbidden {
      _markNotAdmin();
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  void _markNotAdmin() {
    if (!mounted) return;
    context.getInheritedWidgetOfExactType<AdminScope>()?.notifier?.markNotAdmin();
  }

  IngredientForm get _form => IngredientForm(
        id: widget.id,
        nameVi: _nameVi.text,
        nameEn: _nameEn.text,
        categoryId: _categoryId,
        kcal: parseFormNumber(_kcal.text),
        proteinG: parseFormNumber(_protein.text),
        fatG: parseFormNumber(_fat.text),
        carbsG: parseFormNumber(_carbs.text),
        // Xơ, natri để trống tính là 0 (như server)
        fiberG: parseFormNumber(_fiber.text) ?? 0,
        sodiumMg: parseFormNumber(_sodium.text) ?? 0,
        ediblePct: parseFormNumber(_edible.text) ?? -1,
        densityGPerMl: parseFormNumber(_density.text) ?? 0,
        isFeatured: _featured,
        allergenIds: _allergens,
      );

  void _onEdit() {
    setState(() {
      _serverErrors = {};
      if (_submitted) {
        _errors = validateIngredientForm(_form);
        if (_errors.isEmpty) _banner = null;
      }
    });
  }

  String? _err(String key) => _serverErrors[key] ?? _errors[key];

  void _showBanner(String message) {
    setState(() => _banner = message);
    if (_scroll.hasClients) {
      unawaited(_scroll.animateTo(0,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut));
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final form = _form;
    final errors = validateIngredientForm(form);
    setState(() {
      _submitted = true;
      _errors = errors;
      _serverErrors = {};
    });
    if (errors.isNotEmpty) {
      _showBanner(errors.containsKey('macros')
          ? 'Tổng đạm, béo, bột đường và xơ không được vượt 100 g.'
          : 'Kiểm tra lại các ô báo đỏ.');
      return;
    }
    setState(() => _saving = true);
    try {
      await _repo.saveIngredient(form);
      if (!mounted) return;
      context.pop(IngredientSaved(form.nameVi.trim()));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _onFailure(e);
    }
  }

  void _onFailure(Object e) {
    switch (e) {
      case Forbidden():
        _markNotAdmin();
      case FieldFailure(:final field):
        final msg = _serverFieldMessages[field] ?? 'Thông tin chưa hợp lệ';
        setState(() => _serverErrors = {?field: msg});
        _showBanner(msg);
      case CommunityFailure():
        _showBanner(failureMessage(e));
      default:
        _showBanner('Đã có lỗi xảy ra, thử lại sau');
    }
  }

  Future<void> _delete() async {
    final src = _source;
    if (src == null || _saving) return;
    final ok = await showAppDialog(
      context,
      title: 'Xoá “${src.nameVi}”?',
      message: 'Nếu đã có công thức hoặc nhật ký dùng nguyên liệu này, hệ thống sẽ chỉ tắt nó '
          '(không chọn được nữa) thay vì xoá hẳn.',
      cancelLabel: 'Huỷ',
      confirmLabel: 'Xoá',
      destructive: true,
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    try {
      final r = await _repo.deleteIngredient(src.id);
      if (!mounted) return;
      context.pop(switch (r) {
        DeleteOutcome.deleted => IngredientDeleted(src.nameVi),
        DeleteOutcome.deactivated => IngredientDeactivated(src.nameVi, src.id),
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _onFailure(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allergens = RecipeScope.maybeOf(context)?.allergens ?? const <Allergen>[];
    final ready = _categories != null && (!_editing || _source != null);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        shape: const Border(bottom: BorderSide(color: AppColors.outline)),
        leading: IconButton(
          tooltip: 'Đóng',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.close),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _editing ? 'Sửa nguyên liệu' : 'Thêm nguyên liệu',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (_source != null)
              Text(_source!.code,
                  style: const TextStyle(fontSize: 14, color: AppColors.textMuted)),
          ],
        ),
      ),
      body: !ready
          ? Center(
              child: _loadFailed
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Không tải được nguyên liệu',
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary)),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => unawaited(_load()),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryDark,
                            foregroundColor: AppColors.surface,
                            minimumSize: const Size(160, 48),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text('Thử lại'),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(key: Key('ingredient-form-loading')),
            )
          : _body(allergens),
      bottomNavigationBar: !ready
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.outline)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryDark,
                      foregroundColor: AppColors.surface,
                      disabledBackgroundColor: AppColors.primaryDisabled,
                      disabledForegroundColor: AppColors.surface,
                      minimumSize: const Size.fromHeight(52),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                    child: const Text('Lưu'),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _body(List<Allergen> allergens) {
    final sum = macroSum(_form);
    final over = sum > 100 + 1e-9;
    final macrosError = _err('macros');
    final sumColor = over || macrosError != null ? AppColors.error : AppColors.textMuted;
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        if (_banner != null) ...[
          _ErrorBanner(_banner!),
          const SizedBox(height: 16),
        ],
        _label('Tên tiếng Việt', required: true),
        _text(_nameVi, 'field-name-vi', error: _err('name_vi'), maxLength: 150),
        const SizedBox(height: 16),
        _label('Tên tiếng Anh'),
        _text(_nameEn, 'field-name-en', maxLength: 150),
        const SizedBox(height: 16),
        _label('Nhóm', required: true),
        DropdownButtonFormField<int>(
          key: const Key('field-category'),
          initialValue: _categories!.any((c) => c.id == _categoryId) ? _categoryId : null,
          isExpanded: true,
          items: [
            for (final c in _categories!)
              DropdownMenuItem(
                value: c.id,
                child: Text(c.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) {
            _categoryId = v;
            _onEdit();
          },
          decoration: _decoration(error: _err('category_id'), hint: 'Chọn nhóm'),
        ),
        const SizedBox(height: 24),
        const Text(
          'Dinh dưỡng / 100 g phần ăn được',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 12),
        _pair(
          _numberField('Calo', _kcal, 'field-kcal', 'kcal',
              required: true, error: _err('calories')),
          _numberField('Natri', _sodium, 'field-sodium', 'mg', error: _err('sodium_mg')),
        ),
        _pair(
          _numberField('Đạm', _protein, 'field-protein', 'g', error: _err('protein')),
          _numberField('Béo', _fat, 'field-fat', 'g', error: _err('fat')),
        ),
        _pair(
          _numberField('Bột đường', _carbs, 'field-carbs', 'g', error: _err('carbs')),
          _numberField('Chất xơ', _fiber, 'field-fiber', 'g', error: _err('fiber')),
        ),
        Row(
          key: const Key('macro-sum'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (over || macrosError != null) ...[
              const Icon(Icons.warning_amber_rounded, size: 20, color: AppColors.error),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Đạm + Béo + Bột + Xơ = ${_sum.format(sum)} / 100 g',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sumColor),
                  ),
                  if (macrosError != null && !over)
                    Text(macrosError,
                        style: const TextStyle(fontSize: 14, color: AppColors.error)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _pair(
          _numberField('Phần ăn được', _edible, 'field-edible', '%',
              helper: '1–100', error: _err('edible_portion_pct')),
          _numberField('Tỷ trọng', _density, 'field-density', 'g/ml',
              helper: '0,1–3', error: _err('density')),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Nổi bật',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  SizedBox(height: 2),
                  Text('Hiện trong danh sách gợi ý khi chưa nhập từ khoá',
                      style: TextStyle(fontSize: 14, color: AppColors.textMuted)),
                ],
              ),
            ),
            Semantics(
              label: 'Nổi bật',
              child: Switch(
                key: const Key('field-featured'),
                value: _featured,
                onChanged: (v) => setState(() => _featured = v),
                activeTrackColor: AppColors.primaryDark,
                activeThumbColor: AppColors.surface,
                inactiveTrackColor: AppColors.surface,
                inactiveThumbColor: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _label('Dị ứng'),
        Wrap(
          spacing: 8,
          children: [
            for (final a in allergens)
              _AllergenChip(
                label: a.nameVi,
                selected: _allergens.contains(a.id),
                onTap: () => setState(() {
                  _serverErrors = {};
                  _allergens = _allergens.contains(a.id)
                      ? ({..._allergens}..remove(a.id))
                      : {..._allergens, a.id};
                }),
              ),
          ],
        ),
        if (_err('allergen_ids') != null)
          Text(_err('allergen_ids')!,
              style: const TextStyle(fontSize: 14, color: AppColors.error)),
        const SizedBox(height: 16),
        const Text(
          'Sửa nguyên liệu không làm đổi số liệu các công thức đã tạo.',
          style: TextStyle(fontSize: 14, color: AppColors.textMuted),
        ),
        if (_editing) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Xoá nguyên liệu'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
                minimumSize: const Size(48, 48),
                textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _label(String text, {bool required = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text.rich(
          TextSpan(
            text: text,
            children: [
              if (required)
                const TextSpan(text: ' *', style: TextStyle(color: AppColors.error)),
            ],
          ),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      );

  InputDecoration _decoration({String? error, String? suffix, String? helper, String? hint}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.placeholder),
        suffixText: suffix,
        suffixStyle: const TextStyle(fontSize: 15, color: AppColors.textMuted),
        helperText: helper,
        helperStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
        errorText: error,
        errorMaxLines: 3,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.outlineStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primaryDark, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error, width: 2),
        ),
      );

  Widget _text(TextEditingController c, String key, {String? error, int? maxLength}) => TextField(
        key: Key(key),
        controller: c,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [if (maxLength != null) LengthLimitingTextInputFormatter(maxLength)],
        style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
        decoration: _decoration(error: error),
      );

  Widget _numberField(
    String label,
    TextEditingController c,
    String key,
    String unit, {
    bool required = false,
    String? helper,
    String? error,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label, required: required),
          TextField(
            key: Key(key),
            controller: c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
            decoration: _decoration(error: error, suffix: unit, helper: helper),
          ),
        ],
      );

  Widget _pair(Widget a, Widget b) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: a),
            const SizedBox(width: 12),
            Expanded(child: b),
          ],
        ),
      );
}

/// Khung đỏ "Chưa lưu được" đầu form (admin-10).
class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('form-error-banner'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Chưa lưu được',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onErrorContainer)),
                const SizedBox(height: 2),
                Text(message,
                    style: const TextStyle(fontSize: 14, color: AppColors.onErrorContainer)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AllergenChip extends StatelessWidget {
  const _AllergenChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.primaryDark : AppColors.textSecondary;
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
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    Icon(Icons.check, size: 16, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(label,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                            color: fg)),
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
