part of '../calendar_screen.dart';

class _YearCalendarView extends StatelessWidget {
  /// سالِ شمسیِ نمایش‌داده‌شده (سالِ جاری یا سالِ بعد)
  final int year;
  const _YearCalendarView({required this.year});

  @override
  Widget build(BuildContext context) {
    // با هر بروزرسانیِ موفقِ تقویم، ماه‌ها دوباره ساخته می‌شوند
    return ValueListenableBuilder<int>(
      valueListenable: CalendarUpdateService.revision,
      builder: (context, _, __) => _buildCalendar(context),
    );
  }

  Widget _buildCalendar(BuildContext context) {
    final today = Jalali.now();

    // سالِ آینده: هر ۱۲ ماه از فروردین، بالای صفحه.
    if (year != today.year) {
      return ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              'برای دیدن جزئیات هر روز ، روی آن بزنید',
              style: TextStyle(fontSize: 13, color: Colors.black54, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 8),
          ...List.generate(12, (i) => _MonthBlock(year: year, month: i + 1, today: today)),
          const SizedBox(height: 24),
        ],
      );
    }

    final pastMonths = List.generate(today.month - 1, (i) => i + 1);
    // ماه جاری اولِ فهرست است و ماه‌های بعدی به ترتیب پشت‌سرش می‌آیند.
    final currentAndNext = List.generate(12 - today.month + 1, (i) => today.month + i);
    const centerKey = ValueKey('current-month-sliver');

    // `center` باعث می‌شود صفحه با ماه جاری در بالا باز شود؛ ماه‌های گذشته
    // بالای آن هستند و با اسکرول به بالا دیده می‌شوند، ماه‌های بعدی با اسکرول
    // به پایین.
    return CustomScrollView(
      center: centerKey,
      slivers: [
        SliverList(
          delegate: SliverChildListDelegate([
            // در اسلایورِ بالای `center` اولین آیتم کنارِ ماه جاری قرار می‌گیرد؛
            // پس ترتیب باید معکوس باشد (شهریور، مرداد، ... فروردین) تا با
            // اسکرول به بالا اول ماهِ قبل دیده شود.
            ...pastMonths.reversed.map((m) => _MonthBlock(year: today.year, month: m, today: today)),
          ]),
        ),
        SliverList(
          key: centerKey,
          delegate: SliverChildListDelegate([
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                'برای دیدن جزئیات هر روز ، روی آن بزنید',
                style: TextStyle(fontSize: 13, color: Colors.black54, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 8),
            ...currentAndNext.map((m) => _MonthBlock(year: today.year, month: m, today: today)),
            const SizedBox(height: 24),
          ]),
        ),
      ],
    );
  }
}

class _MonthBlock extends StatelessWidget {
  final int year;
  final int month;
  final Jalali today;
  const _MonthBlock({required this.year, required this.month, required this.today});

