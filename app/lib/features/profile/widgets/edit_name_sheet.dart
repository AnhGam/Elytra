import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/profile/name_rules.dart';
import 'package:elytra/features/profile/profile_repository.dart';
import 'package:elytra/features/recipes/recipe_catalog.dart';
import 'package:elytra/features/recipes/widgets/sheet_frame.dart';

const _maxNameLength = 50;

/// Sheet "Tên của bạn" (ca-nhan-04). Lưu xong làm mới hồ sơ trong catalog.
Future<void> showEditNameSheet(
  BuildContext context, {
  String? current,
  required ProfileRepository repo,
}) {
  final catalog = RecipeScope.of(context);
  return showAppSheet<void>(
    context,
    (_) => _EditNameSheet(current: current, repo: repo, catalog: catalog),
  );
}

class _EditNameSheet extends StatefulWidget {
  const _EditNameSheet({this.current, required this.repo, required this.catalog});

  final String? current;
  final ProfileRepository repo;
  final RecipeCatalog catalog;

  @override
  State<_EditNameSheet> createState() => _EditNameSheetState();
}

class _EditNameSheetState extends State<_EditNameSheet> {
  late final _text = TextEditingController(text: widget.current ?? '');
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final error = validateDisplayName(_text.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repo.updateName(_text.text.trim());
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Chưa lưu được, thử lại';
        });
      }
      return;
    }
    // Tên đã lưu; làm mới hồ sơ chạy nền, lỗi thì lần tải sau sẽ lấy lại
    widget.catalog.refreshProfile().catchError((Object _) {});
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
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
              'Tên của bạn',
              style: TextStyle(
                fontSize: 20,
                height: 28 / 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('name'),
              controller: _text,
              autofocus: true,
              maxLength: _maxNameLength,
              textCapitalization: TextCapitalization.words,
              // Cập nhật bộ đếm ký tự và xoá lỗi cũ
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _saving ? null : _save(),
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.surface,
                helperText: 'Tên hiện trên món bạn đóng góp. Không dùng email.',
                helperMaxLines: 2,
                errorText: error,
                errorMaxLines: 2,
                counterText: '${_text.text.characters.length} / $_maxNameLength',
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.outlineStrong),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.primary, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryDark,
                        side: const BorderSide(color: AppColors.outlineStrong),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Huỷ',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryDark,
                        disabledBackgroundColor: AppColors.primaryDisabled,
                        foregroundColor: AppColors.surface,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Lưu',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
