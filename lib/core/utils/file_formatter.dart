/// Helper untuk memformat ukuran file (`file_size_bytes`) dan validasi batas 10 MB.
abstract final class FileFormatter {
  /// Batas maksimal ukuran file upload: 10 MB (10 * 1024 * 1024 bytes).
  static const int maxUploadBytes = 10 * 1024 * 1024;
  static const String maxUploadLabel = '10 MB';

  static bool isWithinSizeLimit(int bytes) =>
      bytes > 0 && bytes <= maxUploadBytes;

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB'];
    var size = bytes.toDouble();
    var unitIndex = 0;
    while (size >= 1024 && unitIndex < units.length - 1) {
      size /= 1024;
      unitIndex++;
    }
    final decimals = unitIndex == 0 ? 0 : (size >= 10 ? 1 : 2);
    return '${size.toStringAsFixed(decimals)} ${units[unitIndex]}';
  }

  static String extensionLabel(String fileName, {String? mimeType}) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex != -1 && dotIndex < fileName.length - 1) {
      return fileName.substring(dotIndex + 1).toUpperCase();
    }
    if (mimeType != null && mimeType.contains('/')) {
      return mimeType.split('/').last.toUpperCase();
    }
    return 'FILE';
  }
}