  static const _weekdayHeaders = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج']; // شنبه تا جمعه

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = Jalali(year, month, 1);
    final daysInMonth = firstOfMonth.monthLength;
    final firstWeekday = firstOfMonth.weekDay; // 1=شنبه ... 7=جمعه

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF7B1FA2), Color(0xFFE91E8C)]),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(
                '${firstOfMonth.formatter.mN} ${toPersianDigits(year.toString())}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: _weekdayHeaders
                .map((w) => Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: w == 'ج' ? Colors.red.shade50 : Colors.deepPurple.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(w, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 4),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.05,
              mainAxisSpacing: 1,
              crossAxisSpacing: 1,
            ),
            itemCount: daysInMonth + (firstWeekday - 1),
            itemBuilder: (context, index) {
              if (index < firstWeekday - 1) return const SizedBox();
              final day = index - (firstWeekday - 1) + 1;
              final jDate = Jalali(year, month, day);
              final gDate = jDate.toDateTime();
              final hijri = HijriCalendar.fromDate(gDate);
              final holidayInfo = checkHoliday(jDate, hijri);
              final isToday = jDate.year == today.year && jDate.month == today.month && jDate.day == today.day;

              final bg = isToday
                  ? Colors.green.shade200
                  : holidayInfo.isHoliday
                      ? Colors.red.shade50
                      : Colors.grey.shade100;
              final fg = isToday
                  ? Colors.green.shade900
                  : holidayInfo.isHoliday
                      ? Colors.red.shade700
                      : Colors.black87;

              return GestureDetector(
                onTap: () => _showDayDetail(context, jDate, gDate, hijri, holidayInfo),
                child: Container(
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
                  padding: const EdgeInsets.symmetric(vertical: 1, horizontal: 1),
                  alignment: Alignment.center,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          toPersianDigits(day.toString()),
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: fg),
                        ),
                        const SizedBox(height: 1),
                        Text(DateFormat('MMM d').format(gDate),
                            style: TextStyle(fontSize: 10, color: fg.withOpacity(0.8))),
                        Text(
                          '${toPersianDigits(hijri.hDay.toString())} ${hijriMonthNamesFa[hijri.hMonth - 1]}',
                          style: TextStyle(fontSize: 10, color: fg.withOpacity(0.8)),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showDayDetail(
    BuildContext context,
    Jalali jDate,
    DateTime gDate,
    HijriCalendar hijri,
    HolidayInfo holidayInfo,
  ) async {
    final events = await EventsService().getEventsForJalali(jDate);

    if (!context.mounted) return;

    // تعطیلات رسمی خودشان داخل [events] هم هستند؛ اینجا فقط مواردی که در
    // [events] نیامده‌اند (مثل «جمعه» یا «نوروز») جداگانه نشان داده می‌شوند.
    final eventTitles = events.map((e) => e.title).toList();
    final shownHolidayTitles = holidayInfo.titles
        .where((t) => !eventTitles.any((et) => et.contains(t)))
        .toList();

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.deepPurple.shade50, Colors.pink.shade50],
              ),
            ),
            padding: const EdgeInsets.all(18),
            // اگر مناسبت‌های یک روز زیاد باشد، داخل پنجره اسکرول می‌شود
            child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(shamsiWeekdayNamesFa[jDate.weekDay - 1],
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 19, color: Colors.deepPurple.shade700)),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: Colors.deepPurple.shade400),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ],
                ),
                Text(
                  'شمسی: ${toPersianDigits(jDate.day.toString())} ${jDate.formatter.mN} ${toPersianDigits(jDate.year.toString())}',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.blue.shade800),
                ),
                const SizedBox(height: 6),
                Text('میلادی: ${DateFormat('d MMMM y').format(gDate)}',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.teal.shade700)),
                const SizedBox(height: 6),
                Text(
                  'قمری: ${toPersianDigits(hijri.hDay.toString())} ${hijriMonthNamesFa[hijri.hMonth - 1]} ${toPersianDigits(hijri.hYear.toString())}',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.orange.shade800),
                ),
                Divider(height: 26, color: Colors.deepPurple.shade100),
                if (shownHolidayTitles.isNotEmpty) ...[
                  ...shownHolidayTitles.map((t) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            const Icon(Icons.circle, size: 9, color: Colors.red),
                            const SizedBox(width: 6),
                            Expanded(
                                child: Text(t,
                                    style: TextStyle(
                                        color: Colors.red.shade700,
                                        fontSize: _kOccasionFontSize,
                                        fontWeight: FontWeight.bold))),
                          ],
                        ),
                      )),
                ],
                if (holidayInfo.hasLunar)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'تاریخ‌های قمری بر پایه محاسبه نجومی است و ممکن است با اعلام رسمی یک روز اختلاف داشته باشد.',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ),
                if (events.isEmpty && shownHolidayTitles.isEmpty)
                  const Text('مناسبتی برای این روز ثبت نشده است.', style: TextStyle(color: Colors.grey))
                else
                  ...events.map((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Icon(e.isPublic ? Icons.circle : Icons.star,
                                size: e.isPublic ? 9 : 16,
                                color: Colors.red),
                            const SizedBox(width: 6),
                            Expanded(
                                child: Text(e.title,
                                    style: TextStyle(
                                        color: Colors.red.shade700,
                                        fontSize: _kOccasionFontSize,
                                        fontWeight: FontWeight.bold))),
                          ],
                        ),
                      )),
              ],
            ),
            ),
          ),
        );
      },
    );
  }
}

/// ------------------ نمای لیست مناسبت‌ها (افزودن/حذف) ------------------
