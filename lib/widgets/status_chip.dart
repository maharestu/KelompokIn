import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../models/group_member_model.dart';
import '../models/task_model.dart';

/// Chip status serbaguna untuk status tugas, prioritas, peran kelompok, atau label deadline.
class StatusChip extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;

  const StatusChip({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
  });

  factory StatusChip.taskStatus(TaskStatus status) {
    return switch (status) {
      TaskStatus.todo => const StatusChip(
          label: 'Belum Dikerjakan',
          backgroundColor: AppColors.surfaceSubtle,
          foregroundColor: AppColors.textSecondary,
          icon: Icons.radio_button_unchecked_rounded,
        ),
      TaskStatus.inProgress => const StatusChip(
          label: 'Dikerjakan',
          backgroundColor: AppColors.infoLight,
          foregroundColor: AppColors.info,
          icon: Icons.timelapse_rounded,
        ),
      TaskStatus.done => const StatusChip(
          label: 'Selesai',
          backgroundColor: AppColors.successLight,
          foregroundColor: AppColors.success,
          icon: Icons.check_circle_rounded,
        ),
    };
  }

  factory StatusChip.priority(TaskPriority priority) {
    return switch (priority) {
      TaskPriority.low => const StatusChip(
          label: 'Prioritas Rendah',
          backgroundColor: AppColors.surfaceSubtle,
          foregroundColor: AppColors.textSecondary,
        ),
      TaskPriority.medium => const StatusChip(
          label: 'Prioritas Sedang',
          backgroundColor: AppColors.warningLight,
          foregroundColor: AppColors.warning,
        ),
      TaskPriority.high => const StatusChip(
          label: 'Prioritas Tinggi',
          backgroundColor: AppColors.dangerLight,
          foregroundColor: AppColors.danger,
        ),
    };
  }

  factory StatusChip.role(GroupRole role) {
    return switch (role) {
      GroupRole.owner => const StatusChip(
          label: 'Pemilik',
          backgroundColor: AppColors.primaryLight,
          foregroundColor: AppColors.primaryDark,
          icon: Icons.verified_user_outlined,
        ),
      GroupRole.member => const StatusChip(
          label: 'Anggota',
          backgroundColor: AppColors.surfaceSubtle,
          foregroundColor: AppColors.textSecondary,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13.5, color: foregroundColor),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: foregroundColor,
            ),
          ),
        ],
      ),
    );
  }
}

