import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/community_repository.dart';
import 'package:elytra/features/community/draft_nutrition.dart';
import 'package:elytra/features/community/draft_rules.dart';
import 'package:elytra/features/community/my_recipes_store.dart';
import 'package:elytra/features/community/submit_recipe_controller.dart';
import 'package:elytra/features/community/submitted_screen.dart';
import 'package:elytra/features/community/widgets/amount_sheet.dart';
import 'package:elytra/features/community/widgets/dashed_box.dart';
import 'package:elytra/features/community/widgets/draft_nutrition_card.dart';
import 'package:elytra/features/community/widgets/ingredient_draft_row.dart';
import 'package:elytra/features/community/widgets/ingredient_search_sheet.dart';
import 'package:elytra/features/community/widgets/instruction_step_editor.dart';
import 'package:elytra/features/community/widgets/recipe_image_picker.dart';
import 'package:elytra/features/community/widgets/stepper_header.dart';
import 'package:elytra/features/meal_logs/budget_view.dart';
import 'package:elytra/features/meal_logs/food_search_repository.dart';
import 'package:elytra/features/recipes/recipe.dart';
import 'package:elytra/features/recipes/recipe_search_controller.dart';

/// Form đăng / sửa công thức 3 bước (form-01…13). Nháp sống cùng controller ở
/// mức route: thoát màn là mất nháp (hỏi trước nếu đã sửa).
class SubmitRecipeScreen extends StatefulWidget {
  const SubmitRecipeScreen({
    super.key,
    this.editId,
    this.create,
    this.pickImage,
    this.search,
    this.repo,
  });

  /// Id món đang sửa; null là đăng món mới.
  final String? editId;

  /// Tạo controller (test); null thì dựng từ [repo] và `MyRecipesScope`.
  final SubmitRecipeController Function()? create;

  /// Mặc định [pickImageFromDevice].
  final PickImage? pickImage;

  /// Mặc định [foodSearchRepo].
  final FoodSearchRepository? search;

  /// Mặc định [communityRepo].
  final CommunityRepository? repo;

  @override
  State<SubmitRecipeScreen> createState() => _SubmitRecipeScreenState();
}

class _SubmitRecipeScreenState extends State<SubmitRecipeScreen> {
  SubmitRecipeController? _c;
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _prep = TextEditingController();
  final _cook = TextEditingController();
  bool _synced = false;
  bool _leaving = false;
  final _stepsEditor = GlobalKey<InstructionStepEditorState>();

