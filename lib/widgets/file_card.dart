import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_spacing.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/file_formatter.dart';
import '../models/file_model.dart';

/// Kartu file repositori dengan ikon ekstensi, ukuran, dan menu Unduh / Hapus.
class FileCard extends StatelessWidget {
  final FileModel file;
  final bool canDelete;
  final bool showGroupName;
  final VoidCallback onDownload;
  final VoidCallback onDelete;

  const FileCard({
    super.key,
    required this.file,
    required this.canDelete,
    this.showGroupName = true,
    required this.onDownload,
    required this.onDelete,
  });

  (IconData, Color) _iconForMime(String mime, String name) {
    final lower = name.toLowerCase();
    if (mime.contains('pdf') || lower.endsWith('.pdf')) {
      return (Icons.picture_as_pdf_rounded, AppColors.danger);
    }
    if (mime.contains('image') ||
        lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg')) {
      return (Icons.image_rounded, AppColors.info);
    }
    if (mime.contains('zip') ||
        mime.contains('archive') ||
        lower.endsWith('.zip') ||
        lower.endsWith('.rar')) {
      return (Icons.folder_zip_rounded, AppColors.warning);
    }
    if (mime.contains('word') ||
        lower.endsWith('.doc') ||
        lower.endsWith('.docx')) {
      return (Icons.description_rounded, AppColors.primary);
    }
    return (Icons.insert_drive_file_rounded, AppColors.textSecondary);
  }

  @override
  Widget build(BuildContext context) {
    final (iconData, iconColor) = _iconForMime(file.mimeType, file.fileName);
    final sizeText = FileFormatter.formatBytes(file.fileSizeBytes);
    final dateText = file.createdAt != null
        ? DateFormatter.formatShortDate(file.createdAt!)
        : '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(iconData, color: iconColor, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    sizeText,
                    if (showGroupName && file.groupName != null) file.groupName!,
                    if (dateText.isNotEmpty) dateText,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                ),
                if (file.uploader != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Diunggah oleh ${file.uploader!.fullName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
            onSelected: (value) {
              if (value == 'download') onDownload();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'download',
                child: Row(
                  children: [
                    Icon(Icons.download_rounded, size: 18),
                    SizedBox(width: 10),
                    Text('Unduh File'),
                  ],
                ),
              ),
              if (canDelete)
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppColors.danger,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Hapus File',
                        style: TextStyle(color: AppColors.danger),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

