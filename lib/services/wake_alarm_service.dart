import 'dart:typed_data';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../utils/app_log.dart';

/// یک گزینه‌ی صدا برای زنگِ بیدارباش. یا یک فایلِ موسیقیِ واقعی (که در
/// android/app/src/main/res/raw/ گذاشته شده) یا یکی از صداهای پیش‌فرضِ
/// خودِ گوشی است.
class WakeAlarmSound {
  final String label;

  /// اسمِ فایلِ raw، بدون پسوند (مثلاً برای wake_calm_1.mp3 مقدارِ
  /// 'wake_calm_1'). برای افزودنِ یک موسیقیِ آرامِ دیگر: فایلِ mp3 را با یک
  /// اسمِ ساده (فقط حروفِ کوچکِ انگلیسی/عدد/زیرخط) در همان پوشه بگذار و یک
  /// آیتمِ جدید با rawResourceName متناظر به لیستِ زیر اضافه کن.
  final String? rawResourceName;

  /// آدرسِ یکی از صداهای پیش‌فرضِ سیستم (وقتی rawResourceName نداریم).
  final String? androidUri;

  /// طولِ تقریبیِ فایل/صدا؛ برای زمان‌بندیِ «تکرارِ دوم» استفاده می‌شود
  /// (اجرای دوباره‌ی همان صدا، درست بعد از تمام‌شدنِ اجرای اول).
  final int durationSeconds;

  const WakeAlarmSound(
    this.label, {
    this.rawResourceName,
    this.androidUri,
    this.durationSeconds = 5,
  }) : assert(rawResourceName != null || androidUri != null);

  AndroidNotificationSound toAndroidSound() {
    if (rawResourceName != null) {
      return RawResourceAndroidNotificationSound(rawResourceName!);
    }
    return UriAndroidNotificationSound(androidUri!);
  }
}

const List<WakeAlarmSound> wakeAlarmSounds = [
  WakeAlarmSound('موسیقی آرام', rawResourceName: 'wake_calm_1', durationSeconds: 29),
  WakeAlarmSound('صدای پیش‌فرض اعلان', androidUri: 'content://settings/system/notification_sound'),
  WakeAlarmSound('صدای پیش‌فرض زنگ هشدار', androidUri: 'content://settings/system/alarm_alert'),
  WakeAlarmSound('صدای پیش‌فرض رینگ‌تون', androidUri: 'content://settings/system/ringtone'),
];

/// شناسه‌ی اکشنِ دکمه‌ی «قطع» روی اعلانِ بیدارباش. notification_service.dart
/// این مقدار را برای تشخیصِ اینکه کدام دکمه زده شده چک می‌کند.
const String wakeAlarmStopActionId = 'stop_wake_alarm';

class WakeAlarmSettings {
  final bool enabled;
  final int hour;
  final int minute;
  final int soundIndex;

  const WakeAlarmSettings({
    required this.enabled,
    required this.hour,
    required this.minute,
    required this.soundIndex,
  });

  String get timeLabel => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  WakeAlarmSound get sound => wakeAlarmSounds[soundIndex.clamp(0, wakeAlarmSounds.length - 1)];
}

/// زمان‌بندیِ یک اعلانِ روزانه (با استفاده از همان زیرساختِ
/// flutter_local_notifications که برای بقیه‌ی یادآوری‌ها استفاده می‌شود) که
/// به‌عنوان زنگِ بیدارباش عمل می‌کند. کاملاً مستقل از سیستمِ یادآوریِ عادی
/// است تا به کدِ آن دست نخورد.
class WakeAlarmService {
  static const _keyEnabled = 'wake_alarm_enabled';
  static const _keyHour = 'wake_alarm_hour';
  static const _keyMinute = 'wake_alarm_minute';
  static const _keySoundIndex = 'wake_alarm_sound_index';

