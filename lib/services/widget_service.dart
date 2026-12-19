import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/weather_location.dart';
import '../models/weather_data.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../data/iranian_holidays.dart';
import 'calendar_update_service.dart';
import 'events_service.dart';
import '../utils/app_log.dart';

/// انتخاب ایموجی پوشش ابر متناسب با وضعیت هوا و زمان روز/شب.
String _cloudCoverageEmoji(WeatherData? weather, bool isDay) {
  final desc = weather?.description ?? '';

  if (desc.contains('برف')) return '🌨️';
  if (desc.contains('رعد') || desc.contains('طوفان')) return '⛈️';
  if (desc.contains('باران') || desc.contains('بارش')) return isDay ? '🌦️' : '🌧️';
  if (desc.contains('ابری') && !desc.contains('کمی') && !desc.contains('نیمه')) {
    return '☁️';
  }
  if (desc.contains('ابر')) {
    // کمی ابری / نیمه‌ابری
    return isDay ? '🌤️' : '🌥️';
  }
  if (desc.contains('صاف') || desc.contains('آفتاب')) {
    return isDay ? '☀️' : '🌙';
  }
  // مقدار پیش‌فرض وقتی توضیحی در دسترس نیست
  return isDay ? '🌤️' : '🌙';
}

/// این سرویس اطلاعات لازم برای ویجت صفحه اصلی گوشی (شهر، دما، تاریخ قمری و
/// مناسبت‌های امروز) را در حافظه مشترک با بخش بومی اندروید ذخیره
/// می‌کند و به ویجت اعلام می‌کند که خودش را بازسازی کند.
class WidgetService {
  static const _pinChannel = MethodChannel('com.myassistant.app/widget_pin');
  static const _promptShownKey = 'widget_prompt_shown';

  static const String androidWidgetName = 'WeatherClockWidgetProvider';

  /// بروزرسانی اطلاعات ویجت با آخرین وضعیت آب‌وهوای اولین لوکیشن و مناسبت‌های
  /// امروز. توجه: ساعت، هفته، تاریخِ شمسی و میلادی دیگر
  /// اینجا محاسبه نمی‌شوند؛ چون سمتِ بومیِ ویجت
  /// (WeatherClockWidgetProvider.kt) خودش آن‌ها را هر دقیقه زنده محاسبه
  /// می‌کند تا حتی بلافاصله بعد از روشن‌شدنِ گوشی هم درست باشند. فقط
  /// تاریخِ قمری همچنان اینجا محاسبه و ذخیره می‌شود، چون تقویمِ اُم‌القرا
  /// جدولی است و معادلِ ساده‌ی بومی ندارد.
  static Future<void> updateWidgetData({
    WeatherLocation? location,
    WeatherData? weather,
  }) async {
    try {
      final gDate = DateTime.now();
      final hijri = HijriCalendar.fromDate(gDate);
      final dateHijri = '${hijri.hDay} ${hijriMonthNamesFa[hijri.hMonth - 1]}';

      final occasions = await _todayOccasions();

      final hour = gDate.hour;
      final isDay = hour >= 6 && hour < 18;

      await HomeWidget.saveWidgetData<String>('city_name', location?.name ?? '—');
      await HomeWidget.saveWidgetData<String>(
          'temperature', weather != null ? '${weather.temperature.round()}°' : '--');
      await HomeWidget.saveWidgetData<String>('weather_emoji', _cloudCoverageEmoji(weather, isDay));
      await HomeWidget.saveWidgetData<String>('date_hijri', dateHijri);
      // مناسبت‌های امروز، همراه با تاریخِ میلادیِ همان روز؛ ویجت فقط وقتی آن‌ها را
      // نشان می‌دهد که تاریخ‌شان با «امروزِ» خودش یکی باشد (تا بعد از نیمه‌شب،
      // مناسبت‌های دیروز نمایش داده نشوند).
      // تعطیل‌ها (قرمز) و مناسبت‌های غیرتعطیل (آبی) جدا ذخیره می‌شوند.
      await HomeWidget.saveWidgetData<String>('occasions_holiday_text', occasions.holidays);
      await HomeWidget.saveWidgetData<String>('occasions_other_text', occasions.others);
      await HomeWidget.saveWidgetData<String>('occasions_date', '${gDate.year}-${gDate.month}-${gDate.day}');

      await HomeWidget.updateWidget(
        androidName: androidWidgetName,
        qualifiedAndroidName: 'com.myassistant.app.$androidWidgetName',
      );
    } catch (error, stackTrace) {
      logError('WidgetService.updateWidgetData', error, stackTrace);
      // بروزرسانی ویجت اختیاری است؛ خطا نباید کل برنامه را متوقف کند
    }
  }

  /// عنوان مناسبت‌های امروز، با «،» از هم جدا شده: [holidays] تعطیلات رسمی و
  /// [others] بقیه (ملی، بین‌المللی، مذهبی و مناسبت‌های خصوصی). اگر مناسبتی
  /// نباشد یا خطایی رخ دهد، متن‌ها خالی‌اند.
  static Future<({String holidays, String others})> _todayOccasions() async {
    try {
      // در پردازشِ پس‌زمینه، فایل‌های دانلودشده با دکمه‌ی «بروزرسانی تقویم» هنوز
      // بارگذاری نشده‌اند.
      await CalendarUpdateService.loadCached();
      final events = await EventsService().getEventsForJalali(Jalali.now());
      return (
        holidays: events.where((e) => e.isHoliday).map((e) => e.title).join('، '),
        others: events.where((e) => !e.isHoliday).map((e) => e.title).join('، '),
      );
    } catch (error, stackTrace) {
      logError('WidgetService._todayOccasions', error, stackTrace);
      return (holidays: '', others: '');
    }
  }

  /// آیا قبلاً از کاربر برای افزودن ویجت سؤال شده است؟
  static Future<bool> hasPromptedBefore() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_promptShownKey) ?? false;
  }

  static Future<void> markPrompted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_promptShownKey, true);
  }

  /// نمایش دیالوگ سیستمی اندروید برای «پین کردن» ویجت به صفحه اصلی
  /// (فقط اندروید ۸ به بالا پشتیبانی می‌شود). این تأییدیه توسط خود
  /// سیستم‌عامل نمایش داده می‌شود و هیچ اپی نمی‌تواند آن را حذف کند.
  static Future<void> requestPinWidget() async {
    try {
      await _pinChannel.invokeMethod('requestPin');
    } catch (error, stackTrace) {
      logError('WidgetService.requestPinWidget', error, stackTrace);
      // روی نسخه‌های قدیمی‌تر اندروید یا خطای دیگر، بی‌صدا نادیده گرفته می‌شود
    }
  }
}