  SubmitRecipeController get c => _c!;
  bool get _isEdit => widget.editId != null;
  String get _screenTitle => _isEdit ? 'Sửa công thức' : 'Đóng góp công thức';
  FoodSearchRepository get _search => widget.search ?? foodSearchRepo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null) return;
    _c = widget.create?.call() ??
        SubmitRecipeController(
          repo: widget.repo ?? communityRepo,
          store: MyRecipesScope.of(context),
          editId: widget.editId,
        );
    c.addListener(_onChange);
    if (c.isEdit) {
      unawaited(c.load());
    } else {
      _sync();
    }
  }

  @override
  void dispose() {
    _c?.removeListener(_onChange);
    _c?.dispose();
    for (final t in [_title, _desc, _prep, _cook]) {
      t.dispose();
    }
    super.dispose();
  }

  void _onChange() {
    if (!mounted) return;
    if (!_synced && c.phase == SubmitPhase.editing) _sync();
    setState(() {});
  }

  /// Đổ nháp vào các ô nhập (một lần, sau khi tải xong).
  void _sync() {
    final d = c.draft;
    _title.text = d.title;
    _desc.text = d.description;
    _prep.text = '${d.prepMinutes}';
    _cook.text = '${d.cookMinutes}';
    _synced = true;
  }

  // ---- Điều hướng ----

  Future<void> _confirmLeave() async {
    if (c.busy) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        title: const Text('Bỏ công thức đang soạn?'),
        content: const Text('Nội dung bạn đã nhập sẽ mất. Ảnh đã tải lên cũng bị xoá.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(foregroundColor: AppColors.primaryDark),
            child: const Text('Tiếp tục soạn'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Bỏ'),
          ),
        ],
      ),
    );
    if (discard != true || !mounted) return;
    c.discard();
    setState(() => _leaving = true);
    Navigator.of(context).pop();
  }

  void _next() {
    FocusScope.of(context).unfocus();
    c.goTo(c.step + 1);
  }

  void _back() {
    FocusScope.of(context).unfocus();
    c.goTo(c.step - 1);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    await c.submit();
    if (!mounted) return;
    _revealStepError();
    if (c.lastFailure is! RateLimited) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        title: const Text('Đã đủ 5 món hôm nay'),
        content: const Text(
          'Mỗi ngày bạn gửi được tối đa 5 món mới. Công thức này vẫn được giữ trên màn hình, '
          'quay lại vào ngày mai để gửi nhé. Sửa món cũ không tính lượt.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(foregroundColor: AppColors.primaryDark),
            child: const Text('Đã hiểu'),
          ),
        ],
      ),
    );
  }

  /// Bước nấu đang lỗi (vd. thiếu mô tả): cuộn tới thẻ của bước đầu tiên bị lỗi.
  void _revealStepError() {
    if (c.step != 2) return;
    final rows = [
      for (final k in c.errors.keys)
        if (RegExp(r'^instructions\.(\d+)\.').firstMatch(k) case final m?)
          int.parse(m.group(1)!),
    ]..sort();
    if (rows.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => _stepsEditor.currentState?.reveal(rows.first));
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ---- Ảnh ----

  Future<void> _pickImage() async {
    FocusScope.of(context).unfocus();
    final source = await showImageSourceSheet(context);
    if (source == null || !mounted) return;
    PickedImage? img;
    try {
      img = await (widget.pickImage ?? pickImageFromDevice)(source);
    } catch (_) {
      if (mounted) _snack('Không mở được máy ảnh hoặc thư viện ảnh');
      return;
    }
    if (img == null || !mounted) return;
    await c.setImage(img);
  }

  // ---- Nguyên liệu ----

  Map<String, String> get _added => {
        for (final i in c.draft.ingredients)
          if (i.ingredientId != null) i.ingredientId!: formatAmount(i.amount, i.unit),
      };

  Future<void> _addIngredient() async {
    FocusScope.of(context).unfocus();
    final hit = await showIngredientSearchSheet(context, search: _search, added: _added);
    if (hit == null || !mounted) return;
    final list = c.draft.ingredients;
    final at = list.indexWhere((i) => i.ingredientId == hit.id);
    final initial = at >= 0
        ? list[at].copyWith(
            name: hit.name, per100: hit.per100, densityGPerMl: hit.densityGPerMl, unavailable: false)
        : DraftIngredient(
            ingredientId: hit.id,
            name: hit.name,
            amount: 0,
            unit: IngredientUnit.g,
            per100: hit.per100,
            densityGPerMl: hit.densityGPerMl,
          );
    final r = await showAmountSheet(context, initial: initial, editing: at >= 0);
    if (r == null || !mounted) return;
    c.addOrUpdateIngredient(r, index: at >= 0 ? at : null);
  }

  Future<void> _editIngredient(int index) async {
    final r = await showAmountSheet(context,
        initial: c.draft.ingredients[index], editing: true);
    if (r == null || !mounted) return;
    c.addOrUpdateIngredient(r, index: index);
  }

  /// "Thay" nguyên liệu đã ngừng dùng: giữ lượng và đơn vị cũ.
  Future<void> _replaceIngredient(int index) async {
    final hit = await showIngredientSearchSheet(context,
        search: _search, added: _added, title: 'Thay nguyên liệu');
    if (hit == null || !mounted) return;
    final list = c.draft.ingredients;
    final dup = list.indexWhere((i) => i.ingredientId == hit.id);
    if (dup >= 0 && dup != index) {
      _snack('Nguyên liệu này đã có trong công thức');
      return;
    }
    final old = list[index];
    c.addOrUpdateIngredient(
      DraftIngredient(
        ingredientId: hit.id,
        name: hit.name,
        amount: old.amount,
        unit: old.unit,
        per100: hit.per100,
        densityGPerMl: hit.densityGPerMl,
      ),
      index: index,
    );
  }

  // ---- Dựng màn ----

  @override
  Widget build(BuildContext context) {
    if (c.phase == SubmitPhase.done) {
      return SubmittedScreen(result: c.result!, title: _screenTitle, partial: c.recovered);
    }
    return PopScope(
      canPop: _leaving || !c.dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmLeave());
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          surfaceTintColor: AppColors.surface,
          toolbarHeight: 64,
          titleSpacing: 4,
          shape: const Border(bottom: BorderSide(color: AppColors.outline)),
          leading: IconButton(
            tooltip: 'Đóng',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close, color: AppColors.textPrimary),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_screenTitle,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              if (_formReady)
                Text('Bước ${c.step + 1}/3',
                    style: const TextStyle(fontSize: 14, color: AppColors.textMuted)),
            ],
          ),
        ),
        body: switch (c.phase) {
          SubmitPhase.loading => const _LoadingBody(),
          SubmitPhase.loadFailed => _LoadFailedBody(
              failure: c.lastFailure, onRetry: () => unawaited(c.load())),
          _ => Column(
              children: [
                StepperHeader(
                  current: c.step,
                  onTap: c.busy
                      ? null
                      : (i) {
                          FocusScope.of(context).unfocus();
                          c.goTo(i);
                        },
                ),
                Expanded(
                  child: IgnorePointer(
                    ignoring: c.busy,
                    child: Opacity(
                      opacity: c.busy ? 0.5 : 1,
                      child: ListView(
                        key: ValueKey('step-${c.step}'),
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                        children: [
                          if (c.showFieldBanner) ...[
                            const _Banner(
                              icon: Icons.warning_amber_rounded,
                              title: 'Một số thông tin chưa hợp lệ',
                              text: 'Kiểm tra ô được đánh dấu đỏ rồi gửi lại.',
                            ),
                            const SizedBox(height: 16),
                          ],
                          ...switch (c.step) {
                            0 => _infoStep(),
                            1 => _ingredientStep(),
                            _ => _instructionStep(),
                          },
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
        },
        bottomNavigationBar: _formReady ? _bottomBar() : null,
      ),
    );
  }

  bool get _formReady =>
      c.phase != SubmitPhase.loading && c.phase != SubmitPhase.loadFailed;

  Widget _bottomBar() {
    final step = c.step;
    final last = step == 2;
    final busy = c.busy;
    final canSend = !busy && c.phase != SubmitPhase.uploading && !hasUnavailable(c.draft);
    final String label;
    if (busy) {
      label = 'Đang gửi…';
    } else {
      label = switch (step) {
        0 => 'Tiếp: Nguyên liệu',
        1 => 'Tiếp: Cách làm',
        _ => 'Gửi duyệt',
      };
    }
    final note = c.phase == SubmitPhase.checking
        ? 'Đang kiểm tra món đã gửi chưa…'
        : c.submitError;
    final style = FilledButton.styleFrom(
      backgroundColor: AppColors.primaryDark,
      disabledBackgroundColor: AppColors.primaryDisabled,
      foregroundColor: AppColors.surface,
      disabledForegroundColor: AppColors.surface,
      minimumSize: const Size(0, 52),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      shape: const StadiumBorder(),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    );
    final onPrimary = last ? (canSend ? _submit : null) : (busy ? null : _next);
    final text = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    final primary = last && !busy
        ? FilledButton.icon(
            key: const Key('primary-action'),
            onPressed: onPrimary,
            icon: const Icon(Icons.send, size: 20),
            label: text,
            style: style,
          )
        : FilledButton(
            key: const Key('primary-action'),
            onPressed: onPrimary,
            style: style,
            child: text,
          );
    return DecoratedBox(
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
              if (note != null) ...[
                Text(
                  note,
                  key: const Key('submit-note'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: c.phase == SubmitPhase.checking
                        ? AppColors.textMuted
                        : AppColors.error,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  if (step > 0) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy ? null : _back,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          disabledForegroundColor: AppColors.primaryDark,
                          side: const BorderSide(color: AppColors.outlineStrong),
                          minimumSize: const Size(0, 52),
                          shape: const StadiumBorder(),
                          textStyle:
                              const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        child: const Text('Quay lại'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(child: primary),
                ],
              ),
              if (last) ...[
                const SizedBox(height: 8),
                const Text(
                  'Món sẽ được quản trị viên kiểm tra trước khi hiện cho mọi người.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ---- Bước 1: Thông tin ----

  List<Widget> _infoStep() {
    final d = c.draft;
    final e = c.errors;
    final reason = d.rejectReason;
    return [
      if (reason != null && reason.trim().isNotEmpty) ...[
        _Banner(icon: Icons.cancel, title: 'Lần trước bị từ chối', text: reason),
        const SizedBox(height: 16),
      ],
      RecipeImagePicker(
        imageUrl: d.imageUrl,
        uploading: c.phase == SubmitPhase.uploading,
        uploadingBytes: c.uploadingBytes,
        error: c.imageError ?? e['image_url'],
        onPick: _pickImage,
        onRemove: c.removeImage,
      ),
      const SizedBox(height: 20),
      const _FieldLabel('Tên món', required: true),
      TextField(
        key: const Key('title-field'),
        controller: _title,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [LengthLimitingTextInputFormatter(DraftLimits.titleMax)],
        onChanged: (v) => c.update((d) => d.copyWith(title: v)),
        style: _inputStyle,
        decoration: _decoration(hint: 'Ví dụ: Trứng chiên cà chua', error: e['title'] != null),
      ),
      _Helper(error: e['title'], counter: '${_title.text.length} / ${DraftLimits.titleMax}'),
      const SizedBox(height: 12),
      const _FieldLabel('Danh mục', required: true),
      DropdownButtonFormField<String>(
        key: const Key('category-field'),
        initialValue: d.category,
        isExpanded: true,
        hint: const Text('Chọn danh mục', style: TextStyle(color: AppColors.textMuted)),
        icon: const Icon(Icons.arrow_drop_down, color: AppColors.textMuted),
        dropdownColor: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        style: _inputStyle,
        decoration: _decoration(error: e['category'] != null),
        items: [
          for (final k in kSubmitCategories)
            DropdownMenuItem(value: k, child: Text(categoryLabel(k))),
        ],
        onChanged: (v) => c.update((d) => d.copyWith(category: v)),
      ),
      if (e['category'] != null) _Helper(error: e['category']),
      const SizedBox(height: 20),
      const _FieldLabel('Mô tả'),
      TextField(
        key: const Key('description-field'),
        controller: _desc,
        minLines: 2,
        maxLines: 6,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [LengthLimitingTextInputFormatter(DraftLimits.descMax)],
        onChanged: (v) => c.update((d) => d.copyWith(description: v)),
        style: _inputStyle,
        decoration: _decoration(
            hint: 'Món có gì đặc biệt, hợp bữa nào…', error: e['description'] != null),
      ),
      _Helper(
          error: e['description'], counter: '${_desc.text.length} / ${DraftLimits.descMax}'),
      const SizedBox(height: 12),
      _ServingsRow(
        value: d.servings,
        error: e['servings'],
        onChanged: (v) => c.update((d) => d.copyWith(servings: v)),
      ),
      const SizedBox(height: 20),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _minutesField('Sơ chế', _prep, 'prep-field',
              (d, v) => d.copyWith(prepMinutes: v))),
          const SizedBox(width: 12),
          Expanded(child: _minutesField('Nấu', _cook, 'cook-field',
              (d, v) => d.copyWith(cookMinutes: v))),
        ],
      ),
      if (e['prep_time_minutes'] != null) _Helper(error: e['prep_time_minutes']),
      const SizedBox(height: 20),
      const _FieldLabel('Độ khó'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final v in Difficulty.values)
            _Pill(
              label: v.labelVi,
              selected: d.difficulty == v,
              onTap: () => c.update((d) => d.copyWith(difficulty: v)),
            ),
        ],
      ),
      if (e['difficulty'] != null) _Helper(error: e['difficulty']),
    ];
  }

  Widget _minutesField(String label, TextEditingController ctl, String key,
      RecipeDraft Function(RecipeDraft, int) set) {
    final bad = c.errors['prep_time_minutes'] != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FieldLabel(label),
        TextField(
          key: Key(key),
          controller: ctl,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ],
          onChanged: (v) => c.update((d) => set(d, int.tryParse(v) ?? 0)),
          style: _inputStyle,
          decoration: _decoration(error: bad).copyWith(
            suffixText: 'phút',
            suffixStyle: const TextStyle(fontSize: 16, color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }

  // ---- Bước 2: Nguyên liệu ----

  List<Widget> _ingredientStep() {
    final list = c.draft.ingredients;
    final e = c.errors;
    return [
      Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
        decoration: BoxDecoration(
          color: AppColors.proteinContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, size: 20, color: AppColors.onProteinContainer),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Nhập khối lượng phần ăn được, đã sơ chế (không tính xương, vỏ).',
                style: TextStyle(fontSize: 14, color: AppColors.onProteinContainer),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      _SectionHeader(title: 'Nguyên liệu', count: '${list.length} / ${DraftLimits.ingMax}'),
      if (e['ingredients'] != null) _Helper(error: e['ingredients']),
      const SizedBox(height: 12),
      for (var i = 0; i < list.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: IngredientDraftRow(
            key: ValueKey('ing-$i-${list[i].ingredientId}'),
            ingredient: list[i],
            error: e['ingredients.$i'],
            onEdit: () => unawaited(_editIngredient(i)),
            onReplace: () => unawaited(_replaceIngredient(i)),
            onDelete: () => c.removeIngredient(i),
          ),
        ),
      const SizedBox(height: 8),
      DashedAddButton(
        label: 'Thêm nguyên liệu',
        onPressed: list.length >= DraftLimits.ingMax ? null : () => unawaited(_addIngredient()),
      ),
      if (list.isNotEmpty) ...[
        const SizedBox(height: 20),
        DraftNutritionCard(perServing: draftPerServing(list, c.draft.servings)),
      ],
    ];
  }

  // ---- Bước 3: Cách làm ----

  List<Widget> _instructionStep() {
    final d = c.draft;
    final e = c.errors;
    final per = draftPerServing(d.ingredients, d.servings);
    final cat = d.category == null ? null : categoryLabel(d.category!);
    final title = d.title.trim();
    return [
      _SectionHeader(title: 'Các bước nấu', count: '${d.steps.length} / ${DraftLimits.stepsMax}'),
      if (e['instructions'] != null) _Helper(error: e['instructions']),
      const SizedBox(height: 12),
      InstructionStepEditor(
        key: _stepsEditor,
        steps: d.steps,
        errors: e,
        enabled: !c.busy,
        onChanged: (i, s) => c.update((d) => d.copyWith(steps: [...d.steps]..[i] = s)),
        onRemove: c.removeStep,
        onReorder: c.reorderSteps,
      ),
      DashedAddButton(
        label: 'Thêm bước',
        onPressed: d.steps.length >= DraftLimits.stepsMax ? null : c.addStep,
      ),
      const SizedBox(height: 20),
      Container(
        key: const Key('summary-card'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tóm tắt',
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
            const SizedBox(height: 6),
            Text(
              [if (title.isNotEmpty) title else 'Chưa đặt tên', ?cat].join(' · '),
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              '${d.servings} phần · ${d.ingredients.length} nguyên liệu · '
              '${d.steps.length} bước · ${d.imageUrl == null ? 'chưa có ảnh' : 'có ảnh'}',
              style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.local_fire_department_outlined,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Flexible(
                  child: Text('Tạm tính ≈ ${formatKcal(per.kcal)} kcal / phần',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary)),
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }
}

const _inputStyle = TextStyle(fontSize: 16, color: AppColors.textPrimary);

InputDecoration _decoration({String? hint, bool error = false}) {
  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    filled: true,
    fillColor: AppColors.surface,
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 16, color: AppColors.textMuted),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: border(error ? AppColors.error : AppColors.outlineStrong, error ? 1.5 : 1),
    focusedBorder: border(error ? AppColors.error : AppColors.primary, 2),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) => Padding(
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
              fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
        ),
      );
}

/// Dòng dưới ô: lỗi (trái, đỏ) và bộ đếm (phải).
class _Helper extends StatelessWidget {
  const _Helper({this.error, this.counter});

  final String? error;
  final String? counter;

  @override
  Widget build(BuildContext context) {
    final err = error;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (err != null) ...[
            const Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.error),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(err ?? '',
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.error)),
          ),
          if (counter != null)
            Text(counter!,
                style: TextStyle(
                    fontSize: 13,
                    color: err != null ? AppColors.error : AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final String count;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          ),
          Text(count, style: const TextStyle(fontSize: 14, color: AppColors.textMuted)),
        ],
      );
}

/// Banner đỏ nhạt ở đầu bước (lý do từ chối / lỗi theo trường).
class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: AppColors.errorContainer,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: AppColors.error),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onErrorContainer)),
                  const SizedBox(height: 2),
                  Text(text,
                      style: const TextStyle(
                          fontSize: 14, height: 18 / 14, color: AppColors.onErrorContainer)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _ServingsRow extends StatelessWidget {
  const _ServingsRow({required this.value, required this.onChanged, this.error});

  final int value;
  final ValueChanged<int> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    Widget round(IconData icon, String tip, int? next) => IconButton(
          tooltip: tip,
          onPressed: next == null ? null : () => onChanged(next),
          style: IconButton.styleFrom(
            fixedSize: const Size(48, 48),
            backgroundColor: AppColors.surface,
            side: const BorderSide(color: AppColors.outlineStrong),
          ),
          icon: Icon(icon, size: 22),
          color: AppColors.primaryDark,
          disabledColor: AppColors.textSubtle,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Khẩu phần',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary)),
                  Text('1–20 phần', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                ],
              ),
            ),
            round(Icons.remove, 'Giảm khẩu phần',
                value > DraftLimits.servingsMin ? value - 1 : null),
            SizedBox(
              width: 56,
              child: Text('$value',
                  key: const Key('servings-value'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            ),
            round(Icons.add, 'Tăng khẩu phần',
                value < DraftLimits.servingsMax ? value + 1 : null),
          ],
        ),
        if (error != null) _Helper(error: error),
      ],
    );
  }
}

