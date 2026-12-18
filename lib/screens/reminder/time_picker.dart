part of '../reminder_screen.dart';

/// برای نمایش: ساعت‌ها از ۰۰ تا ۲۳ هستند؛ مثلاً نیم‌ساعت بعد از نیمه‌شب «۰۰:۳۰».
String _displayHourMinute(TimeOfDay t) {
  return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

/// انتخاب‌گرِ بزرگِ ساعتِ یادآوری: دو فیلد کشویی با فونتِ درشت — «ساعت»
/// (۱ تا ۲۴) و «دقیقه» (۰۰ تا ۵۹). برخلاف picker پیش‌فرضِ فلاتر که از «۰»
/// شروع می‌شود، اینجا شمارشِ ساعت از «۱» تا «۲۴» است و «۲۴» معادلِ نیمه‌شب
/// (ساعتِ صفرِ داخلی) است.
Future<TimeOfDay?> showBigHourTimePicker(BuildContext context, {required TimeOfDay initial}) {
  int selectedHour = initial.hour;
  int selectedMinute = initial.minute;

  return showDialog<TimeOfDay>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(builder: (context, setDialogState) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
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
                    const Text(
                      'انتخاب ساعت یادآوری',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.deepPurple),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              const Text('ساعت (۱ تا ۲۴)',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black54)),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<int>(
                                isExpanded: true,
                                decoration: whitePillDecoration(horizontalPadding: 10),
                                style: const TextStyle(
                                    fontSize: 30, fontWeight: FontWeight.bold, color: Colors.deepPurple, height: 1.4),
                                value: selectedHour,
                                items: List.generate(24, (i) => i)
                                    .map((h) => DropdownMenuItem(
                                        value: h, child: Text(toPersianDigits(h.toString().padLeft(2, '0')))))
                                    .toList(),
                                onChanged: (v) => setDialogState(() => selectedHour = v!),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            children: [
                              const Text('دقیقه',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black54)),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<int>(
                                isExpanded: true,
                                decoration: whitePillDecoration(horizontalPadding: 10),
                                style: const TextStyle(
                                    fontSize: 30, fontWeight: FontWeight.bold, color: Colors.pink, height: 1.4),
                                value: selectedMinute,
                                items: List.generate(60, (i) => i)
                                    .map((m) => DropdownMenuItem(
                                        value: m, child: Text(toPersianDigits(m.toString().padLeft(2, '0')))))
                                    .toList(),
                                onChanged: (v) => setDialogState(() => selectedMinute = v!),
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
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('انصراف', style: TextStyle(fontSize: 16)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(dialogContext, TimeOfDay(hour: selectedHour, minute: selectedMinute));
                            },
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
                            child: const Text('تأیید', style: TextStyle(fontSize: 16)),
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
      });
    },
  );
}
