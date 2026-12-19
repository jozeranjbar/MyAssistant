import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'calendar_update_service.dart';
import 'holiday_service.dart';
import '../utils/app_log.dart';

class CalendarEvent {
  final String? id; // فقط برای مناسبت‌های خصوصی پر می‌شود (برای حذف لازم است)
  final String title;
  final String description;
  final bool isPublic;
  final int month; // ماه شمسی
  final int day; // روز شمسی
  final int? year; // برای مناسبت‌های خصوصی و مناسبت‌های «مخصوصِ یک سال» (تعطیلات و مناسبت‌های مذهبی)

  /// true برای تعطیلات رسمی (دولتی و مذهبی)؛ این‌ها را نمی‌شود از فهرست حذف کرد.
  final bool isHoliday;

  CalendarEvent({
    this.id,
    required this.title,
    this.description = '',
    required this.isPublic,
    required this.month,
    required this.day,
    this.year,
    this.isHoliday = false,
  });
}

/// این سرویس مناسبت‌های «عمومی» را با مناسبت‌های «خصوصی» که کاربر اضافه کرده
/// (ذخیره‌شده در SharedPreferences) ترکیب می‌کند.
///
/// مناسبت‌های عمومی از فایل events.json می‌آیند: اگر کاربر با دکمه‌ی «بروزرسانی
/// تقویم» فایل تازه را دانلود کرده باشد همان، وگرنه فایل داخل برنامه
/// (assets/events.json). هر آیتم یکی از این سه نوع تاریخ را دارد:
///  - `date` (شمسی، مثل `02-12`): مناسبت‌های ملی و رسمی
///  - `gregorianDate` (میلادی، مثل `2026-03-08`): مناسبت‌های بین‌المللی
///  - `hijri` (قمری، مثل `08-03`): مناسبت‌های مذهبی
/// حذف یک مناسبت عمومی به معنای «پنهان کردن» آن است (چون از فایل واقعاً حذف
/// نمی‌شود)، اما مناسبت‌های خصوصی واقعاً حذف می‌شوند.
class EventsService {
  static List<Map<String, dynamic>>? _publicEventsCache;
  static int _loadedRevision = -1;

  static const _privateEventsKey = 'private_events_v2';
  static const _hiddenPublicKey = 'hidden_public_events_v1';

  Future<void> _ensureLoaded() async {
    final revision = CalendarUpdateService.revision.value;
    if (_publicEventsCache != null && _loadedRevision == revision) return;
    _loadedRevision = revision;

    // ۱) فایل دانلودشده با دکمه‌ی «بروزرسانی تقویم»
    final downloaded = CalendarUpdateService.cachedOccasionsJson;
    if (downloaded != null) {
      try {
        _publicEventsCache = CalendarUpdateService.parseOccasions(downloaded);
        return;
      } catch (error, stackTrace) {
        logError('EventsService._ensureLoaded(downloaded)', error, stackTrace);
      }
    }
    // ۲) فایل داخل برنامه
    try {
      final raw = await rootBundle.loadString('assets/events.json');
      _publicEventsCache = CalendarUpdateService.parseOccasions(raw);
    } catch (error, stackTrace) {
      logError('EventsService._ensureLoaded', error, stackTrace);
      _publicEventsCache = [];
    }
  }

  String _publicKey(String date, String title) => '$date|$title';

