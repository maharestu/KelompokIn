import 'user_model.dart';

/// Entitas `files` sesuai ERD dan konvensi JSON `snake_case` Laravel.
class FileModel {
  final String id;
  final String groupId;
  final String uploadedBy;
  final String? taskId;
  final String fileName;
  final String filePath;
  final String? fileUrl;
  final String mimeType;
  final int fileSizeBytes;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final UserModel? uploader;
  final String? groupName;

  const FileModel({
    required this.id,
    required this.groupId,
    required this.uploadedBy,
    this.taskId,
    required this.fileName,
    required this.filePath,
    this.fileUrl,
    required this.mimeType,
    required this.fileSizeBytes,
    this.createdAt,
    this.updatedAt,
    this.uploader,
    this.groupName,
  });

  factory FileModel.fromJson(Map<String, dynamic> json) {
    return FileModel(
      id: json['id'].toString(),
      groupId: json['group_id'].toString(),
      uploadedBy: json['uploaded_by'].toString(),
      taskId: json['task_id']?.toString(),
      fileName: (json['file_name'] as String?) ?? '',
      filePath: (json['file_path'] as String?) ?? '',
      fileUrl: json['file_url'] as String?,
      mimeType: (json['mime_type'] as String?) ?? 'application/octet-stream',
      fileSizeBytes: (json['file_size_bytes'] as num?)?.toInt() ?? 0,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      uploader: json['uploader'] is Map<String, dynamic>
          ? UserModel.fromJson(json['uploader'] as Map<String, dynamic>)
          : null,
      groupName: json['group_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'group_id': groupId,
      'uploaded_by': uploadedBy,
      'task_id': taskId,
      'file_name': fileName,
      'file_path': filePath,
      'file_url': fileUrl,
      'mime_type': mimeType,
      'file_size_bytes': fileSizeBytes,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      if (uploader != null) 'uploader': uploader!.toJson(),
      if (groupName != null) 'group_name': groupName,
    };
  }

  FileModel copyWith({
    String? id,
    String? groupId,
    String? uploadedBy,
    String? taskId,
    String? fileName,
    String? filePath,
    String? fileUrl,
    String? mimeType,
    int? fileSizeBytes,
    DateTime? createdAt,
    DateTime? updatedAt,
    UserModel? uploader,
    String? groupName,
  }) {
    return FileModel(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      uploadedBy: uploadedBy ?? this.uploadedBy,
      taskId: taskId ?? this.taskId,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      fileUrl: fileUrl ?? this.fileUrl,
      mimeType: mimeType ?? this.mimeType,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      uploader: uploader ?? this.uploader,
      groupName: groupName ?? this.groupName,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}

