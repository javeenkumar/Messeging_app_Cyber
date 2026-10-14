import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static final DateFormat _timeFormat = DateFormat('HH:mm');
  static final DateFormat _dateFormat = DateFormat('MMM d, yyyy');
  static final DateFormat _fullFormat = DateFormat('MMM d, yyyy • HH:mm:ss');

  static String formatTime(DateTime dateTime) => _timeFormat.format(dateTime);
  static String formatDate(DateTime dateTime) => _dateFormat.format(dateTime);
  static String formatFull(DateTime dateTime) => _fullFormat.format(dateTime);

  static String formatRelative(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return _dateFormat.format(dateTime);
    }
  }
}
