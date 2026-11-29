import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_spacing.dart';
import '../models/group_member_model.dart';
import 'status_chip.dart';
import 'user_avatar.dart';

/// Tile anggota kelompok dengan badge peran dan tombol Keluarkan khusus Pemilik Kelompok.
class MemberTile extends StatelessWidget {
  final GroupMemberModel member;
  final bool canRemove;
  final VoidCallback? onRemove;

  const MemberTile({
    super.key,
    required this.member,
    this.canRemove = false,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final name = member.user?.fullName ?? 'Pengguna';
    final email = member.user?.email ?? '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          UserAvatar(
            name: name,
            seedId: member.userId,
            size: 44,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusChip.role(member.role),
          if (canRemove && !member.isOwner && onRemove != null) ...[
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Keluarkan anggota',
              onPressed: onRemove,
              icon: const Icon(
                Icons.person_remove_outlined,
                color: AppColors.danger,
                size: 20,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

