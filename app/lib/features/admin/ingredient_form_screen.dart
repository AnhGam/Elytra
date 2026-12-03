import 'package:flutter/material.dart';

/// Thêm / sửa nguyên liệu (khung; hoàn thiện ở Task 14).
class IngredientFormScreen extends StatelessWidget {
  const IngredientFormScreen({super.key, this.id});

  /// Id nguyên liệu đang sửa; null là thêm mới.
  final String? id;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(id == null ? 'Thêm nguyên liệu' : 'Sửa nguyên liệu'),
        ),
      );
}
