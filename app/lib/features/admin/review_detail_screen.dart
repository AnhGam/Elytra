import 'package:flutter/material.dart';

import 'package:elytra/features/admin/admin_models.dart';

/// Chi tiết món chờ duyệt (khung; hoàn thiện ở Task 12, 13).
class ReviewDetailScreen extends StatelessWidget {
  const ReviewDetailScreen({super.key, required this.id, this.initial});

  final String id;

  /// Món lấy từ hàng chờ (có tác giả, `submitted_at`); deep link thì null.
  final PendingRecipe? initial;

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: const Text('Duyệt món')));
}
