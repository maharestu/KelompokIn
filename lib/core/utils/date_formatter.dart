import 'package:intl/intl.dart';

/// Helper pemformatan tanggal Bahasa Indonesia tanpa memerlukan inisialisasi locale eksternal.
abstract final class DateFormatter {
  static const List<String> _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Contoh: `14 Oktober 2026`
  static String formatFullDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day} ${_months[local.month - 1]} ${local.year}';
  }

  /// Contoh: `14 Okt 2026`
  static String formatShortDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day} ${_shortMonths[local.month - 1]} ${local.year}';
  }

  /// Contoh: `Oktober 2026`
  static String formatMonthYear(DateTime date) {
    final local = date.toLocal();
    return '${_months[local.month - 1]} ${local.year}';
  }

  /// Contoh: `14 Okt · 09:30`
  static String formatDateTime(DateTime date) {
    final local = date.toLocal();
    final time = DateFormat('HH:mm').format(local);
    return '${formatShortDate(local)} · $time';
  }

  /// Menghitung sisa hari dari hari ini (mengabaikan jam).
  static int daysUntil(DateTime dueDate, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final target = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return target.difference(todayDate).inDays;
  }

  /// Label status deadline relatif yang ramah mahasiswa.
  static String relativeDeadlineLabel(DateTime dueDate, {bool isDone = false}) {
    if (isDone) return 'Selesai';
    final diff = daysUntil(dueDate);
    if (diff < 0) return 'Terlambat ${diff.abs()} hari';
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Besok';
    if (diff <= 7) return '$diff hari lagi';
    return formatShortDate(dueDate);
  }
}

