import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/favorites/favorites_repository.dart';
import 'package:elytra/features/favorites/favorites_scope.dart';

/// `light`: trên nền trắng. `onImage`: đặt trên ảnh món (chưa thích nền tối 40 %,
/// đã thích nền trắng).
enum FavoriteStyle { light, onImage }

/// Nút tim yêu thích: hình tròn 40, vùng chạm 48. Tự đọc [FavoritesScope];
/// không có scope phía trên thì không hiện gì.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.recipeId,
    this.style = FavoriteStyle.light,
  });

  final String recipeId;
  final FavoriteStyle style;

  Future<void> _toggle(BuildContext context) async {
    final store = FavoritesScope.maybeOf(context);
    if (store == null) return;
    // Lấy trước khi await: nút có thể biến mất ngay (bỏ tim trong danh sách Yêu thích)
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await store.toggle(recipeId);
    } on FavoriteException {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Chưa lưu được, thử lại')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = FavoritesScope.maybeOf(context);
    if (store == null) return const SizedBox.shrink();
    final fav = store.isFavorite(recipeId);
    final (Color bg, Color fg) = switch ((style, fav)) {
      (FavoriteStyle.light, true) => (Colors.transparent, AppColors.favorite),
      (FavoriteStyle.light, false) => (Colors.transparent, AppColors.textMuted),
      (FavoriteStyle.onImage, true) => (AppColors.surface, AppColors.favorite),
      (FavoriteStyle.onImage, false) => (
          AppColors.textPrimary.withValues(alpha: 0.4),
          AppColors.surface,
        ),
    };
    // Node riêng (không gộp vào header app bar / thẻ món) và tự mang hành động tap,
    // vì excludeSemantics bỏ luôn semantics của InkWell bên dưới
    return Semantics(
      container: true,
      button: true,
      label: fav ? 'Bỏ yêu thích' : 'Thêm vào yêu thích',
      onTap: () => _toggle(context),
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 48,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _toggle(context),
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(
                  fav ? Icons.favorite : Icons.favorite_border,
                  size: 22,
                  color: fg,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
