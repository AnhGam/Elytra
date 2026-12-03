// Quy lỗi RPC cộng đồng / admin về CommunityFailure.
import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

sealed class CommunityFailure implements Exception {
  const CommunityFailure();
}

/// Dữ liệu sai ở một trường; [step] là bước form chứa trường đó (nếu có).
class FieldFailure extends CommunityFailure {
  const FieldFailure({required this.field, required this.step});
  final String? field;
  final int? step;
}

class RateLimited extends CommunityFailure {
  const RateLimited();
}

class IngredientUnavailable extends CommunityFailure {
  const IngredientUnavailable();
}

class RecipeLocked extends CommunityFailure {
  const RecipeLocked();
}

class RecipeNotFound extends CommunityFailure {
  const RecipeNotFound();
}

class RecipeChanged extends CommunityFailure {
  const RecipeChanged();
}

class RecipeNotPending extends CommunityFailure {
  const RecipeNotPending();
}

class Forbidden extends CommunityFailure {
  const Forbidden();
}

class NetworkFailure extends CommunityFailure {
  const NetworkFailure();
}

class UnknownFailure extends CommunityFailure {
  const UnknownFailure([this.code]);
  final String? code;
}

/// `message` của PostgrestException là mã lỗi, `hint` là trường sai.
CommunityFailure mapCommunityError(Object e) {
  if (e is CommunityFailure) return e;
  if (e is SocketException || e is TimeoutException) {
    return const NetworkFailure();
  }
  if (e is PostgrestException) {
    if (e.code == '401' || e.message == 'UNAUTHORIZED') {
      return const UnknownFailure('UNAUTHORIZED');
    }
    return switch (e.message) {
      'VALIDATION_ERROR' =>
        FieldFailure(field: e.hint, step: stepForField(e.hint)),
      'INGREDIENT_NOT_FOUND' => const IngredientUnavailable(),
      'RATE_LIMITED' => const RateLimited(),
      'RECIPE_LOCKED' => const RecipeLocked(),
      'RECIPE_NOT_FOUND' => const RecipeNotFound(),
      'RECIPE_CHANGED' => const RecipeChanged(),
      'RECIPE_NOT_PENDING' => const RecipeNotPending(),
      'FORBIDDEN' => const Forbidden(),
      final m => UnknownFailure(m),
    };
  }
  // ClientException (http) nhận diện qua tên để khỏi import thêm gói.
  final s = e.runtimeType.toString();
  if (s.contains('ClientException') || s.contains('SocketException')) {
    return const NetworkFailure();
  }
  return UnknownFailure(e.toString());
}

/// Trường form -> chỉ số bước (0 thông tin, 1 nguyên liệu, 2 các bước làm).
int? stepForField(String? hint) => switch (hint) {
      'title' ||
      'category' ||
      'description' ||
      'servings' ||
      'prep_time_minutes' ||
      'difficulty' ||
      'image_url' =>
        0,
      'ingredients' => 1,
      'instructions' => 2,
      _ => null,
    };

/// Câu chung cho snackbar.
String failureMessage(CommunityFailure f) => switch (f) {
      FieldFailure() => 'Thông tin chưa hợp lệ, kiểm tra lại các ô đã nhập',
      RateLimited() => 'Bạn đã gửi 5 món hôm nay, quay lại vào ngày mai',
      IngredientUnavailable() => 'Có nguyên liệu không còn dùng, hãy thay hoặc xoá',
      RecipeLocked() => 'Món đã được duyệt nên không sửa hoặc xoá được',
      RecipeNotFound() => 'Không tìm thấy món này',
      RecipeChanged() => 'Món vừa được người dùng gửi lại, đã tải bản mới',
      RecipeNotPending() => 'Món này không còn ở trạng thái chờ duyệt',
      Forbidden() => 'Bạn không có quyền thực hiện thao tác này',
      NetworkFailure() => 'Không có kết nối mạng, thử lại sau',
      UnknownFailure() => 'Đã có lỗi xảy ra, thử lại sau',
    };