/// Nút chọn độ khó: đang chọn có ✓, nền xanh nhạt.
class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.selected, required this.onTap});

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
        borderRadius: BorderRadius.circular(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: selected ? AppColors.primaryContainer : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: selected ? AppColors.primaryOutline : AppColors.outlineStrong),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    const Icon(Icons.check, size: 16, color: AppColors.primaryDark),
                    const SizedBox(width: 6),
                  ],
                  Text(label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        color: selected ? AppColors.primaryDark : AppColors.textPrimary,
                      )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    Widget block(double h) => Container(
          height: h,
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: AppColors.outline,
            borderRadius: BorderRadius.circular(16),
          ),
        );
    return ListView(
      key: const Key('submit-loading'),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      physics: const NeverScrollableScrollPhysics(),
      children: [block(168), block(52), block(52), block(96)],
    );
  }
}

class _LoadFailedBody extends StatelessWidget {
  const _LoadFailedBody({required this.failure, required this.onRetry});

  final CommunityFailure? failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final f = failure;
    final (title, retry) = switch (f) {
      RecipeLocked() => ('Món đã duyệt không sửa được', false),
      RecipeNotFound() => ('Không tìm thấy món này', false),
      NetworkFailure() => ('Không có kết nối mạng', true),
      null => ('Đã có lỗi xảy ra, thử lại sau', true),
      _ => (failureMessage(f), true),
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(retry ? Icons.wifi_off : Icons.lock_outline,
                size: 40, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            if (retry) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryDark,
                  foregroundColor: AppColors.surface,
                  minimumSize: const Size(160, 48),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Thử lại'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
