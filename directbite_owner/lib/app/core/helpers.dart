import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_theme.dart';

String money(num value) => 'Rs ${NumberFormat('#,##0').format(value)}';
String timeOf(DateTime d) => DateFormat('h:mm a').format(d.toLocal());
String dateTimeOf(DateTime d) => DateFormat('d MMM, h:mm a').format(d.toLocal());

/// "11:30 PM" style text (the customer app shows this text as-is).
String formatTimeOfDay(TimeOfDay t) {
  final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
  final minute = t.minute.toString().padLeft(2, '0');
  final period = t.period == DayPeriod.am ? 'AM' : 'PM';
  return '$hour:$minute $period';
}

/// Turns technical errors into short sentences a person can understand.
String friendlyError(Object e) {
  if (e is AuthException) return e.message;
  if (e is PostgrestException) {
    if (e.code == '42501') return 'You do not have permission to do that.';
    if (e.code == '23505') return 'That value is already used. Please choose another.';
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

void showError(Object e) {
  Get.snackbar(
    'Something went wrong',
    friendlyError(e),
    snackPosition: SnackPosition.BOTTOM,
    backgroundColor: AppColors.danger,
    colorText: Colors.white,
    margin: const EdgeInsets.all(12),
  );
}

void showSuccess(String message) {
  Get.snackbar(
    'Done',
    message,
    snackPosition: SnackPosition.BOTTOM,
    backgroundColor: AppColors.success,
    colorText: Colors.white,
    margin: const EdgeInsets.all(12),
    duration: const Duration(seconds: 2),
  );
}

Future<void> showSavedDialog({
  required String title,
  required String message,
  String buttonLabel = 'OK',
}) async {
  await Get.dialog<void>(
    Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.successSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 38),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Get.back(),
                child: Text(buttonLabel),
              ),
            ),
          ],
        ),
      ),
    ),
    barrierDismissible: true,
  );
}

Future<bool> confirmDialog(String title, String message, {String confirmLabel = 'Delete'}) async {
  final result = await Get.dialog<bool>(
    AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Get.back(result: true),
          child: Text(confirmLabel, style: const TextStyle(color: AppColors.danger)),
        ),
      ],
    ),
  );
  return result ?? false;
}
