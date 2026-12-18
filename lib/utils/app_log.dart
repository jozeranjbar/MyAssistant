import 'package:flutter/foundation.dart';

/// ثبتِ خطاهای «بی‌صدا». جاهایی که برنامه عمداً خطا را نادیده می‌گیرد (مثلاً
/// داده‌ی خراب، نبودِ اینترنت یا قابلیت اختیاری) به‌جای `catch (_) {}` خالی،
/// خطا را اینجا ثبت می‌کند تا موقع عیب‌یابی (مثلاً با `flutter logs` یا Logcat
/// اندروید) دیده شود. رفتارِ برنامه برای کاربر تغییری نمی‌کند.
void logError(String where, Object error, [StackTrace? stackTrace]) {
  debugPrint('[$where] $error');
  if (kDebugMode && stackTrace != null) {
    debugPrint('$stackTrace');
  }
}
