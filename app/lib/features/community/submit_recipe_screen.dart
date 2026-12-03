import 'package:flutter/material.dart';

/// Form đăng / sửa công thức 3 bước (khung; hoàn thiện ở Task 10).
class SubmitRecipeScreen extends StatelessWidget {
  const SubmitRecipeScreen({super.key, this.editId});

  /// Id món đang sửa; null là đăng món mới.
  final String? editId;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(editId == null ? 'Đóng góp công thức' : 'Sửa công thức'),
        ),
      );
}