  /// شناسه‌ی ثابتِ اعلانِ بیدارباش (خارج از محدوده‌ی شناسه‌های یادآوری‌های عادی)
  static const int notificationId = 999900001;
  static const int notificationIdEcho = 999900003;
  static const int _testNotificationId = 999900002;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  Future<WakeAlarmSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return WakeAlarmSettings(
      enabled: prefs.getBool(_keyEnabled) ?? false,
      hour: prefs.getInt(_keyHour) ?? 7,
      minute: prefs.getInt(_keyMinute) ?? 0,
      soundIndex: prefs.getInt(_keySoundIndex) ?? 0,
    );
  }

  Future<void> save(WakeAlarmSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyEnabled, settings.enabled);
    await prefs.setInt(_keyHour, settings.hour);
    await prefs.setInt(_keyMinute, settings.minute);
    await prefs.setInt(_keySoundIndex, settings.soundIndex);

    if (settings.enabled) {
      await _schedule(settings);
    } else {
      await _plugin.cancel(notificationId);
      await _plugin.cancel(notificationIdEcho);
    }
  }

  /// دوباره زمان‌بندی‌کردنِ بیدارباشِ ذخیره‌شده (برای بعد از باز شدنِ برنامه
  /// یا روشن‌شدنِ گوشی، دقیقاً مثلِ بقیه‌ی یادآوری‌ها)
  Future<void> reschedule() async {
    final settings = await load();
    if (settings.enabled) {
      await _schedule(settings);
    }
  }

  Future<void> _schedule(WakeAlarmSettings settings) async {
    // شناسه‌ی کانال باید شاملِ ایندکسِ صدا باشد، چون در اندروید ۸ به بعد
    // صدای یک کانال فقط در اولین ساختش قابل تعیین است.
    final channelId = 'wake_alarm_channel_${settings.soundIndex}';
    const stopAction = AndroidNotificationAction(
      wakeAlarmStopActionId,
      'قطع زنگ',
      cancelNotification: true,
      showsUserInterface: false,
    );
    final androidDetails = AndroidNotificationDetails(
      channelId,
      'زنگ بیدارباش',
      channelDescription: 'زنگِ روزانه‌ی بیدار کردن',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: settings.sound.toAndroidSound(),
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 400, 250, 400, 250, 400]),
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      actions: const [stopAction],
    );
    final details = NotificationDetails(android: androidDetails);

    final now = DateTime.now();
    var next = DateTime(now.year, now.month, now.day, settings.hour, settings.minute);
    if (!next.isAfter(now)) {
      next = next.add(const Duration(days: 1));
    }
    final scheduledDate = tz.TZDateTime.from(next, tz.local);
    // نوبتِ دوم (تکرارِ صدا)، درست بعد از تمام‌شدنِ اجرای اول.
    final scheduledDateEcho =
        tz.TZDateTime.from(next.add(Duration(seconds: settings.sound.durationSeconds)), tz.local);

    final androidImpl =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final canExact = await androidImpl?.canScheduleExactNotifications() ?? true;
    final scheduleMode =
        canExact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;

    // قبل از هر schedule جدید، هر دو اعلانِ قبلی (اصلی + تکرارِ صدا) صریحاً
    // لغو می‌شوند. قبلاً این کار انجام نمی‌شد و اگر مثلاً کاربر چند بار پشتِ
    // سرِ هم ساعت یا صدا را عوض می‌کرد، یا اگر همین متد بعد از تغییرِ
    // Time Zone دوباره صدا زده می‌شد (نگاه کنید به reschedule() و
    // background_service.dart)، ریسکِ باقی‌ماندنِ یک زمان‌بندیِ قدیمی/یتیم
    // با کانال یا صدای اشتباه وجود داشت. لغوِ صریح، این وضعیت را غیرممکن
    // می‌کند: همیشه دقیقاً یک نسخه‌ی تازه از هر دو اعلان فعال است.
    await _plugin.cancel(notificationId);
    await _plugin.cancel(notificationIdEcho);

    // زمان‌بندیِ اعلان‌ها نباید کلِ برنامه یا صفحه‌ی تنظیمات را کرش بدهد؛
    // بعضی OEMها (مثلاً شیائومی/هواوی) حتی وقتی مجوزِ Alarms&Reminders داده
    // شده، گاهی هنگامِ زمان‌بندیِ اعلانِ Alarm-category استثنا می‌دهند.
    try {
      await _plugin.zonedSchedule(
        notificationId,
        '⏰ وقتِ بیدار شدنه',
        'زنگِ بیدارباشِ شما به صدا در آمد',
        scheduledDate,
        details,
        androidScheduleMode: scheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
      await _plugin.zonedSchedule(
        notificationIdEcho,
        '⏰ وقتِ بیدار شدنه',
        'زنگِ بیدارباشِ شما به صدا در آمد',
        scheduledDateEcho,
        details,
        androidScheduleMode: scheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (error, stackTrace) {
      logError('WakeAlarmService._schedule', error, stackTrace);
      // اگر زمان‌بندی به هر دلیلی (مثلاً محدودیتِ خاصِ یک OEM) شکست بخورد،
      // حداقل ذخیره‌ی تنظیمات (save/_persist در صفحه) کرش نمی‌کند؛
      // reschedule() دوره‌ای در background_service دوباره تلاش خواهد کرد.
    }
  }

  /// پخشِ آزمایشیِ یکی از صداها، ۳ ثانیه دیگر، تا کاربر قبل از انتخابِ
  /// نهایی بتواند صدا را بشنود.
  Future<void> testSound(int soundIndex) async {
    final sound = wakeAlarmSounds[soundIndex.clamp(0, wakeAlarmSounds.length - 1)];
    final androidDetails = AndroidNotificationDetails(
      'wake_alarm_test_channel_$soundIndex',
      'تستِ صدای بیدارباش',
      channelDescription: 'پخشِ آزمایشیِ صدای انتخاب‌شده',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: sound.toAndroidSound(),
      category: AndroidNotificationCategory.alarm,
      actions: const [
        AndroidNotificationAction(wakeAlarmStopActionId, 'قطع', cancelNotification: true, showsUserInterface: false),
      ],
    );
    final details = NotificationDetails(android: androidDetails);
    final scheduledDate = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 3));

    final androidImpl =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final canExact = await androidImpl?.canScheduleExactNotifications() ?? true;

    await _plugin.zonedSchedule(
      _testNotificationId,
      'تستِ صدا',
      sound.label,
      scheduledDate,
      details,
      androidScheduleMode:
          canExact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}
