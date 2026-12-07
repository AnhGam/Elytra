// Luật kiểm tra nháp công thức; khoá lỗi là tên trường API (api-contract 6.1).
import 'package:elytra/features/community/community_models.dart';

abstract final class DraftLimits {
  static const titleMin = 3;
  static const titleMax = 120;
  static const descMax = 2000;
  static const servingsMin = 1;
  static const servingsMax = 20;
  static const timeMax = 600;
  static const ingMin = 2;
  static const ingMax = 40;
  static const amountMax = 5000;
  static const stepsMin = 1;
  static const stepsMax = 30;
  static const stepTitleMax = 120;
  static const stepDescMax = 1000;
}

/// Lỗi của một bước (0: thông tin, 1: nguyên liệu, 2: các bước làm); rỗng là hợp lệ.
Map<String, String> validateStep(int step, RecipeDraft d) {
  final e = <String, String>{};
  switch (step) {
    case 0:
      final t = d.title.trim().length;
      if (t < DraftLimits.titleMin || t > DraftLimits.titleMax) {
        e['title'] = 'Tên món từ ${DraftLimits.titleMin} đến ${DraftLimits.titleMax} ký tự';
      }
      if (d.category == null || !kSubmitCategories.contains(d.category)) {
        e['category'] = 'Chọn danh mục';
      }
      if (d.description.trim().length > DraftLimits.descMax) {
        e['description'] = 'Tối đa ${DraftLimits.descMax} ký tự';
      }
      if (d.servings < DraftLimits.servingsMin || d.servings > DraftLimits.servingsMax) {
        e['servings'] = 'Khẩu phần từ ${DraftLimits.servingsMin} đến ${DraftLimits.servingsMax}';
      }
      if (d.prepMinutes < 0 ||
          d.prepMinutes > DraftLimits.timeMax ||
          d.cookMinutes < 0 ||
          d.cookMinutes > DraftLimits.timeMax) {
        e['prep_time_minutes'] = 'Thời gian từ 0 đến ${DraftLimits.timeMax} phút';
      }
    case 1:
      final n = d.ingredients.length;
      if (n < DraftLimits.ingMin) {
        e['ingredients'] = 'Cần ít nhất ${DraftLimits.ingMin} nguyên liệu';
      } else if (n > DraftLimits.ingMax) {
        e['ingredients'] = 'Tối đa ${DraftLimits.ingMax} nguyên liệu';
      }
      for (var i = 0; i < n; i++) {
        final err = validateAmount(d.ingredients[i].amount);
        if (err != null) e['ingredients.$i'] = err;
      }
    case 2:
      final n = d.steps.length;
      if (n < DraftLimits.stepsMin) {
        e['instructions'] = 'Cần ít nhất ${DraftLimits.stepsMin} bước';
      } else if (n > DraftLimits.stepsMax) {
        e['instructions'] = 'Tối đa ${DraftLimits.stepsMax} bước';
      }
      for (var i = 0; i < n; i++) {
        final s = d.steps[i];
        if (s.title.trim().length > DraftLimits.stepTitleMax) {
          e['instructions.$i.title'] = 'Tối đa ${DraftLimits.stepTitleMax} ký tự';
        }
        final len = s.description.trim().length;
        if (len == 0) {
          e['instructions.$i.description'] = 'Nhập mô tả bước';
        } else if (len > DraftLimits.stepDescMax) {
          e['instructions.$i.description'] = 'Tối đa ${DraftLimits.stepDescMax} ký tự';
        }
      }
  }
  return e;
}

String? validateAmount(double? v) {
  if (v == null || v <= 0) return 'Nhập khối lượng lớn hơn 0';
  if (v > DraftLimits.amountMax) return 'Tối đa 5.000';
  return null;
}

bool hasUnavailable(RecipeDraft d) => d.ingredients.any((i) => i.unavailable);

bool canSubmit(RecipeDraft d) =>
    [0, 1, 2].every((s) => validateStep(s, d).isEmpty) && !hasUnavailable(d);
