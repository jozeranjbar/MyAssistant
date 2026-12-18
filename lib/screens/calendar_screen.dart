import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/intl.dart';
import '../services/events_service.dart';
import '../services/holiday_service.dart';
import '../services/calendar_update_service.dart';
import '../data/iranian_holidays.dart';
import '../utils/persian_numbers.dart';
import 'date_converter_screen.dart';
import 'compass_screen.dart';
import '../widgets/year_combo_field.dart';
import 'measure_screen.dart';
import '../widgets/input_styles.dart';

part 'calendar/date_picker.dart';
part 'calendar/year_view.dart';
part 'calendar/events_list_view.dart';

/// اندازه‌ی نوشته‌ی مناسبت‌ها (قرمز و درشت‌تر از متن‌های معمولی)
const double _kOccasionFontSize = 17;

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _eventsService = EventsService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // سالِ جاری و سالِ بعد از روی تاریخ امروز محاسبه می‌شود؛ پس با شروعِ هر سال
    // شمسی، خودکار یکی به هر دو برچسب اضافه می‌شود.
    final thisYear = Jalali.now().year;
    return Scaffold(
      appBar: AppBar(
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.purple,
          labelColor: Colors.purple,
          unselectedLabelColor: Colors.purple.withOpacity(0.55),
          tabs: [
            Tab(text: 'تقویم سال ${toPersianDigits(thisYear.toString())}'),
            Tab(text: 'تقویم سال ${toPersianDigits((thisYear + 1).toString())}'),
            Tab(text: 'مناسبت‌ها'),
            Tab(text: 'قطب‌نما'),
            Tab(text: 'اندازه‌گیر'),
            Tab(text: 'تبدیل تاریخ'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _YearCalendarView(year: thisYear),
          _YearCalendarView(year: thisYear + 1),
          _EventsListView(eventsService: _eventsService),
          const CompassScreen(),
          const MeasureScreen(),
          const DateConverterScreen(),
        ],
      ),
    );
  }
}

/// ------------------ نمای تقویم سال (۱۲ ماه) ------------------
