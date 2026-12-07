import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/profile/profile_labels.dart';

/// Đầu tab Cá nhân: avatar, tên (hoặc "Thêm tên của bạn"), email, chip Quản trị viên.
/// [onEditName] null (vd. chưa tải được hồ sơ) thì chỉ hiện email, không cho sửa tên.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    this.name,
    this.email,
    this.isAdmin = false,
    this.onEditName,
  });

  final String? name;
  final String? email;
  final bool isAdmin;
  final VoidCallback? onEditName;

  @override
  Widget build(BuildContext context) {
    final n = name;
    final initials = n == null ? '' : nameInitials(n);
    final title = n ?? (onEditName != null ? 'Thêm tên của bạn' : null);
    return Row(
      children: [
        Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: initials.isEmpty
              ? const Icon(Icons.person, size: 32, color: AppColors.primaryDark)
              : Text(
                  initials,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null)
                InkWell(
                  onTap: onEditName,
                  borderRadius: BorderRadius.circular(8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 20,
                              height: 28 / 20,
                              fontWeight: FontWeight.w700,
                              color: n == null
                                  ? AppColors.primaryDark
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Semantics(
                          label: 'Sửa tên',
                          child: const Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (email != null)
                Text(
                  email!,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    color: AppColors.textMuted,
                  ),
                ),
              if (isAdmin) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.fatContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified_user, size: 14, color: AppColors.onFatContainer),
                      SizedBox(width: 4),
                      Text(
                        'Quản trị viên',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onFatContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
