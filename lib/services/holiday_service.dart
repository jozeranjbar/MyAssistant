import 'package:hijri/hijri_calendar.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../data/iranian_holidays.dart';
import 'calendar_update_service.dart';

/// اطلاعات تعطیلی یک روز مشخص شمسی (جمعه، تعطیلات شمسی و قمری)
class HolidayInfo {
  final bool isHoliday;
  final List<String> titles;

  /// true یعنی تعطیلیِ قمریِ این روز از محاسبه‌ی نجومی آمده (برای آن سال تقویم
  /// رسمی در برنامه نیست) و ممکن است یک روز اختلاف داشته باشد.
  final bool hasLunar;
  const HolidayInfo(this.isHoliday, this.titles, this.hasLunar);
}

/// بررسی تعطیلی یک روز: جمعه، تعطیلات ثابت شمسی و تعطیلات قمری.
///
/// برای تعطیلات قمری، اگر تقویم رسمیِ آن سال در برنامه باشد (سال‌های ۱۴۰۵ و
/// ۱۴۰۶ آماده است، یا از «بروزرسانی تقویم» دانلود شده)، همان استفاده می‌شود؛
/// وگرنه محاسبه‌ی نجومیِ تقویم هجری.
///
/// اگر [includeFriday] false باشد، «جمعه» در عنوان‌ها نمی‌آید (برای فهرست
/// مناسبت‌ها که جمعه مناسبت نیست).
HolidayInfo checkHoliday(Jalali jDate, HijriCalendar hijri, {bool includeFriday = true}) {
  final titles = <String>[];
  var hasLunar = false;

  if (includeFriday && jDate.weekDay == 7) {
    titles.add('جمعه');
  }
  for (final h in solarHolidays) {
    if (h.month == jDate.month && h.day == jDate.day) titles.add(h.title);
  }
  final official = CalendarUpdateService.holidaysForYear(jDate.year);
  if (official != null) {
    for (final h in official) {
      if (h.month == jDate.month && h.day == jDate.day) titles.add(h.title);
    }
  } else {
    for (final h in lunarHolidays) {
      if (h.month == hijri.hMonth && h.day == hijri.hDay) {
        titles.add(h.title);
        hasLunar = true;
      }
    }
  }
  return HolidayInfo(titles.isNotEmpty, titles, hasLunar);
}
