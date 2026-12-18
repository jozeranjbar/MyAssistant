part of '../calendar_screen.dart';

/// انتخاب‌گر تاریخ شمسی ساده (سه فهرست کشویی روز/ماه/سال) به‌جای تقویم
/// میلادی پیش‌فرض فلاتر.
///
/// اگر [typableYear] true باشد، «سال» علاوه بر فهرست کشویی، با کیبورد هم
/// قابل تایپ است (برای واردکردن سال‌های دور از سال جاری).
Future<Jalali?> showJalaliDatePicker(BuildContext context, {Jalali? initial, bool typableYear = false}) {
  final now = initial ?? Jalali.now();
  int selectedYear = now.year;
  int selectedMonth = now.month;
  int selectedDay = now.day;

  return showDialog<Jalali>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          final daysInMonth = Jalali(selectedYear, selectedMonth, 1).monthLength;
          if (selectedDay > daysInMonth) selectedDay = daysInMonth;

          return Dialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            child: ConstrainedBox(
              // حداکثر ارتفاعِ دیالوگ محدود به ارتفاعِ واقعیِ صفحه می‌شود تا در
              // گوشی‌های با صفحه‌ی کوتاه‌تر، هیچ بخشی (مثلاً نام ماه) بریده
              // نشود؛ اگر باز هم جا نشد، خودِ محتوا اسکرول می‌شود.
              constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFE1D3FF), Color(0xFFFFE0EE), Color(0xFFFFF3D6)],
                  ),
                  boxShadow: [
                    BoxShadow(color: Colors.deepPurple.withOpacity(0.25), blurRadius: 24, offset: const Offset(0, 10)),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF7B5EA7), Color(0xFF4C93C6)]),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(color: Colors.deepPurple.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 5)),
                        ],
                      ),
                      child: const Text('📅 انتخاب تاریخ',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Text('روز', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple.shade700, fontSize: 15)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<int>(
                              isExpanded: true,
                              decoration: whitePillDecoration(),
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepPurple, height: 1.4),
                              value: selectedDay,
                              items: List.generate(daysInMonth, (i) => i + 1)
                                  .map((d) => DropdownMenuItem(value: d, child: Text(toPersianDigits(d.toString()))))
                                  .toList(),
                              onChanged: (v) => setModalState(() => selectedDay = v!),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: Column(
                          children: [
                            Text('ماه', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.pink.shade700, fontSize: 15)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<int>(
                              isExpanded: true,
                              decoration: whitePillDecoration(),
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.pink, height: 1.4),
                              value: selectedMonth,
                              items: List.generate(12, (i) => i + 1)
                                  .map((m) => DropdownMenuItem(value: m, child: Text(Jalali(selectedYear, m, 1).formatter.mN)))
                                  .toList(),
                              onChanged: (v) => setModalState(() => selectedMonth = v!),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          children: [
                            Text('سال', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange.shade800, fontSize: 15)),
                            const SizedBox(height: 6),
                            if (typableYear)
                              YearComboField(
                                value: selectedYear,
                                decoration: whitePillDecoration(),
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange.shade800, height: 1.4),
                                onChanged: (v) => setModalState(() => selectedYear = v),
                              )
                            else
                            DropdownButtonFormField<int>(
                              isExpanded: true,
                              decoration: whitePillDecoration(),
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange.shade800, height: 1.4),
                              value: selectedYear,
                              items: List.generate(8, (i) => now.year - 1 + i)
                                  .map((y) => DropdownMenuItem(value: y, child: Text(toPersianDigits(y.toString()))))
                                  .toList(),
                              onChanged: (v) => setModalState(() => selectedYear = v!),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('انصراف', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(18),
                          child: Ink(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFF7B5EA7), Color(0xFF4C93C6)]),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(color: Colors.deepPurple.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 5)),
                              ],
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => Navigator.pop(dialogContext, Jalali(selectedYear, selectedMonth, selectedDay)),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Text('تأیید ✓',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
},
);
}
