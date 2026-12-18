import 'dart:async';
import 'package:flutter/material.dart';
import '../models/reminder.dart';
import '../services/reminder_storage_service.dart';
import '../services/notification_service.dart';
import '../utils/persian_numbers.dart';
import 'wake_alarm_screen.dart';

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

  InputDecoration pickerDecoration() => InputDecoration(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      );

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
                                decoration: pickerDecoration(),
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
                                decoration: pickerDecoration(),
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

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({super.key});

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> with SingleTickerProviderStateMixin {
  final _storage = ReminderStorageService();
  final _notifications = NotificationService();
  List<Reminder> _reminders = [];
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final reminders = await _storage.loadReminders();
    if (!mounted) return;
    setState(() => _reminders = reminders);
  }

  List<Reminder> get _medReminders =>
      _reminders.where((r) => r.category == ReminderCategory.medication).toList()
        ..sort((a, b) => a.timeLabel.compareTo(b.timeLabel));

  List<Reminder> get _dailyReminders =>
      _reminders.where((r) => r.category == ReminderCategory.daily).toList()
        ..sort((a, b) => a.timeLabel.compareTo(b.timeLabel));

  Future<void> _toggleActive(Reminder r, bool value) async {
    r.isActive = value;
    if (value) r.lastFiredAt = DateTime.now();
    await _storage.updateReminder(r);
    await _load();
    if (value) {
      try {
        await _notifications.scheduleReminder(r);
      } catch (e) {
        if (mounted) _showSnack('خطا در فعال‌سازی یادآوری: $e');
      }
    } else {
      unawaited(_notifications.cancelReminder(r.id));
    }
  }

  Future<void> _quickDelete(Reminder r) async {
    final confirmed = await _showConfirmDialog('آیا از حذف مطمئنید؟');
    if (confirmed != true) return;
    await _storage.removeReminder(r.id);
    await _notifications.cancelReminder(r.id);
    await _load();
  }

  Future<bool?> _showConfirmDialog(String message) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(message, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('انصراف')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('تأیید'),
          ),
        ],
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openAddOrEdit(ReminderCategory category, {Reminder? existing}) async {
    // پنجره‌ی کوچکِ افزودن/ویرایش بالاترین نقطه‌ی صفحه قرار می‌گیرد (نه پایین
    // یا وسط). دکمه‌ی «ذخیره» و «انصراف» ندارد: هر تغییری که کاربر می‌دهد
    // خودکار ذخیره می‌شود و پنجره با ✕ یا لمسِ بیرون از آن بسته می‌شود.
    await showDialog<void>(
      context: context,
      builder: (_) => _ReminderEditSheet(
        category: category,
        existing: existing,
        onChanged: _persistReminder,
      ),
    );
    if (mounted) await _load();
  }

  /// ذخیره‌ی خودکارِ یک یادآوری (جدید یا ویرایش‌شده) و زمان‌بندی اعلانش.
  /// [ReminderStorageService.updateReminder] اگر یادآوری هنوز در لیست نباشد،
  /// آن را اضافه می‌کند؛ پس برای یادآوریِ تازه هم همین تابع کافی است.
  Future<void> _persistReminder(Reminder saved) async {
    await _storage.updateReminder(saved);
    // لیست را همین الان به‌روزرسانی کن؛ زمان‌بندی اعلان ممکن است روی برخی
    // گوشی‌ها (به‌خصوص بار اول) چند ثانیه طول بکشد و نباید صفحه را معطل کند.
    await _load();
    if (saved.isActive) {
      try {
        // اعلان‌های قبلیِ این یادآوری (مثلاً از برنامه‌ی چندروزه‌ی قبلی) پاک
        // شوند تا اعلانِ تکراریِ قدیمی باقی نماند.
        await _notifications.cancelReminder(saved.id);
        await _notifications.scheduleReminder(saved);
      } catch (e) {
        if (mounted) _showSnack('خطا در زمان‌بندی یادآوری: $e');
      }
    } else {
      unawaited(_notifications.cancelReminder(saved.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    const medColor = Color(0xFF1D4ED8);
    const dailyColor = Color(0xFF20C997);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '🔔 تنظیمات اعلان‌ها',
          style: TextStyle(color: Colors.purple, fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF1B5E20),
          labelColor: const Color(0xFF1B5E20),
          unselectedLabelColor: const Color(0xFF1B5E20).withOpacity(0.55),
          tabs: const [
            Tab(text: '💊 داروها'),
            Tab(text: '⏰ زنگ بیداری'),
            Tab(text: '📝 یادآوری‌های روزمره'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _ReminderList(
            reminders: _medReminders,
            color: medColor,
            emptyEmoji: '💊',
            emptyText: 'هنوز دارویی ثبت نشده',
            addLabel: '+ افزودن دارو',
            onAdd: () => _openAddOrEdit(ReminderCategory.medication),
            onEdit: (r) => _openAddOrEdit(ReminderCategory.medication, existing: r),
            onToggle: _toggleActive,
            onDelete: _quickDelete,
          ),
          const WakeAlarmScreen(),
          _ReminderList(
            reminders: _dailyReminders,
            color: dailyColor,
            emptyEmoji: '📝',
            emptyText: 'هنوز یادآوری روزمره‌ای ثبت نشده',
            addLabel: '+ افزودن یادآوری روزمره',
            onAdd: () => _openAddOrEdit(ReminderCategory.daily),
            onEdit: (r) => _openAddOrEdit(ReminderCategory.daily, existing: r),
            onToggle: _toggleActive,
            onDelete: _quickDelete,
          ),
        ],
      ),
    );
  }
}

class _ReminderList extends StatelessWidget {
  final List<Reminder> reminders;
  final Color color;
  final String emptyEmoji;
  final String emptyText;
  final String addLabel;
  final VoidCallback onAdd;
  final void Function(Reminder) onEdit;
  final void Function(Reminder, bool) onToggle;
  final void Function(Reminder) onDelete;

  const _ReminderList({
    required this.reminders,
    required this.color,
    required this.emptyEmoji,
    required this.emptyText,
    required this.addLabel,
    required this.onAdd,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 100),
      children: [
        if (reminders.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 50),
            child: Column(
              children: [
                Text(emptyEmoji, style: const TextStyle(fontSize: 40)),
                const SizedBox(height: 10),
                Text(emptyText, style: const TextStyle(color: Colors.grey, fontSize: 14)),
              ],
            ),
          )
        else
          ...reminders.map((r) => _ReminderCard(
                reminder: r,
                color: color,
                onTap: () => onEdit(r),
                onToggle: (v) => onToggle(r, v),
                onDelete: () => onDelete(r),
              )),
        const SizedBox(height: 6),
        Material(
          color: color,
          borderRadius: BorderRadius.circular(18),
          elevation: 4,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onAdd,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                addLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final Reminder reminder;
  final Color color;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  const _ReminderCard({
    required this.reminder,
    required this.color,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = reminder.category == ReminderCategory.medication ? reminder.dose : reminder.note;
    return Opacity(
      opacity: reminder.isActive ? 1 : 0.5,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(18),
          border: Border(right: BorderSide(color: color, width: 5)),
          boxShadow: [BoxShadow(color: color.withOpacity(0.15), blurRadius: 16, offset: const Offset(0, 4))],
        ),
        padding: const EdgeInsets.fromLTRB(14, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 62,
                  child: Text(
                    toPersianDigits(reminder.isCycleDayPaused(DateTime.now())
                        ? 'توقف'
                        : reminder.cycleTodaySlot() != null
                        ? Reminder.formatMinutesOfDay(
                            reminder.cycleTodaySlot()!.hour * 60 + reminder.cycleTodaySlot()!.minute)
                        : reminder.timeLabel),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(reminder.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                          if (subtitle.isNotEmpty)
                            Text(subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(_repeatLabelFa(reminder), style: TextStyle(fontSize: 11, color: color)),
                          ),
                          if (reminder.repeatType == RepeatType.cycle && reminder.cycleMinutes.isNotEmpty)
                            Text(
                              toPersianDigits(reminder.cycleSummary),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: color.withOpacity(0.8)),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Switch(value: reminder.isActive, onChanged: onToggle, activeColor: color),
              ],
            ),
            const Divider(height: 1),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: onTap,
                  icon: Icon(Icons.edit_outlined, size: 16, color: color),
                  label: Text('ویرایش', style: TextStyle(color: color, fontSize: 12.5, fontWeight: FontWeight.bold)),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                  label: const Text('حذف این یادآوری', style: TextStyle(color: Colors.red, fontSize: 12.5, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _repeatLabelFa(Reminder r) {
    final label = r.repeatLabel;
    // اعداد داخل برچسب (برای «هر چند روز/ساعت یک‌بار») هم فارسی نمایش داده شوند
    return toPersianDigits(label);
  }
}

/// ---------------- فرم افزودن/ویرایش (Bottom Sheet) ----------------

class _ReminderEditSheet extends StatefulWidget {
  final ReminderCategory category;
  final Reminder? existing;

  /// هر بار که تغییری معتبر باشد (بعد از کمی مکث)، با یادآوریِ کامل صدا زده
  /// می‌شود تا ذخیره شود.
  final Future<void> Function(Reminder reminder) onChanged;
  const _ReminderEditSheet({required this.category, this.existing, required this.onChanged});

  @override
  State<_ReminderEditSheet> createState() => _ReminderEditSheetState();
}

class _ReminderEditSheetState extends State<_ReminderEditSheet> {
  final _notifications = NotificationService();

  // ---- ذخیره‌ی خودکار ----
  // شناسه‌ی یادآوری از همان ابتدا ثابت است تا چند ذخیره‌ی پشت‌سرهم، یک
  // یادآوری را به‌روز کنند (نه چند یادآوریِ تازه بسازند).
  late final int _reminderId;
  // آخرین نسخه‌ی ذخیره‌شده (یا همان یادآوریِ در حال ویرایش)؛ برای حفظ
  // createdAt / lastFiredAt / وضعیتِ فعال بودن.
  Reminder? _lastSaved;
  Timer? _debounce;
  bool _dirty = false;
  bool _savedOnce = false;
  // ذخیره‌ها پشت‌سرهم و به‌ترتیب انجام می‌شوند تا دو نوشتن هم‌زمان روی
  // حافظه‌ی گوشی، همدیگر را خراب نکنند.
  Future<void> _saveChain = Future<void>.value();

  late final TextEditingController _nameController;
  late final TextEditingController _doseOrNoteController;
  late final TextEditingController _intervalController;
  late TimeOfDay _time;
  late RepeatType _repeatType;
  late bool _soundEnabled;
  late bool _vibrationEnabled;

  // برنامه‌ی چندروزه (RepeatType.cycle)
  late final TextEditingController _cycleDaysController;
  late List<int> _cycleMinutes; // ساعتِ هر روز، به‌صورت دقیقه از نیمه‌شب
  late List<bool> _cyclePaused; // آیا آن روزِ برنامه متوقف است؟ (ساعتش نگه داشته می‌شود)
  late int _cycleTodayDay; // امروز روزِ چندمِ برنامه است (از ۱)

  // زمان شروعِ «هر چند روز یک‌بار»: ۰ = امروز، ۱ = یک روز دیگر، ... و
  // [_keepStart] یعنی «ادامه‌ی برنامه‌ی فعلی» (فقط هنگام ویرایش، تا با هر بار
  // ذخیره، شروعِ برنامه به امروز برنگردد).
  static const int _keepStart = -1;
  static const int _maxStartOffsetDays = 14;
  late int _startOffsetDays;
  static const int _minCycleDays = 2;
  static const int _maxCycleDays = 14;

  bool get _isMed => widget.category == ReminderCategory.medication;
  Color get _color => _isMed ? const Color(0xFF1D4ED8) : const Color(0xFF20C997);

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _lastSaved = e;
    _savedOnce = e != null;
    _reminderId = e?.id ?? DateTime.now().millisecondsSinceEpoch.remainder(2000000000);
    _nameController = TextEditingController(text: e?.title ?? '');
    _doseOrNoteController = TextEditingController(text: _isMed ? (e?.dose ?? '') : (e?.note ?? ''));
    _intervalController = TextEditingController(text: e?.repeatInterval?.toString() ?? '');
    _time = TimeOfDay(hour: e?.hour ?? 16, minute: e?.minute ?? 0);
    _repeatType = e?.repeatType ?? RepeatType.daily;
    _soundEnabled = e?.soundEnabled ?? true;
    _vibrationEnabled = e?.vibrationEnabled ?? true;

    _startOffsetDays = 0;
    if (e != null && e.repeatType == RepeatType.everyXDays) {
      final today = DateTime.now();
      final startDay = DateTime(e.createdAt.year, e.createdAt.month, e.createdAt.day);
      final diff = startDay.difference(DateTime(today.year, today.month, today.day)).inDays;
      _startOffsetDays = diff > 0 ? (diff > _maxStartOffsetDays ? _maxStartOffsetDays : diff) : _keepStart;
    }

    if (e != null && e.repeatType == RepeatType.cycle && e.cycleMinutes.isNotEmpty) {
      final fallback = e.cycleMinutes.firstWhere((m) => m != Reminder.pausedDay,
          orElse: () => _time.hour * 60 + _time.minute);
      _cyclePaused = e.cycleMinutes.map((m) => m == Reminder.pausedDay).toList();
      _cycleMinutes = e.cycleMinutes.map((m) => m == Reminder.pausedDay ? fallback : m).toList();
      _cycleTodayDay = e.cycleDayNumberFor(DateTime.now());
    } else {
      _cycleMinutes = List<int>.filled(4, _time.hour * 60 + _time.minute);
      _cyclePaused = List<bool>.filled(4, false);
      _cycleTodayDay = 1;
    }
    _cycleDaysController = TextEditingController(text: _cycleMinutes.length.toString());
  }

  @override
  void dispose() {
    // اگر کاربر درست قبل از بستنِ پنجره چیزی را تغییر داده، همین الان ذخیره
    // شود (قبل از آزاد شدنِ کنترلرها).
    _debounce?.cancel();
    if (_dirty) {
      final r = _buildReminder();
      if (r != null) _enqueueSave(r);
    }
    _nameController.dispose();
    _doseOrNoteController.dispose();
    _intervalController.dispose();
    _cycleDaysController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showBigHourTimePicker(context, initial: _time);
    if (picked != null) {
      setState(() => _time = picked);
      _touch(immediate: true);
    }
  }

  void _onCycleDaysChanged(String text) {
    final n = int.tryParse(normalizeDigitsToAscii(text.trim()));
    if (n == null || n < _minCycleDays || n > _maxCycleDays) return;
    setState(() {
      final fill = _cycleMinutes.isNotEmpty ? _cycleMinutes.last : _time.hour * 60 + _time.minute;
      if (n > _cycleMinutes.length) {
        _cyclePaused = [..._cyclePaused, ...List<bool>.filled(n - _cycleMinutes.length, false)];
        _cycleMinutes = [..._cycleMinutes, ...List<int>.filled(n - _cycleMinutes.length, fill)];
      } else if (n < _cycleMinutes.length) {
        _cycleMinutes = _cycleMinutes.sublist(0, n);
        _cyclePaused = _cyclePaused.sublist(0, n);
      }
      if (_cycleTodayDay > n) _cycleTodayDay = n;
    });
    _touch();
  }

  Future<void> _pickCycleTime(int index) async {
    final m = _cycleMinutes[index];
    final picked = await showBigHourTimePicker(context, initial: TimeOfDay(hour: m ~/ 60, minute: m % 60));
    if (picked != null) {
      setState(() => _cycleMinutes[index] = picked.hour * 60 + picked.minute);
      _touch(immediate: true);
    }
  }

  Widget _buildCycleSection() {
    const accent = Color(0xFFF06595);
    final n = _cycleMinutes.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FieldLabel(text: 'تعداد روزهای برنامه (بعد از روز آخر، دوباره از روز اول شروع می‌شود)', color: accent),
        _StyledTextField(
          controller: _cycleDaysController,
          hint: 'مثلاً ۴',
          fillColor: accent,
          keyboardType: TextInputType.number,
          onChanged: _onCycleDaysChanged,
        ),
        const SizedBox(height: 14),
        _FieldLabel(text: 'ساعت یادآوری در هر روز (با دکمه‌ی توقف، آن روز اعلان نمی‌آید و از روز بعد مثل قبل ادامه می‌یابد)', color: const Color(0xFF9775FA)),
        for (var i = 0; i < n; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Opacity(
                    opacity: _cyclePaused[i] ? 0.45 : 1,
                    child: Material(
                      color: const Color(0xFF9775FA).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: _cyclePaused[i] ? null : () => _pickCycleTime(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              Text(toPersianDigits('روز ${i + 1}'),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              const Spacer(),
                              if (_cyclePaused[i])
                                const Text('توقف',
                                    style: TextStyle(
                                        fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFFE03131)))
                              else ...[
                                const Icon(Icons.access_time, color: Color(0xFF9775FA), size: 24),
                                const SizedBox(width: 8),
                                Text(
                                  toPersianDigits(_displayHourMinute(
                                      TimeOfDay(hour: _cycleMinutes[i] ~/ 60, minute: _cycleMinutes[i] % 60))),
                                  style: const TextStyle(
                                      fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF9775FA)),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // دکمه‌ی توقف: آن روز اعلان نمی‌آید و روز بعد مثل قبل ادامه دارد
                Tooltip(
                  message: _cyclePaused[i] ? 'ازسرگیری این روز' : 'توقف در این روز',
                  child: Material(
                    color: _cyclePaused[i]
                        ? const Color(0xFFE03131)
                        : const Color(0xFFE03131).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        setState(() => _cyclePaused[i] = !_cyclePaused[i]);
                        _touch(immediate: true);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        child: Icon(
                          _cyclePaused[i] ? Icons.play_arrow_rounded : Icons.pause_circle_outline,
                          size: 28,
                          color: _cyclePaused[i] ? Colors.white : const Color(0xFFE03131),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 6),
        _FieldLabel(text: 'امروز روزِ چندمِ برنامه است؟', color: const Color(0xFF15AABF)),
        DropdownButtonFormField<int>(
          value: _cycleTodayDay.clamp(1, n),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF15AABF).withOpacity(0.12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          ),
          items: [
            for (var d = 1; d <= n; d++)
              DropdownMenuItem(value: d, child: Text(toPersianDigits('روز $d'))),
          ],
          onChanged: (v) {
            setState(() => _cycleTodayDay = v ?? 1);
            _touch(immediate: true);
          },
        ),
      ],
    );
  }

  /// پیامِ اشکالِ فعلیِ فرم (یا null اگر همه‌چیز معتبر است). به‌جای SnackBar،
  /// همین پیام زیر عنوانِ پنجره نشان داده می‌شود و تا درست نشود، ذخیره‌ای
  /// انجام نمی‌شود.
  String? _validate() {
    if (_nameController.text.trim().isEmpty) {
      return _isMed ? 'برای ذخیره، نام دارو را بنویسید' : 'برای ذخیره، عنوان را بنویسید';
    }
    final isCycle = _repeatType == RepeatType.cycle;
    if (isCycle && (_cycleMinutes.length < _minCycleDays || _cycleMinutes.length > _maxCycleDays)) {
      return 'تعداد روزهای برنامه باید بین ${toPersianDigits(_minCycleDays.toString())} تا ${toPersianDigits(_maxCycleDays.toString())} باشد';
    }
    if (isCycle && _cyclePaused.every((p) => p)) {
      return 'حداقل یکی از روزهای برنامه باید فعال باشد';
    }
    final needsInterval = _repeatType == RepeatType.everyXDays || _repeatType == RepeatType.everyXHours;
    final interval = int.tryParse(normalizeDigitsToAscii(_intervalController.text.trim()));
    if (needsInterval && (interval == null || interval <= 0)) {
      return 'لطفاً عدد تکرار معتبر (بزرگ‌تر از صفر) وارد کنید';
    }
    return null;
  }

  /// یادآوریِ کامل را از روی فرم می‌سازد؛ اگر فرم معتبر نباشد null.
  Reminder? _buildReminder() {
    if (_validate() != null) return null;
    final name = _nameController.text.trim();
    final isCycle = _repeatType == RepeatType.cycle;
    // ساعتِ روزهای متوقف با -۱ ذخیره می‌شود
    final savedCycle = <int>[
      for (var i = 0; i < _cycleMinutes.length; i++)
        _cyclePaused[i] ? Reminder.pausedDay : _cycleMinutes[i],
    ];
    final firstActive = savedCycle.firstWhere((m) => m != Reminder.pausedDay, orElse: () => 0);
    final now = DateTime.now();
    final needsInterval = _repeatType == RepeatType.everyXDays || _repeatType == RepeatType.everyXHours;
    final interval = int.tryParse(normalizeDigitsToAscii(_intervalController.text.trim()));

    final prev = _lastSaved;
    return Reminder(
      id: _reminderId,
      category: widget.category,
      title: name,
      dose: _isMed ? _doseOrNoteController.text.trim() : (prev?.dose ?? ''),
      note: !_isMed ? _doseOrNoteController.text.trim() : (prev?.note ?? ''),
      hour: isCycle ? firstActive ~/ 60 : _time.hour,
      minute: isCycle ? firstActive % 60 : _time.minute,
      repeatType: _repeatType,
      repeatInterval: needsInterval ? interval : null,
      cycleMinutes: isCycle ? savedCycle : <int>[],
      cycleStart: isCycle ? DateTime(now.year, now.month, now.day - (_cycleTodayDay - 1)) : null,
      isActive: prev?.isActive ?? true,
      // شروعِ «هر چند روز یک‌بار» همان createdAt است (مبنای شمارش)؛ با گزینه‌ی
      // «زمان شروع» به امروز یا چند روز دیگر منتقل می‌شود.
      createdAt: (_repeatType == RepeatType.everyXDays && _startOffsetDays != _keepStart)
          ? DateTime(now.year, now.month, now.day + _startOffsetDays)
          : prev?.createdAt,
      lastFiredAt: prev?.lastFiredAt,
      soundEnabled: _soundEnabled,
      vibrationEnabled: _vibrationEnabled,
    );
  }

  /// بعد از هر تغییرِ کاربر صدا زده می‌شود. تغییرهای متنی با کمی تأخیر (تا
  /// کاربر تایپ را تمام کند) و تغییرهای دیگر (ساعت، سوییچ و ...) تقریباً
  /// فوری ذخیره می‌شوند.
  void _touch({bool immediate = false}) {
    _dirty = true;
    _debounce?.cancel();
    _debounce = Timer(
      immediate ? const Duration(milliseconds: 150) : const Duration(milliseconds: 700),
      _flushSave,
    );
    // برای به‌روز شدنِ پیامِ وضعیت (✓ ذخیره شد / اشکال فرم)
    if (mounted) setState(() {});
  }

  void _flushSave() {
    if (!_dirty) return;
    final r = _buildReminder();
    if (r == null) return; // فرم هنوز کامل نیست؛ با تغییرِ بعدی دوباره امتحان می‌شود
    _dirty = false;
    _enqueueSave(r);
    if (mounted) setState(() => _savedOnce = true);
  }

  void _enqueueSave(Reminder r) {
    _lastSaved = r;
    _saveChain = _saveChain.then((_) => widget.onChanged(r)).catchError((Object _) {
      // خطای ذخیره‌سازی نباید پنجره را از کار بیندازد.
    });
  }

  /// خطِ وضعیت زیر عنوان: اشکالِ فرم، یا تأییدِ ذخیره‌ی خودکار.
  Widget _buildStatusLine() {
    final problem = _dirty ? _validate() : null;
    final String text;
    final Color color;
    if (problem != null) {
      text = problem;
      color = const Color(0xFFE8590C);
    } else if (_dirty) {
      text = 'در حال ذخیره...';
      color = Colors.black45;
    } else if (_savedOnce) {
      text = '✓ تغییرات خودکار ذخیره می‌شود';
      color = const Color(0xFF2B8A3E);
    } else {
      text = 'اطلاعات را که وارد کنید، خودکار ذخیره می‌شود';
      color = Colors.black45;
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: color)),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final needsInterval = _repeatType == RepeatType.everyXDays || _repeatType == RepeatType.everyXHours;
    final isCycle = _repeatType == RepeatType.cycle;

    return Align(
      // پنجره بالای صفحه می‌نشیند و تا جای ممکن از پایین فاصله دارد.
      alignment: Alignment.topCenter,
      child: Padding(
      // وقتی کیبورد باز است، پایینِ پنجره بالای کیبورد می‌ماند.
      padding: EdgeInsets.fromLTRB(10, 8, 10, MediaQuery.of(context).viewInsets.bottom + 8),
      child: ConstrainedBox(
        // اگر محتوا از ارتفاعِ در دسترس بیشتر شد، داخلِ پنجره اسکرول می‌شود
        // (چون از قبل داخل SingleChildScrollView است).
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height - MediaQuery.of(context).viewInsets.bottom - 80,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFE3F9EA),
            borderRadius: BorderRadius.circular(22),
          ),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: SingleChildScrollView(
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null
                          ? (_isMed ? 'افزودن یادآوری دارو' : 'افزودن یادآوری روزمره')
                          : 'ویرایش یادآوری',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    tooltip: 'بستن',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close, color: Colors.black54),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              _buildStatusLine(),
              const SizedBox(height: 16),

              _FieldLabel(text: _isMed ? 'نام دارو' : 'عنوان یادآوری', color: const Color(0xFF4F6EF7)),
              _StyledTextField(
                controller: _nameController,
                hint: _isMed ? 'مثلاً کلسیم ۱۰۰۰' : 'مثلاً آب دادن به گل‌ها',
                fillColor: const Color(0xFF4CAF50),
                onChanged: (_) => _touch(),
              ),
              const SizedBox(height: 14),

              _FieldLabel(
                text: _isMed ? 'توضیح' : 'یادداشت',
                color: _isMed ? const Color(0xFFFF922B) : const Color(0xFF15AABF),
              ),
              _StyledTextField(
                controller: _doseOrNoteController,
                hint: _isMed ? 'مثلاً قبل از غذا' : 'یادداشت تکمیلی...',
                fillColor: _isMed ? const Color(0xFFFF922B) : const Color(0xFF15AABF),
                maxLines: _isMed ? 1 : 3,
                onChanged: (_) => _touch(),
              ),
              const SizedBox(height: 14),

              _FieldLabel(text: 'تکرار', color: const Color(0xFF20C997)),
              _RepeatTypeSelector(
                value: _repeatType,
                onChanged: (v) {
                  setState(() => _repeatType = v);
                  _touch(immediate: true);
                },
              ),
              if (needsInterval) ...[
                const SizedBox(height: 14),
                _FieldLabel(
                  text: _repeatType == RepeatType.everyXDays
                      ? 'هر چند روز یک‌بار یادآوری شود'
                      : 'هر چند ساعت یک‌بار یادآوری شود',
                  color: const Color(0xFFF06595),
                ),
                _StyledTextField(
                  controller: _intervalController,
                  hint: _repeatType == RepeatType.everyXDays ? 'مثلاً ۴' : 'مثلاً ۸',
                  fillColor: const Color(0xFFF06595),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => _touch(),
                ),
                if (_repeatType == RepeatType.everyXDays) ...[
                  const SizedBox(height: 14),
                  _FieldLabel(text: 'زمان شروع', color: const Color(0xFF15AABF)),
                  DropdownButtonFormField<int>(
                    value: _startOffsetDays,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFF15AABF).withOpacity(0.12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                    ),
                    items: [
                      if (_startOffsetDays == _keepStart)
                        const DropdownMenuItem(value: _keepStart, child: Text('ادامه‌ی برنامه‌ی فعلی')),
                      for (var d = 0; d <= _maxStartOffsetDays; d++)
                        DropdownMenuItem(
                          value: d,
                          child: Text(d == 0
                              ? 'امروز'
                              : d == 1
                                  ? 'یک روز دیگر'
                                  : toPersianDigits('$d روز دیگر')),
                        ),
                    ],
                    onChanged: (v) {
                      setState(() => _startOffsetDays = v ?? 0);
                      _touch(immediate: true);
                    },
                  ),
                ],
              ],
              const SizedBox(height: 14),
              if (isCycle)
                _buildCycleSection()
              else ...[
              _FieldLabel(text: 'ساعت یادآوری', color: const Color(0xFF9775FA)),
              Material(
                color: const Color(0xFF9775FA).withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _pickTime,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.access_time, color: Color(0xFF9775FA), size: 34),
                        const SizedBox(width: 10),
                        Text(
                          toPersianDigits(_displayHourMinute(_time)),
                          style: const TextStyle(
                              fontSize: 34, fontWeight: FontWeight.w800, color: Color(0xFF9775FA)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ],
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _FieldLabel(text: 'نحوه‌ی اعلان', color: _color),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          await _notifications.sendTestNotification();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                duration: Duration(seconds: 6),
                                content: Text(
                                  'اعلان آزمایشی تا ۵ ثانیه دیگر می‌آید. اگه صدا/لرزش نداشت، '
                                  'اول حجم صدای اعلان‌ها و حالت مزاحم نشوید رو در تنظیمات گوشی چک کن.',
                                ),
                              ),
                            );
                          }
                        } catch (_) {
                          // خطای احتمالی نادیده گرفته می‌شود؛ پیامی به کاربر نشان داده نمی‌شود.
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _color,
                        side: BorderSide(color: _color),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.volume_up, size: 16),
                      label: const Text('تست', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
              Container(
                decoration: BoxDecoration(
                  color: _color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  children: [
                    SwitchListTile(
                      value: _soundEnabled,
                      onChanged: (v) {
                        setState(() => _soundEnabled = v);
                        _touch(immediate: true);
                      },
                      activeColor: _color,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('پخش صدا', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      secondary: Icon(Icons.volume_up, color: _color),
                    ),
                    Divider(height: 1, color: _color.withOpacity(0.15)),
                    SwitchListTile(
                      value: _vibrationEnabled,
                      onChanged: (v) {
                        setState(() => _vibrationEnabled = v);
                        _touch(immediate: true);
                      },
                      activeColor: _color,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('لرزش (ویبره)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      secondary: Icon(Icons.vibration, color: _color),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
      ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  final Color color;
  const _FieldLabel({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
    );
  }
}

class _StyledTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final Color fillColor;
  final int maxLines;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  const _StyledTextField({
    required this.controller,
    required this.hint,
    required this.fillColor,
    this.maxLines = 1,
    this.keyboardType,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      onChanged: onChanged,
      textAlign: TextAlign.right,
      // متنی که کاربر می‌نویسد سیاه و پررنگ است؛ راهنما (hint) خاکستریِ کمرنگ.
      style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.normal),
        filled: true,
        fillColor: fillColor.withOpacity(0.12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      ),
    );
  }
}

class _RepeatTypeSelector extends StatelessWidget {
  final RepeatType value;
  final ValueChanged<RepeatType> onChanged;
  const _RepeatTypeSelector({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<RepeatType>(
      value: value,
      dropdownColor: const Color(0xFFCDF5E4),
      borderRadius: BorderRadius.circular(14),
      style: const TextStyle(
          fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF0B6B4F)),
      icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF20C997)),
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFF20C997).withOpacity(0.12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      ),
      items: RepeatType.values
          .map((t) => DropdownMenuItem(value: t, child: Text(t.optionLabel)))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
