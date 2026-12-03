import 'package:intl/intl.dart';

/// Kelas pembantu untuk memformat tanggal dan waktu agar konsisten di seluruh UI.
class DateHelper {
  /// Format tanggal lengkap, contoh: 02 Des 2026
  static String formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy').format(date);
  }

  /// Format jam dan menit, contoh: 08:30
  static String formatTime(DateTime date) {
    return DateFormat('HH:mm').format(date);
  }

  /// Format tanggal dan jam sekaligus, contoh: 02 Des 2026, 08:30
  static String formatDateTime(DateTime date) {
    return DateFormat('dd MMM yyyy, HH:mm').format(date);
  }
}