  Future<Set<String>> _getHiddenKeys() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_hiddenPublicKey);
    return raw?.toSet() ?? {};
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// آیا مناسبتِ [e] (از نوع شمسی یا میلادی) در همین روز است؟
  /// مناسبت‌های قمری جدا (در [_yearSpecificEventsFor]) بررسی می‌شوند.
  bool _matchesFixed(Map<String, dynamic> e, String shamsiKey, String gregorianKey) {
    if (e['hijri'] is String) return false;
    final g = e['gregorianDate'];
    if (g is String && g.length >= 10) return g.substring(5) == gregorianKey;
    return e['date'] == shamsiKey;
  }

  /// آیا کاربر این مناسبت را «حذف» (پنهان) کرده است؟ هم با تاریخِ شمسیِ همین
  /// روز و هم با تاریخِ ثبت‌شده در فایل مقایسه می‌شود.
  bool _isHidden(Map<String, dynamic> e, String shamsiKey, Set<String> hidden) {
    final title = e['title'] as String;
    if (hidden.contains(_publicKey(shamsiKey, title))) return true;
    final date = e['date'];
    return date is String && hidden.contains(_publicKey(date, title));
  }

  /// عنوان تعطیلات رسمیِ یک روز (بدون «جمعه»).
  List<String> _holidayTitlesOf(Jalali date) {
    final hijri = HijriCalendar.fromDate(date.toDateTime());
    return checkHoliday(date, hijri, includeFriday: false).titles;
  }

  /// آیا مناسبتِ [title] خودش همان تعطیلیِ رسمی است؟ مثلاً «نوروز» و «نوروز،
  /// آغاز سال نو» در ۱ تا ۵ فروردین، ولی نه «روز جهانی نوروز».
  bool _isHolidayTitle(String title, List<String> holidayTitles) {
    for (final h in holidayTitles) {
      if (title == h) return true;
      if (title.startsWith(h) && ' ،/-:('.contains(title[h.length])) return true;
    }
    return false;
  }

  /// آیا یکی از مناسبت‌های ثابتِ فایل در همین روز، خودش همان تعطیلیِ [title] است
  /// (مثل «نوروز» یا «نوروز، آغاز سال نو»)؟ برای جلوگیری از تکرار.
  bool _coveredByPublic(String shamsiKey, String gregorianKey, String title) {
    return (_publicEventsCache ?? [])
        .any((e) => _matchesFixed(e, shamsiKey, gregorianKey) && _isHolidayTitle(e['title'] as String, [title]));
  }

  /// مناسبت‌های «مخصوصِ یک روزِ مشخص از یک سال»: تعطیلات رسمی (دولتی و
  /// مذهبی، شمسی و قمری) و مناسبت‌های مذهبی بر پایه‌ی تاریخ قمری.
  /// [hidden] فهرست مناسبت‌های پنهان‌شده است (تعطیلات رسمی هیچ‌وقت پنهان
  /// نمی‌شوند).
  List<CalendarEvent> _yearSpecificEventsFor(Jalali date, Set<String> hidden) {
    final key = '${_two(date.month)}-${_two(date.day)}';
    final g = date.toGregorian();
    final gKey = '${_two(g.month)}-${_two(g.day)}';
    final hijri = HijriCalendar.fromDate(date.toDateTime());
    final hKey = '${_two(hijri.hMonth)}-${_two(hijri.hDay)}';
    final result = <CalendarEvent>[];

    final info = checkHoliday(date, hijri, includeFriday: false);
    for (final title in info.titles) {
      if (_coveredByPublic(key, gKey, title)) continue;
      result.add(CalendarEvent(
        title: title,
        isPublic: true,
        isHoliday: true,
        month: date.month,
        day: date.day,
        year: date.year,
      ));
    }

    for (final e in _publicEventsCache ?? const <Map<String, dynamic>>[]) {
      if (e['hijri'] != hKey) continue;
      if (_isHidden(e, key, hidden)) continue;
      result.add(CalendarEvent(
        title: e['title'] as String,
        description: (e['description'] as String?) ?? '',
        isPublic: true,
        month: date.month,
        day: date.day,
        year: date.year,
      ));
    }
    return result;
  }

  /// مناسبت‌های یک روز مشخص شمسی (برای کارت «امروز» در صفحه اصلی و پاپ‌آپ روز):
  /// تعطیلات رسمی، مناسبت‌های ملی و بین‌المللی، مناسبت‌های مذهبی و مناسبت‌های
  /// خصوصی.
  Future<List<CalendarEvent>> getEventsForJalali(Jalali date) async {
    await _ensureLoaded();
    final key = '${_two(date.month)}-${_two(date.day)}';
    final g = date.toGregorian();
    final gKey = '${_two(g.month)}-${_two(g.day)}';
    final hidden = await _getHiddenKeys();

    final holidayTitles = _holidayTitlesOf(date);
    final publicEvents = (_publicEventsCache ?? [])
        .where((e) => _matchesFixed(e, key, gKey) && !_isHidden(e, key, hidden))
        .map((e) => CalendarEvent(
              title: e['title'] as String,
              description: (e['description'] as String?) ?? '',
              isPublic: true,
              // مناسبتی که همان تعطیلیِ رسمیِ این روز است (مثل نوروز) تعطیل حساب می‌شود
              isHoliday: _isHolidayTitle(e['title'] as String, holidayTitles),
              month: date.month,
              day: date.day,
            ))
        .toList();

    final yearEvents = _yearSpecificEventsFor(date, hidden);
    final holidayEvents = [
      ...yearEvents.where((e) => e.isHoliday),
      ...publicEvents.where((e) => e.isHoliday),
    ];
    final otherYearEvents = yearEvents.where((e) => !e.isHoliday).toList();

    final privateEvents = await _getAllPrivateEvents();
    final todayPrivate = privateEvents
        .where((e) => e.month == date.month && e.day == date.day && e.year == date.year)
        .toList();

    // تعطیلات رسمی اول می‌آیند، بعد بقیه‌ی مناسبت‌ها
    return [...holidayEvents, ...publicEvents.where((e) => !e.isHoliday), ...otherYearEvents, ...todayPrivate];
  }

  /// ماه و روزِ شمسیِ نمایشیِ یک مناسبتِ ثابت (برای فهرست مناسبت‌ها): از `date`،
  /// و اگر نبود از تبدیلِ `gregorianDate` (به سالِ جاری). null یعنی تاریخِ شمسی
  /// ندارد (مثلاً مناسبت‌های قمری).
  List<int>? _displayMonthDay(Map<String, dynamic> e) {
    final date = e['date'];
    if (date is String && date.length == 5) {
      return [int.parse(date.substring(0, 2)), int.parse(date.substring(3, 5))];
    }
    final g = e['gregorianDate'];
    if (g is String && g.length >= 10) {
      try {
        final year = Jalali.now().toGregorian().year;
        final j = Gregorian(year, int.parse(g.substring(5, 7)), int.parse(g.substring(8, 10))).toJalali();
        return [j.month, j.day];
      } catch (error, stackTrace) {
        // مثلاً ۲۹ فوریه در سالِ غیرکبیسه
        logError('EventsService._displayMonthDay', error, stackTrace);
      }
    }
    return null;
  }

  /// همه مناسبت‌های عمومی (پنهان‌نشده) به‌همراه همه مناسبت‌های خصوصی، برای
  /// نمایش در صفحه «مناسبت‌ها». علاوه بر مناسبت‌های ثابتِ هر سال، تعطیلات
  /// رسمی و مناسبت‌های مذهبیِ «امسال» هم (با ذکر سال) آمده‌اند.
  Future<List<CalendarEvent>> getAllEvents() async {
    await _ensureLoaded();
    final hidden = await _getHiddenKeys();

    final thisYear = Jalali.now().year;
    final publicEvents = <CalendarEvent>[];
    for (final e in _publicEventsCache ?? const <Map<String, dynamic>>[]) {
      if (e['hijri'] is String) continue; // مناسبت‌های قمری سال‌به‌سال محاسبه می‌شوند
      final md = _displayMonthDay(e);
      if (md == null) continue;
      final key = '${_two(md[0])}-${_two(md[1])}';
      if (_isHidden(e, key, hidden)) continue;
      // آیا در سالِ جاری این مناسبت همان تعطیلیِ رسمیِ آن روز است؟ (مثل نوروز)
      var isHoliday = false;
      try {
        isHoliday = _isHolidayTitle(e['title'] as String, _holidayTitlesOf(Jalali(thisYear, md[0], md[1])));
      } catch (error, stackTrace) {
        // مثلاً ۳۰ اسفند در سالِ غیرکبیسه
        logError('EventsService.getAllEvents', error, stackTrace);
      }
      publicEvents.add(CalendarEvent(
        title: e['title'] as String,
        description: (e['description'] as String?) ?? '',
        isPublic: true,
        isHoliday: isHoliday,
        month: md[0],
        day: md[1],
      ));
    }

    final yearEvents = <CalendarEvent>[];
    for (var month = 1; month <= 12; month++) {
      final length = Jalali(thisYear, month, 1).monthLength;
      for (var day = 1; day <= length; day++) {
        yearEvents.addAll(_yearSpecificEventsFor(Jalali(thisYear, month, day), hidden));
      }
    }

    final privateEvents = await _getAllPrivateEvents();

    final all = [...publicEvents, ...yearEvents, ...privateEvents];
    all.sort((a, b) {
      if (a.month != b.month) return a.month.compareTo(b.month);
      if (a.day != b.day) return a.day.compareTo(b.day);
      return (a.year ?? 0).compareTo(b.year ?? 0);
    });
    return all;
  }

  Future<List<CalendarEvent>> _getAllPrivateEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_privateEventsKey);
      if (raw == null) return [];
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => CalendarEvent(
                id: e['id'] as String,
                title: e['title'] as String,
                isPublic: false,
                month: e['month'] as int,
                day: e['day'] as int,
                year: e['year'] as int,
              ))
          .toList();
    } catch (error, stackTrace) {
      logError('EventsService._getAllPrivateEvents', error, stackTrace);
      return [];
    }
  }

  Future<void> addPrivateEvent(Jalali date, String title) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_privateEventsKey);
    final list = raw != null ? (jsonDecode(raw) as List) : [];
    list.add({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'title': title,
      'year': date.year,
      'month': date.month,
      'day': date.day,
    });
    await prefs.setString(_privateEventsKey, jsonEncode(list));
  }

  Future<void> removePrivateEvent(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_privateEventsKey);
    if (raw == null) return;
    final list = (jsonDecode(raw) as List).where((e) => e['id'] != id).toList();
    await prefs.setString(_privateEventsKey, jsonEncode(list));
  }

  /// «حذف» یک مناسبت عمومی؛ چون از فایل ضمیمه واقعاً حذف نمی‌شود، در فهرست
  /// مناسبت‌های پنهان‌شده ذخیره می‌شود و دیگر در هیچ‌جای برنامه نمایش داده
  /// نمی‌شود.
  Future<void> hidePublicEvent(int month, int day, String title) async {
    final mm = month.toString().padLeft(2, '0');
    final dd = day.toString().padLeft(2, '0');
    final key = _publicKey('$mm-$dd', title);
    final prefs = await SharedPreferences.getInstance();
    final hidden = await _getHiddenKeys();
    hidden.add(key);
    await prefs.setStringList(_hiddenPublicKey, hidden.toList());
  }
}
