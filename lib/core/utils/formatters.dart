import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static final DateFormat _dateOnly = DateFormat('MMM d, yyyy');
  static final DateFormat _dateFull = DateFormat('MMMM d, yyyy');
  static final DateFormat _monthYear = DateFormat('MMM yyyy');
  static final DateFormat _time = DateFormat('HH:mm');

  static String dateOnly(DateTime d) => _dateOnly.format(d);
  static String dateFull(DateTime d) => _dateFull.format(d);
  static String monthYear(DateTime d) => _monthYear.format(d);
  static String timeOfDay(DateTime d) => _time.format(d);

  static String timestamp(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  static String timestampLong(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m ${seconds}s';
    }
    return '${minutes}m ${seconds}s';
  }

  static String compactNumber(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }
}
