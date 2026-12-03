import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/community/community_models.dart';
import 'package:elytra/features/community/community_tab.dart';
import 'package:elytra/features/recipes/widgets/recipe_card.dart';

/// Thẻ món cộng đồng: [RecipeCard] (có tim) + dòng tác giả
/// "bởi {authorName} · {n ngày trước}".
class CommunityRecipeCard extends StatelessWidget {
  const CommunityRecipeCard({
    super.key,
    required this.recipe,
    required this.now,
    this.onTap,
  });

  final CommunityRecipe recipe;

  /// Giờ VN hiện tại (để tính "n ngày trước").
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final at = recipe.submittedAt;
    final line = at == null
        ? 'bởi ${recipe.authorName}'
        : 'bởi ${recipe.authorName} · ${relativeDays(at, now)}';
    return RecipeCard(
      recipe: recipe.toRecipe(),
      onTap: onTap ?? () {},
      footer: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          children: [
            AuthorAvatar(name: recipe.authorName, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                line,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Avatar tròn chữ cái đầu tên tác giả (nền primaryContainer).
class AuthorAvatar extends StatelessWidget {
  const AuthorAvatar({super.key, required this.name, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primaryContainer,
        shape: BoxShape.circle,
      ),
      child: Text(
        authorInitials(name),
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }
}
