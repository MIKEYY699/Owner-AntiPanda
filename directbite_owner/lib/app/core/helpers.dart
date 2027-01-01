import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_colors.dart';
import 'app_theme.dart';

String money(num value) => 'Rs ${NumberFormat('#,##0').format(value)}';
String timeOf(DateTime d) => DateFormat('h:mm a').format(d.toLocal());
String dateTimeOf(DateTime d) =>
    DateFormat('d MMM, h:mm a').format(d.toLocal());

/// "11:30 PM" style text (the customer app shows this text as-is).
String formatTimeOfDay(TimeOfDay t) {
  final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
  final minute = t.minute.toString().padLeft(2, '0');
  final period = t.period == DayPeriod.am ? 'AM' : 'PM';
  return '$hour:$minute $period';
}

/// The other way round. Null when [text] is something else.
TimeOfDay? parseTimeOfDay(String text) {
  final date = DateFormat('h:mm a').tryParse(text.trim().toUpperCase());
  return date == null ? null : TimeOfDay.fromDateTime(date);
}

/// Turns technical errors into short sentences a person can understand.
String friendlyError(Object e) {
  if (e is AuthException) return e.message;
  if (e is PostgrestException) {
    if (e.code == '42501') return 'You do not have permission to do that.';
    if (e.code == '23505')
      return 'That value is already used. Please choose another.';
    if (e.code == 'PGRST204' && e.message.contains("'l")) {
      return 'The map is not set up in the database yet. '
          'Run service_area.sql in Supabase first.';
    }
    if (e.code == 'PGRST204' && e.message.contains('tax_percent')) {
      return 'GST is not set up in the database yet. '
          'Run restaurant_gst.sql in Supabase first.';
    }
    return e.message;
  }
  final text = e.toString();
  if (text.contains('SocketException') ||
      text.contains('Failed host lookup') ||
      text.contains('ClientException')) {
    return 'No internet connection. Please try again.';
  }
  return text.replaceFirst('Exception: ', '');
}

String plural(int count, String word, [String? many]) =>
    '$count ${count == 1 ? word : many ?? '${word}s'}';

void showError(Object e) =>
    _show(friendlyError(e), AppColors.destructive, Icons.error_rounded);

/// [bottom] keeps the message clear of buttons at the bottom of the page.
void showSuccess(String message, {double bottom = 96}) => _show(
  message,
  AppColors.success,
  Icons.check_circle_rounded,
  bottom: bottom,
);

void showInfo(String message) =>
    _show(message, AppColors.accent, Icons.info_rounded);

/// A notification that came in while the app is open.
void showNews(String title, String message, {VoidCallback? onTap}) => _show(
  message,
  AppColors.accent,
  Icons.notifications_rounded,
  title: title,
  onTap: onTap,
);

/// The same small dark message as in the customer app.
void _show(
  String message,
  Color accent,
  IconData icon, {
  double bottom = 96,
  String? title,
  VoidCallback? onTap,
}) {
  if (Get.isSnackbarOpen) Get.closeCurrentSnackbar();
  Get.showSnackbar(
    GetSnackBar(
      messageText: Row(
        children: [
          Icon(icon, size: 19, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title == null ? message : '$title\n$message',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 12),
            const Text(
              'View',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
      backgroundColor: AppColors.inverse,
      margin: EdgeInsets.fromLTRB(16, 0, 16, bottom),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderRadius: 16,
      duration: Duration(milliseconds: onTap == null ? 2800 : 5000),
      onTap: onTap == null
          ? null
          : (_) {
              Get.closeCurrentSnackbar();
              onTap();
            },
      snackPosition: SnackPosition.BOTTOM,
      // Swiping it away would need an invisible area around it that also
      // blocks the tab bar below. It leaves by itself soon enough.
      isDismissible: false,
    ),
  );
}

Future<bool> confirmDialog(
  String title,
  String message, {
  String confirmLabel = 'Delete',
  String cancelLabel = 'Cancel',
}) async {
  final result = await Get.dialog<bool>(
    CurrentTheme(
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.destructiveFill,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

void showSheet(Widget sheet) => Get.bottomSheet<void>(
  CurrentTheme(builder: (_) => sheet),
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  barrierColor: Colors.black54,
);

/// Sheets and dialogs keep the theme they were opened with. This gives them
/// the one in use now, also when it changes while they are open.
class CurrentTheme extends StatelessWidget {
  const CurrentTheme({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.current,
    child: Builder(builder: builder),
  );
}
