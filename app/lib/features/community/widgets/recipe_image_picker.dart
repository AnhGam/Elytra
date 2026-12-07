import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/community/submit_recipe_controller.dart';
import 'package:elytra/features/community/widgets/dashed_box.dart';
import 'package:elytra/features/recipes/widgets/recipe_card.dart';

export 'package:image_picker/image_picker.dart' show ImageSource;

/// Lấy một ảnh từ máy ảnh / thư viện; người dùng huỷ thì null.
typedef PickImage = Future<PickedImage?> Function(ImageSource source);

/// Bản thật: thu nhỏ rộng tối đa 1.600 px, chất lượng 85.
Future<PickedImage?> pickImageFromDevice(ImageSource source) async {
  final x = await ImagePicker()
      .pickImage(source: source, maxWidth: 1600, imageQuality: 85);
  if (x == null) return null;
  return PickedImage(name: x.name, bytes: await x.readAsBytes(), mimeType: x.mimeType);
}

/// Sheet "Ảnh món" (form-02): Chụp ảnh / Chọn từ thư viện.
Future<ImageSource?> showImageSourceSheet(BuildContext context) {
  return showModalBottomSheet<ImageSource>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => const _ImageSourceSheet(),
  );
}

class _ImageSourceSheet extends StatelessWidget {
  const _ImageSourceSheet();

  @override
  Widget build(BuildContext context) {
    Widget option(IconData icon, String title, String sub, ImageSource source) => InkWell(
          onTap: () => Navigator.of(context).pop(source),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                      color: AppColors.primaryContainer, shape: BoxShape.circle),
                  child: Icon(icon, size: 20, color: AppColors.primaryDark),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary)),
                      Text(sub,
                          style: const TextStyle(fontSize: 14, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outlineStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 20, 24, 12),
            child: Text('Ảnh món',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          ),
          option(Icons.photo_camera, 'Chụp ảnh', 'Mở máy ảnh', ImageSource.camera),
          option(Icons.photo_library, 'Chọn từ thư viện', 'Ảnh JPG, PNG hoặc WebP',
              ImageSource.gallery),
          Container(
            margin: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 18, color: AppColors.textMuted),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Ảnh được thu nhỏ (rộng tối đa 1.600 px) rồi tải lên ngay khi chọn. Tối đa 5 MB.',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ô ảnh món ở bước 1: Trống / Đang tải / Đã có ảnh / Lỗi.
class RecipeImagePicker extends StatelessWidget {
  const RecipeImagePicker({
    super.key,
    required this.imageUrl,
    required this.uploading,
    required this.uploadingBytes,
    required this.error,
    required this.onPick,
    required this.onRemove,
  });

  final String? imageUrl;
  final bool uploading;
  final Uint8List? uploadingBytes;
  final String? error;
  final VoidCallback? onPick;
  final VoidCallback? onRemove;

  static const height = 168.0;

  @override
  Widget build(BuildContext context) {
    final err = error;
    if (uploading) return _uploadingBox();
    if (err != null) return _errorBox(err);
    if (imageUrl != null) return _imageBox();
    return _emptyBox();
  }

  Widget _emptyBox() => DashedBox(
        color: AppColors.outlineStrong,
        background: AppColors.surfaceVariant,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const Key('image-empty'),
            onTap: onPick,
            borderRadius: BorderRadius.circular(16),
            child: const SizedBox(
              height: height,
              width: double.infinity,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primaryContainer,
                    child: Icon(Icons.add_photo_alternate,
                        size: 24, color: AppColors.primaryDark),
                  ),
                  SizedBox(height: 10),
                  Text('Thêm ảnh món',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary)),
                  SizedBox(height: 4),
                  Text('Tuỳ chọn · JPG, PNG, WebP, tối đa 5 MB',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _frame(Widget child) => ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(height: height, width: double.infinity, child: child),
      );

  Widget _uploadingBox() {
    final bytes = uploadingBytes;
    return _frame(Stack(
      fit: StackFit.expand,
      children: [
        if (bytes != null)
          Image.memory(bytes,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.surfaceVariant))
        else
          const ColoredBox(color: AppColors.surfaceVariant),
        ColoredBox(color: AppColors.textPrimary.withValues(alpha: 0.25)),
        Center(
          child: Container(
            width: 220,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Đang tải ảnh lên…',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: const LinearProgressIndicator(
                    minHeight: 6,
                    color: AppColors.primary,
                    backgroundColor: AppColors.outline,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ));
  }

  Widget _imageBox() => _frame(Stack(
        fit: StackFit.expand,
        children: [
          RecipeImage(url: imageUrl),
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(
              tooltip: 'Xoá ảnh',
              onPressed: onRemove,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.surface,
                fixedSize: const Size(40, 40),
              ),
              icon: const Icon(Icons.close, size: 22, color: AppColors.textPrimary),
            ),
          ),
          Positioned(
            right: 8,
            bottom: 8,
            child: FilledButton.icon(
              onPressed: onPick,
              icon: const Icon(Icons.photo_camera, size: 18),
              label: const Text('Đổi ảnh'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.textPrimary,
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.padded,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ));

  Widget _errorBox(String err) {
    final network = err == kImageUploadErrorText;
    return Container(
      key: const Key('image-error'),
      constraints: const BoxConstraints(minHeight: height),
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.error, width: 1.5),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.surface,
            child: Icon(Icons.warning_amber_rounded, size: 24, color: AppColors.error),
          ),
          const SizedBox(height: 8),
          Text(err,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onErrorContainer)),
          const SizedBox(height: 2),
          Text(
            network
                ? 'Kiểm tra kết nối mạng rồi chọn lại ảnh.'
                : 'Chọn ảnh JPG, PNG hoặc WebP nhỏ hơn 5 MB.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.onErrorContainer),
          ),
          TextButton(
            onPressed: onPick,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              minimumSize: const Size(0, 48),
              textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            child: const Text('Chọn ảnh khác'),
          ),
        ],
      ),
    );
  }
}
