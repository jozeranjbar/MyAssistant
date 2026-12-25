part of '../home_screen.dart';

class _SectionHeader extends StatelessWidget {
  final String title;
  final double topPadding;
  const _SectionHeader({required this.title, this.topPadding = 6});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, topPadding, 16, 4),
      child: Text(title,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green)),
    );
  }
}

/// خلاصه‌ی «نمودار ساز»: ردیف اول نام متغیرها (نمودارها) و ردیف دوم نام افراد
/// اضافه‌شده. لمس این مستطیلِ سبز هم مثل دکمه‌ی «صفحه نمودار» به صفحه‌ی
/// نمودار ساز می‌رود.
class _ChartSummaryBox extends StatelessWidget {
  final List<String> variables;
  final List<String> people;
  final VoidCallback onTap;

  const _ChartSummaryBox({required this.variables, required this.people, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = Colors.green.shade900;
    return Material(
      color: Colors.green.shade50,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('📊', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مقادیر وارد شده : ${variables.isEmpty ? 'هنوز متغیری اضافه نشده' : variables.join(' ، ')}',
                  style: TextStyle(color: fg, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'افراد ثبت شده : ${people.isEmpty ? 'هنوز فردی اضافه نشده' : people.join(' ، ')}',
                  style: TextStyle(color: fg.withOpacity(0.75)),
                ),
              ],
            ),
          ),
        ],
      ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData? icon;
  final String? emoji;
  final String? emoji2;
  final String? label;
  final Widget? richLabel;
  final VoidCallback onTap;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? borderColor;
  final bool showArrow;
  final double? fontSize;
  final FontWeight? fontWeight;
  final bool elevated;
  const _NavButton({
    this.icon,
    this.emoji,
    this.emoji2,
    this.label,
    this.richLabel,
    required this.onTap,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.showArrow = false,
    this.fontSize,
    this.fontWeight,
    this.elevated = false,
  }) : assert(label != null || richLabel != null, 'either label or richLabel must be provided');

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? Colors.purple.shade50;
    final fg = foregroundColor ?? Colors.purple;
    return Material(
      color: bg,
      elevation: elevated ? 4 : 0,
      shadowColor: Colors.black45,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          decoration: borderColor != null
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor!, width: 3),
                )
              : null,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              if (emoji != null) Text(emoji!, style: const TextStyle(fontSize: 22)),
              if (emoji2 != null) ...[
                const SizedBox(width: 4),
                Text(emoji2!, style: const TextStyle(fontSize: 22)),
              ],
              if (emoji == null && icon != null) Icon(icon, color: fg),
              const SizedBox(width: 12),
              Expanded(
                child: richLabel ??
                    Text(
                      label!,
                      style: TextStyle(color: fg, fontSize: fontSize, fontWeight: fontWeight),
                    ),
              ),
              if (showArrow) Icon(Icons.chevron_left, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayCalendarCard extends StatelessWidget {
  final Jalali today;
  final List<CalendarEvent> events;
  final VoidCallback onTap;

  const _TodayCalendarCard({required this.today, required this.events, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final gDate = today.toDateTime();
    final hijri = HijriCalendar.fromDate(gDate);

    final jalaliStr = '${toPersianDigits(today.day.toString())} ${today.formatter.mN} ${toPersianDigits(today.year.toString())}';
    final gregorianStr = '${gDate.day} ${gregorianMonthNamesFa[gDate.month - 1]} ${gDate.year}';
    final hijriStr = '${toPersianDigits(hijri.hDay.toString())} ${hijriMonthNamesFa[hijri.hMonth - 1]} ${toPersianDigits(hijri.hYear.toString())}';

    final dateStr = '${shamsiWeekdayNamesFa[today.weekDay - 1]}، $jalaliStr ، $gregorianStr ، $hijriStr';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🗓️', style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(dateStr,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blue.shade900)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (events.isEmpty)
                Text('امروز مناسبتی وجود ندارد',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13))
              else
                ...events.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        e.isPublic ? e.title : '★ ${e.title}',
                        style: TextStyle(
                          // تعطیل: قرمز، غیرتعطیل: سبز
                          color: e.isHoliday ? Colors.red.shade700 : Colors.green.shade700,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )),
            ],
          ),
        ),
      ),
    );
  }
}
